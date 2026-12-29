import Foundation

public enum Reward: Equatable, Sendable, Codable {
    case coins(Int)
    case gems(Int)
    case cosmetic(String)   // key, e.g. "cup.bubblegum"
}

// MARK: - Daily reward calendar (no pressure: a missed day never resets the calendar)

public struct DailyState: Codable, Equatable, Sendable {
    public var lastClaimDay: Int? = nil
    public var nextIndex = 0
    public var cycles = 0
    public var adBonusDay: Int? = nil
    public init() {}

    public static func reward(index: Int, cycles: Int) -> Reward {
        switch index {
        case 0: return .coins(100)
        case 1: return .coins(150)
        case 2: return .coins(200)
        case 3: return .coins(250)
        case 4: return .coins(300)
        case 5: return .coins(400)
        default: return cycles == 0 ? .cosmetic("cup.bubblegum") : .gems(50)
        }
    }
    public func canClaim(today: Int) -> Bool { lastClaimDay != today }
    public var upcoming: Reward { Self.reward(index: nextIndex, cycles: cycles) }
    /// Claims today's reward. Returns nil when already claimed today.
    public mutating func claim(today: Int) -> Reward? {
        guard canClaim(today: today) else { return nil }
        let r = Self.reward(index: nextIndex, cycles: cycles)
        lastClaimDay = today
        nextIndex += 1
        if nextIndex >= 7 { nextIndex = 0; cycles += 1 }
        return r
    }
    /// Watching an optional ad once per day doubles the coins of today's claim.
    public func canClaimAdBonus(today: Int) -> Bool { lastClaimDay == today && adBonusDay != today }
}

// MARK: - Missions

public enum MissionKind: String, Codable, Sendable, CaseIterable {
    case catchGold, playGames, reachScore, reachCombo, catchRainbow, perfects, survive, playTimeAttack, playChallenge, catchDiamond
}

public struct Mission: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let kind: MissionKind
    public let target: Int
    public let reward: Reward
    public let weekly: Bool
}

public struct MissionState: Codable, Equatable, Sendable {
    public var day: Int = -1
    public var week: Int = -1
    public var daily: [Mission] = []
    public var weeklies: [Mission] = []
    public var progress: [String: Int] = [:]
    public var claimed: Set<String> = []
    public init() {}

    public mutating func refresh(today: Int) {
        if day != today {
            day = today
            daily = Self.makeDaily(day: today)
            for m in daily { progress[m.id] = 0 }
        }
        let w = today / 7
        if week != w {
            week = w
            weeklies = Self.makeWeekly(week: w)
            for m in weeklies { progress[m.id] = 0 }
        }
        let live = Set((daily + weeklies).map(\.id))
        progress = progress.filter { live.contains($0.key) }
        claimed = claimed.filter { live.contains($0) }
    }

    static func makeDaily(day: Int) -> [Mission] {
        var rng = SeededRNG(seed: UInt64(truncatingIfNeeded: day) &* 7919)
        let pool: [(MissionKind, [Int], Int)] = [
            (.catchGold, [40, 60, 80], 80), (.playGames, [3, 4, 5], 60), (.reachScore, [300, 500, 700], 100),
            (.reachCombo, [8, 12, 15], 90), (.catchRainbow, [2, 3, 4], 80), (.perfects, [5, 8, 10], 90),
            (.survive, [45, 60, 75], 90), (.playTimeAttack, [1, 2], 60), (.playChallenge, [1, 2], 60),
        ]
        var picks: [Mission] = []
        var used = Set<MissionKind>()
        while picks.count < 3 {
            let p = pool[Int(rng.next() % UInt64(pool.count))]
            if used.contains(p.0) { continue }
            used.insert(p.0)
            let t = p.1[Int(rng.next() % UInt64(p.1.count))]
            picks.append(Mission(id: "d\(day)-\(p.0.rawValue)", kind: p.0, target: t, reward: .coins(p.2 + t / 10 * 5), weekly: false))
        }
        return picks
    }

