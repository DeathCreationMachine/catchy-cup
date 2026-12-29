import Foundation

public enum RunEvent: Equatable, Sendable {
    case scored(points: Int, combo: Int, multiplier: Int, perfect: Bool)
    case pointsLost(Int)
    case lifeLost
    case lifeGained
    case comboMilestone(Int)
    case comboBroken
    case rushStarted
    case rushEnded
    case gemEarned
    case timeBonus(Double)
    case timePenalty(Double)
    case missTick(Int)
    case gameOver
    case challengeWon
}

/// The rules of one run, independent of SpriteKit so they're unit-tested on Linux.
public struct RunState: Sendable {
    public static let maxLives = 5
    public static let rushDuration = 8.0
    public static let missesPerLife = 3

    public let mode: GameMode
    public let challenge: Challenge?
    public let startLives: Int
    public private(set) var score = 0
    public private(set) var combo = 0
    public private(set) var bestCombo = 0
    public private(set) var lives: Int
    public private(set) var missTicks = 0
    public private(set) var elapsed = 0.0
    public private(set) var timeLeft: Double?
    public private(set) var rushTime = 0.0
    public private(set) var catches: [ItemKind: Int] = [:]
    public private(set) var gemsEarned = 0
    public private(set) var perfects = 0
    public private(set) var livesLost = 0
    public private(set) var hazardsHit = 0
    public private(set) var isOver = false
    public private(set) var won = false
    public private(set) var revived = false

    public init(mode: GameMode, challenge: Challenge? = nil) {
        self.mode = mode; self.challenge = challenge
        startLives = challenge?.lives ?? 3
        lives = startLives
        if mode == .timeAttack { timeLeft = 60 } else if let l = challenge?.timeLimit { timeLeft = l }
    }

    public var rushActive: Bool { rushTime > 0 }
    public var usesLives: Bool { mode != .timeAttack }
    public var usesMissMeter: Bool { mode == .classic || mode == .challenge }
    public var multiplier: Int { min(5, 1 + combo / 5) * (rushActive ? 2 : 1) }
    public var goldCaught: Int { catches[.gold, default: 0] }
    public var coinsEarned: Int { won || mode != .challenge ? score / 10 + goldCaught / 2 + (challenge != nil && won ? challenge!.rewardCoins : 0) : score / 20 }
    public var xpEarned: Int { 10 + score / 25 }
    public var canRevive: Bool { isOver && !won && !revived && usesLives }

    @discardableResult
    public mutating func caught(_ kind: ItemKind, perfect: Bool = false) -> [RunEvent] {
        guard !isOver else { return [] }
        var ev: [RunEvent] = []
        catches[kind, default: 0] += 1
        switch kind {
        case .fly, .bomb:
            ev += hurt(timePenalty: kind == .bomb ? 5 : 3)
        case .rotten:
            let lost = min(score, 30); score -= lost
            ev.append(.pointsLost(lost))
            if combo > 0 { ev.append(.comboBroken) }
            combo = 0
        case .heart:
            if mode == .timeAttack { timeLeft = (timeLeft ?? 0) + 5; ev.append(.timeBonus(5)) }
            else if lives < Self.maxLives { lives += 1; ev.append(.lifeGained) }
            else { score += 50; ev.append(.scored(points: 50, combo: combo, multiplier: 1, perfect: false)) }
        case .gold, .rainbow, .diamond, .glow:
            combo += 1; bestCombo = max(bestCombo, combo)
            if perfect { perfects += 1 }
            let m = multiplier
            var pts = kind.basePoints * m
            if perfect { pts += pts / 2 }
            score += pts
            ev.append(.scored(points: pts, combo: combo, multiplier: m, perfect: perfect))
            if combo % 10 == 0 { ev.append(.comboMilestone(combo)) }
            if kind == .diamond { gemsEarned += 1; ev.append(.gemEarned) }
            if kind == .glow { let was = rushActive; rushTime = Self.rushDuration; if !was { ev.append(.rushStarted) } }
            if mode == .classic || mode == .challenge { missTicks = max(0, missTicks - (perfect ? 1 : 0)) }
        }
        ev += checkEnd()
        return ev
    }

    /// A hazard touched the cup or hand (not through the mouth): same effect as catching it.
    @discardableResult
    public mutating func touched(_ kind: ItemKind) -> [RunEvent] {
        guard kind == .fly || kind == .bomb else { return [] }
        return caught(kind)
    }

