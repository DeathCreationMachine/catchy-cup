import Foundation

public enum GameMode: String, CaseIterable, Codable, Sendable {
    case classic, timeAttack, challenge, endless
    public var leaderboardID: String? {
        switch self {
        case .classic: return "catchycup.classic"
        case .timeAttack: return "catchycup.timeattack"
        case .endless: return "catchycup.endless"
        case .challenge: return nil
        }
    }
}

/// Difficulty at a moment in a run. Speeds are in screen-heights per second so every iPhone plays the same.
public struct Difficulty: Equatable, Sendable {
    public var spawnInterval: Double
    public var fallSpeed: Double
    public var hazardChance: Double
    public var rottenAllowed: Bool
    public var bombAllowed: Bool
    public var stage: Int

    public static func at(time t: Double, mode: GameMode, modifiers: Set<Modifier> = []) -> Difficulty {
        var d: Difficulty
        switch mode {
        case .classic, .challenge:
            d = Difficulty(spawnInterval: max(0.42, 1.0 - 0.009 * t), fallSpeed: min(0.80, 0.36 + 0.0055 * t),
                           hazardChance: min(0.33, 0.10 + 0.0035 * t), rottenAllowed: t >= 8, bombAllowed: t >= 15, stage: 1 + Int(t / 20))
        case .endless:
            d = Difficulty(spawnInterval: max(0.34, 0.95 - 0.011 * t), fallSpeed: min(1.0, 0.38 + 0.007 * t),
                           hazardChance: min(0.38, 0.12 + 0.004 * t), rottenAllowed: t >= 6, bombAllowed: t >= 10, stage: 1 + Int(t / 15))
        case .timeAttack:
            d = Difficulty(spawnInterval: max(0.40, 0.62 - 0.0035 * t), fallSpeed: min(0.72, 0.42 + 0.005 * t),
                           hazardChance: min(0.24, 0.14 + 0.0015 * t), rottenAllowed: true, bombAllowed: t >= 10, stage: 1 + Int(t / 20))
        }
        if modifiers.contains(.fast) { d.fallSpeed *= 1.25; d.spawnInterval *= 0.9 }
        if modifiers.contains(.bombRain) { d.bombAllowed = true; d.hazardChance = min(0.45, d.hazardChance + 0.1) }
        if modifiers.contains(.flySwarm) { d.hazardChance = min(0.45, d.hazardChance + 0.08) }
        return d
    }
}

public enum Modifier: String, CaseIterable, Codable, Sendable {
    case wind, fast, flySwarm, bombRain, tinyCup, noHearts, giantBalls, night
}