    static func makeWeekly(week: Int) -> [Mission] {
        var rng = SeededRNG(seed: UInt64(truncatingIfNeeded: week) &* 104729)
        let a = [400, 600, 800][Int(rng.next() % 3)]
        let b = [20, 25, 30][Int(rng.next() % 3)]
        let c = [3, 5, 8][Int(rng.next() % 3)]
        return [
            Mission(id: "w\(week)-gold", kind: .catchGold, target: a, reward: .gems(20), weekly: true),
            Mission(id: "w\(week)-games", kind: .playGames, target: b, reward: .coins(500), weekly: true),
            Mission(id: "w\(week)-diamond", kind: .catchDiamond, target: c, reward: .gems(25), weekly: true),
        ]
    }

    /// Adds a finished run. Returns missions that just became complete.
    public mutating func record(_ run: RunSummary) -> [Mission] {
        var done: [Mission] = []
        for m in daily + weeklies {
            let before = progress[m.id, default: 0]
            if before >= m.target { continue }
            var v = before
            switch m.kind {
            case .catchGold: v += run.caught[.gold, default: 0]
            case .playGames: v += 1
            case .reachScore: v = max(v, run.score)
            case .reachCombo: v = max(v, run.bestCombo)
            case .catchRainbow: v += run.caught[.rainbow, default: 0]
            case .perfects: v += run.perfects
            case .survive: v = max(v, Int(run.duration))
            case .playTimeAttack: v += run.mode == .timeAttack ? 1 : 0
            case .playChallenge: v += run.mode == .challenge ? 1 : 0
            case .catchDiamond: v += run.caught[.diamond, default: 0]
            }
            progress[m.id] = min(v, m.target)
            if v >= m.target { done.append(m) }
        }
        return done
    }

    public func isComplete(_ m: Mission) -> Bool { progress[m.id, default: 0] >= m.target }
    public mutating func claim(_ m: Mission) -> Reward? {
        guard isComplete(m), !claimed.contains(m.id) else { return nil }
        claimed.insert(m.id); return m.reward
    }
}

// MARK: - Achievements

public enum AchievementMetric: Sendable { case totalGold, bestSurvival, bestCombo, flawlessRuns, bestScore, totalRainbow, totalDiamond, totalPerfects, games, challengesWon, cupsOwned }

public struct Achievement: Sendable, Identifiable {
    public let id: String
    public let metric: AchievementMetric
    public let target: Int
    public let reward: Reward
    public let en: String
    public let ar: String
    public var gameCenterID: String { "catchycup.ach.\(id)" }

    public static let all: [Achievement] = [
        .init(id: "gold50", metric: .totalGold, target: 50, reward: .coins(100), en: "Catch 50 golden balls", ar: "التقط ٥٠ كرة ذهبية"),
        .init(id: "gold500", metric: .totalGold, target: 500, reward: .coins(300), en: "Catch 500 golden balls", ar: "التقط ٥٠٠ كرة ذهبية"),
        .init(id: "gold5000", metric: .totalGold, target: 5000, reward: .gems(50), en: "Catch 5,000 golden balls", ar: "التقط ٥٠٠٠ كرة ذهبية"),
        .init(id: "survive60", metric: .bestSurvival, target: 60, reward: .coins(150), en: "Survive for 60 seconds", ar: "اصمد ٦٠ ثانية"),
        .init(id: "survive180", metric: .bestSurvival, target: 180, reward: .gems(20), en: "Survive for 3 minutes", ar: "اصمد ٣ دقائق"),
        .init(id: "combo10", metric: .bestCombo, target: 10, reward: .coins(100), en: "Reach a 10-ball combo", ar: "حقق سلسلة من ١٠ كرات"),
        .init(id: "combo25", metric: .bestCombo, target: 25, reward: .coins(250), en: "Reach a 25-ball combo", ar: "حقق سلسلة من ٢٥ كرة"),
        .init(id: "combo50", metric: .bestCombo, target: 50, reward: .gems(30), en: "Reach a 50-ball combo", ar: "حقق سلسلة من ٥٠ كرة"),
        .init(id: "flawless", metric: .flawlessRuns, target: 1, reward: .coins(200), en: "Play 30+ seconds without losing a life", ar: "العب ٣٠ ثانية أو أكثر دون أن تخسر حياة"),
        .init(id: "score1000", metric: .bestScore, target: 1000, reward: .cosmetic("cup.rainbow"), en: "Reach a score of 1,000", ar: "حقق ١٠٠٠ نقطة"),
        .init(id: "score5000", metric: .bestScore, target: 5000, reward: .gems(40), en: "Reach a score of 5,000", ar: "حقق ٥٠٠٠ نقطة"),
        .init(id: "rainbow25", metric: .totalRainbow, target: 25, reward: .coins(200), en: "Catch 25 rainbow balls", ar: "التقط ٢٥ كرة قوس قزح"),
        .init(id: "diamond10", metric: .totalDiamond, target: 10, reward: .gems(15), en: "Catch 10 diamond balls", ar: "التقط ١٠ كرات ألماس"),
        .init(id: "perfect50", metric: .totalPerfects, target: 50, reward: .coins(250), en: "Make 50 perfect catches", ar: "نفّذ ٥٠ التقاطة مثالية"),
        .init(id: "games25", metric: .games, target: 25, reward: .coins(200), en: "Play 25 games", ar: "العب ٢٥ جولة"),
        .init(id: "challenge10", metric: .challengesWon, target: 10, reward: .gems(25), en: "Clear 10 challenges", ar: "أكمل ١٠ تحديات"),
        .init(id: "collector5", metric: .cupsOwned, target: 5, reward: .gems(20), en: "Collect 5 cups", ar: "اجمع ٥ أكواب"),
    ]
}

