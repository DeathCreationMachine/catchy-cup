import Foundation

public struct Stats: Codable, Equatable, Sendable {
    public var games = 0
    public var totalGold = 0
    public var totalRainbow = 0
    public var totalDiamond = 0
    public var totalPerfects = 0
    public var bestCombo = 0
    public var bestSurvival = 0
    public var flawlessRuns = 0
    public var challengesWon = 0
    public var totalScore = 0
    public init() {}
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        games = try c.decodeIfPresent(Int.self, forKey: .games) ?? 0
        totalGold = try c.decodeIfPresent(Int.self, forKey: .totalGold) ?? 0
        totalRainbow = try c.decodeIfPresent(Int.self, forKey: .totalRainbow) ?? 0
        totalDiamond = try c.decodeIfPresent(Int.self, forKey: .totalDiamond) ?? 0
        totalPerfects = try c.decodeIfPresent(Int.self, forKey: .totalPerfects) ?? 0
        bestCombo = try c.decodeIfPresent(Int.self, forKey: .bestCombo) ?? 0
        bestSurvival = try c.decodeIfPresent(Int.self, forKey: .bestSurvival) ?? 0
        flawlessRuns = try c.decodeIfPresent(Int.self, forKey: .flawlessRuns) ?? 0
        challengesWon = try c.decodeIfPresent(Int.self, forKey: .challengesWon) ?? 0
        totalScore = try c.decodeIfPresent(Int.self, forKey: .totalScore) ?? 0
    }
}

public struct RunRewards: Equatable, Sendable {
    public var coins = 0
    public var gems = 0
    public var xp = 0
    public var newBest = false
    public var levelUps: [Int] = []
    public var achievements: [String] = []
    public var missionsDone: [String] = []
    public var unlocked: [String] = []
    public init() {}
}

/// Everything saved between launches.
public struct PlayerProfile: Codable, Equatable, Sendable {
    public var coins = 0
    public var gems = 0
    public var xp = 0
    public var best: [String: Int] = [:]
    public var owned: Set<String> = ["cup.classic", "face.smile", "background.sunny", "effect.sparkle", "sleeve.mint"]
    public var selected: [String: String] = ["cup": "classic", "face": "smile", "background": "sunny", "effect": "sparkle", "sleeve": "mint"]
    public var stats = Stats()
    public var achievements: Set<String> = []
    public var daily = DailyState()
    public var missions = MissionState()
    public var challengeStars: [Int: Int] = [:]
    public var purchased: Set<String> = []
    public var removeAds = false
    public var tutorialDone = false
    public var seenUnlocks: Set<String> = []