    /// An item fell past the cup.
    @discardableResult
    public mutating func missed(_ kind: ItemKind) -> [RunEvent] {
        guard !isOver, kind.breaksComboWhenMissed else { return [] }
        var ev: [RunEvent] = []
        if combo > 0 { ev.append(.comboBroken) }
        combo = 0
        if usesMissMeter && kind == .gold {
            missTicks += 1
            ev.append(.missTick(missTicks))
            if missTicks >= Self.missesPerLife {
                missTicks = 0
                lives -= 1; livesLost += 1
                ev.append(.lifeLost)
            }
        }
        ev += checkEnd()
        return ev
    }

    @discardableResult
    public mutating func tick(_ dt: Double) -> [RunEvent] {
        guard !isOver, dt > 0 else { return [] }
        var ev: [RunEvent] = []
        elapsed += dt
        if rushTime > 0 { rushTime -= dt; if rushTime <= 0 { rushTime = 0; ev.append(.rushEnded) } }
        if let t = timeLeft { timeLeft = max(0, t - dt) }
        ev += checkEnd()
        return ev
    }

    public mutating func revive() {
        guard canRevive else { return }
        revived = true; isOver = false
        lives = 1; missTicks = 0
    }

    private mutating func hurt(timePenalty: Double) -> [RunEvent] {
        var ev: [RunEvent] = []
        hazardsHit += 1
        if combo > 0 { ev.append(.comboBroken) }
        combo = 0
        if mode == .timeAttack {
            timeLeft = max(0, (timeLeft ?? 0) - timePenalty); ev.append(.timePenalty(timePenalty))
        } else {
            lives -= 1; livesLost += 1; ev.append(.lifeLost)
        }
        return ev
    }

    private mutating func checkEnd() -> [RunEvent] {
        guard !isOver else { return [] }
        if let c = challenge, goalMet(c.goal) { isOver = true; won = true; return [.challengeWon, .gameOver] }
        if usesLives && lives <= 0 { lives = 0; isOver = true; return [.gameOver] }
        if let t = timeLeft, t <= 0 {
            isOver = true
            if mode == .timeAttack { won = true }
            return [.gameOver]
        }
        return []
    }

    public func goalMet(_ g: ChallengeGoal) -> Bool {
        switch g {
        case .catchGold(let n): return goldCaught >= n
        case .score(let n): return score >= n
        case .combo(let n): return bestCombo >= n
        case .survive(let s): return elapsed >= s
        case .catchKind(let k, let n): return catches[k, default: 0] >= n
        case .perfects(let n): return perfects >= n
        }
    }

    public func goalProgress(_ g: ChallengeGoal) -> (Double, Double) {
        switch g {
        case .catchGold(let n): return (Double(goldCaught), Double(n))
        case .score(let n): return (Double(score), Double(n))
        case .combo(let n): return (Double(bestCombo), Double(n))
        case .survive(let s): return (elapsed, s)
        case .catchKind(let k, let n): return (Double(catches[k, default: 0]), Double(n))
        case .perfects(let n): return (Double(perfects), Double(n))
        }
    }

    public var summary: RunSummary {
        RunSummary(mode: mode, challengeID: challenge?.id, score: score, bestCombo: bestCombo, duration: elapsed,
                   caught: catches, perfects: perfects, livesLost: livesLost, hazardsHit: hazardsHit, gems: gemsEarned,
                   coins: coinsEarned, xp: xpEarned, won: won,
                   stars: won && challenge != nil ? Challenge.stars(livesLeft: lives, startLives: startLives) : 0)
    }
}

public struct RunSummary: Equatable, Sendable, Codable {
    public var mode: GameMode
    public var challengeID: Int?
    public var score: Int
    public var bestCombo: Int
    public var duration: Double
    public var caught: [ItemKind: Int]
    public var perfects: Int
    public var livesLost: Int
    public var hazardsHit: Int
    public var gems: Int
    public var coins: Int
    public var xp: Int
    public var won: Bool
    public var stars: Int
    public init(mode: GameMode, challengeID: Int?, score: Int, bestCombo: Int, duration: Double, caught: [ItemKind: Int], perfects: Int,
                livesLost: Int, hazardsHit: Int, gems: Int, coins: Int, xp: Int, won: Bool, stars: Int) {
        self.mode = mode; self.challengeID = challengeID; self.score = score; self.bestCombo = bestCombo; self.duration = duration
        self.caught = caught; self.perfects = perfects; self.livesLost = livesLost; self.hazardsHit = hazardsHit; self.gems = gems
        self.coins = coins; self.xp = xp; self.won = won; self.stars = stars
    }
    /// "Without losing a life": a full run where nothing hurt the cup.
    public var flawless: Bool { livesLost == 0 && hazardsHit == 0 && duration >= 30 }
}