// MARK: - Products (StoreKit 2 / RevenueCat product identifiers)

public enum ProductID {
    public static let prefix = "com.khalidsaif.catchycup."
    public static let removeAds = prefix + "removeads"
    public static let gems100 = prefix + "gems100"
    public static let gems550 = prefix + "gems550"
    public static let gems1200 = prefix + "gems1200"
    public static let gems2500 = prefix + "gems2500"
    public static let starter = prefix + "starter"
    public static let premium = prefix + "premiumbundle"
    public static let cupBasic = prefix + "cup.basic"
    public static let cupSpecial = prefix + "cup.special"
    public static let cupPremium = prefix + "cup.premium"
    public static let cupLegendary = prefix + "cup.legendary"
    public static let consumables: [String] = [gems100, gems550, gems1200, gems2500]
    public static let nonConsumables: [String] = [removeAds, starter, premium, cupBasic, cupSpecial, cupPremium, cupLegendary]
    public static var all: [String] { nonConsumables + consumables }

    /// What a product gives. Non-consumables are re-granted idempotently on restore.
    public static func grants(_ id: String) -> [Reward] {
        switch id {
        case gems100: return [.gems(100)]
        case gems550: return [.gems(550)]
        case gems1200: return [.gems(1200)]
        case gems2500: return [.gems(2500)]
        case starter: return [.cosmetic("cup.sunflower"), .coins(250), .gems(50)]
        case premium: return [.cosmetic("cup.cottoncandy"), .cosmetic("cup.mintchoco"), .cosmetic("cup.peach"), .coins(500), .gems(150)]
        case cupBasic: return [.cosmetic("cup.sakura")]
        case cupSpecial: return [.cosmetic("cup.galaxy")]
        case cupPremium: return [.cosmetic("cup.diamond")]
        case cupLegendary: return [.cosmetic("cup.golden")]
        default: return []
        }
    }
    /// Planned US prices (display fallback only; live prices always come from the App Store).
    public static func plannedPrice(_ id: String) -> String {
        switch id {
        case removeAds: return "$2.99"
        case gems100: return "$0.99"
        case gems550: return "$3.99"
        case gems1200: return "$7.99"
        case gems2500: return "$14.99"
        case starter: return "$1.99"
        case premium: return "$4.99"
        case cupBasic: return "$0.99"
        case cupSpecial: return "$1.99"
        case cupPremium: return "$2.99"
        case cupLegendary: return "$3.99"
        default: return ""
        }
    }
}