    public init() {}

    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        let base = PlayerProfile()
        coins = try c.decodeIfPresent(Int.self, forKey: .coins) ?? 0
        gems = try c.decodeIfPresent(Int.self, forKey: .gems) ?? 0
        xp = try c.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        best = try c.decodeIfPresent([String: Int].self, forKey: .best) ?? [:]
        owned = (try c.decodeIfPresent(Set<String>.self, forKey: .owned) ?? []).union(base.owned)
        selected = base.selected.merging(try c.decodeIfPresent([String: String].self, forKey: .selected) ?? [:]) { $1 }
        stats = try c.decodeIfPresent(Stats.self, forKey: .stats) ?? Stats()
        achievements = try c.decodeIfPresent(Set<String>.self, forKey: .achievements) ?? []
        daily = try c.decodeIfPresent(DailyState.self, forKey: .daily) ?? DailyState()
        missions = try c.decodeIfPresent(MissionState.self, forKey: .missions) ?? MissionState()
        challengeStars = try c.decodeIfPresent([Int: Int].self, forKey: .challengeStars) ?? [:]
        purchased = try c.decodeIfPresent(Set<String>.self, forKey: .purchased) ?? []
        removeAds = try c.decodeIfPresent(Bool.self, forKey: .removeAds) ?? false
        tutorialDone = try c.decodeIfPresent(Bool.self, forKey: .tutorialDone) ?? false
        seenUnlocks = try c.decodeIfPresent(Set<String>.self, forKey: .seenUnlocks) ?? []
    }

    // MARK: Levels
    public static func xpFor(level: Int) -> Int { level <= 1 ? 0 : (1..<level).reduce(0) { $0 + 100 + 50 * ($1 - 1) } }
    public var level: Int {
        var l = 1
        while xp >= Self.xpFor(level: l + 1) { l += 1 }
        return l
    }
    public var levelProgress: Double {
        let a = Self.xpFor(level: level), b = Self.xpFor(level: level + 1)
        return Double(xp - a) / Double(max(1, b - a))
    }

    public func bestScore(_ m: GameMode) -> Int { best[m.rawValue, default: 0] }
    public var bestOverall: Int { best.values.max() ?? 0 }
    public func selectedID(_ k: CosmeticKind) -> String { selected[k.rawValue] ?? Catalog.items(k)[0].id }
    public func owns(_ c: Cosmetic) -> Bool { owned.contains(c.key) }
    public var cupsOwned: Int { owned.filter { $0.hasPrefix("cup.") }.count }
    public var challengesUnlocked: Int { min(Challenge.all.count, (challengeStars.keys.max() ?? 0) + 1) }

    // MARK: Spending
    public enum BuyResult: Equatable, Sendable { case ok, alreadyOwned, notEnough, locked, needsPurchase }

    public func isLevelLocked(_ c: Cosmetic) -> Bool {
        if case .level(let l) = c.unlock { return level < l }
        return false
    }

    public mutating func buy(_ c: Cosmetic) -> BuyResult {
        if owns(c) { return .alreadyOwned }
        switch c.unlock {
        case .free: owned.insert(c.key); return .ok
        case .coins(let p): guard coins >= p else { return .notEnough }; coins -= p; owned.insert(c.key); return .ok
        case .gems(let p): guard gems >= p else { return .notEnough }; gems -= p; owned.insert(c.key); return .ok
        case .level(let l): guard level >= l else { return .locked }; owned.insert(c.key); return .ok
        case .iap, .bundle: return .needsPurchase
        case .daily, .achievement: return .locked
        }
    }

    public mutating func select(_ c: Cosmetic) -> Bool {
        guard owns(c) else { return false }
        selected[c.kind.rawValue] = c.id; return true
    }

    public mutating func grant(_ r: Reward) {
        switch r {
        case .coins(let n): coins += n
        case .gems(let n): gems += n
        case .cosmetic(let key): owned.insert(key)
        }
    }

    /// Applies a store purchase. Non-consumables only grant once (restores are safe to repeat).
    @discardableResult
    public mutating func applyPurchase(_ productID: String) -> [Reward] {
        let consumable = ProductID.consumables.contains(productID)
        if !consumable {
            if purchased.contains(productID) {
                // Restore: make sure cosmetics/flags exist, never re-give currency.
                for r in ProductID.grants(productID) { if case .cosmetic = r { grant(r) } }
                if productID == ProductID.removeAds { removeAds = true }
                return []
            }
            purchased.insert(productID)
        }
        if productID == ProductID.removeAds { removeAds = true }
        let g = ProductID.grants(productID)
        for r in g { grant(r) }
        return g
    }

    // MARK: Runs
    public mutating func record(_ run: RunSummary, today: Int) -> RunRewards {
        var out = RunRewards()
        let oldLevel = level
        stats.games += 1
        stats.totalGold += run.caught[.gold, default: 0]
        stats.totalRainbow += run.caught[.rainbow, default: 0]
        stats.totalDiamond += run.caught[.diamond, default: 0]
        stats.totalPerfects += run.perfects
        stats.bestCombo = max(stats.bestCombo, run.bestCombo)
        stats.bestSurvival = max(stats.bestSurvival, Int(run.duration))
        stats.totalScore += run.score
        if run.flawless { stats.flawlessRuns += 1 }
        if run.mode != .challenge, run.score > bestScore(run.mode) { best[run.mode.rawValue] = run.score; out.newBest = true }
        if let id = run.challengeID, run.won {
            if challengeStars[id] == nil { stats.challengesWon += 1 }
            challengeStars[id] = max(challengeStars[id] ?? 0, run.stars)
        }
        coins += run.coins; out.coins = run.coins
        gems += run.gems; out.gems = run.gems
        xp += run.xp; out.xp = run.xp
        if level > oldLevel { out.levelUps = Array((oldLevel + 1)...level) }
        missions.refresh(today: today)
        out.missionsDone = missions.record(run).map(\.id)
        out.achievements = checkAchievements()
        // Level unlocks become owned automatically.
        for k in CosmeticKind.allCases {
            for c in Catalog.items(k) where !owns(c) {
                if case .level(let l) = c.unlock, level >= l { owned.insert(c.key); out.unlocked.append(c.key) }
            }
        }
        return out
    }

    public func value(_ m: AchievementMetric) -> Int {
        switch m {
        case .totalGold: return stats.totalGold
        case .bestSurvival: return stats.bestSurvival
        case .bestCombo: return stats.bestCombo
        case .flawlessRuns: return stats.flawlessRuns
        case .bestScore: return bestOverall
        case .totalRainbow: return stats.totalRainbow
        case .totalDiamond: return stats.totalDiamond
        case .totalPerfects: return stats.totalPerfects
        case .games: return stats.games
        case .challengesWon: return stats.challengesWon
        case .cupsOwned: return cupsOwned
        }
    }

    /// Unlocks every newly reached achievement and grants its reward once.
    public mutating func checkAchievements() -> [String] {
        var new: [String] = []
        for a in Achievement.all where !achievements.contains(a.id) && value(a.metric) >= a.target {
            achievements.insert(a.id); grant(a.reward); new.append(a.id)
        }
        return new
    }
}

public enum DayClock {
    /// Local calendar day number (days since 2001-01-01 in the given time zone).
    public static func day(_ date: Date = Date(), calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: date)
        return Int((start.timeIntervalSinceReferenceDate + Double(calendar.timeZone.secondsFromGMT(for: start))) / 86400)
    }
}
