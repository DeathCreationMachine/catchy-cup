import Foundation

public enum ChallengeGoal: Equatable, Sendable {
    case catchGold(Int)
    case score(Int)
    case combo(Int)
    case survive(Double)
    case catchKind(ItemKind, Int)
    case perfects(Int)
}

public struct Challenge: Equatable, Sendable, Identifiable {
    public let id: Int
    public let goal: ChallengeGoal
    public let timeLimit: Double?
    public let lives: Int
    public let modifiers: Set<Modifier>
    public var rewardCoins: Int { 60 + id * 10 }

    public static let all: [Challenge] = {
        typealias C = Challenge
        let rows: [(ChallengeGoal, Double?, Int, Set<Modifier>)] = [
            (.catchGold(15), nil, 3, []),
            (.combo(5), nil, 3, []),
            (.score(250), nil, 3, []),
            (.survive(30), nil, 3, [.flySwarm]),
            (.catchKind(.rainbow, 2), nil, 3, []),
            (.catchGold(30), 45, 3, []),
            (.perfects(5), nil, 3, []),
            (.score(500), nil, 3, [.wind]),
            (.combo(10), nil, 3, []),
            (.survive(45), nil, 3, [.bombRain]),
            (.catchGold(40), 60, 3, [.fast]),
            (.score(800), nil, 2, []),
            (.catchKind(.diamond, 1), nil, 3, []),
            (.combo(15), nil, 3, [.giantBalls]),
            (.survive(60), nil, 3, [.night]),
            (.perfects(10), nil, 3, [.wind]),
            (.catchGold(50), 60, 2, [.flySwarm]),
            (.score(1200), nil, 3, [.fast]),
            (.combo(20), nil, 3, []),
            (.survive(75), nil, 2, [.bombRain]),
            (.catchKind(.rainbow, 5), nil, 3, [.wind]),
            (.score(1500), nil, 3, [.tinyCup]),
            (.perfects(15), nil, 3, [.night]),
            (.catchGold(70), 75, 3, [.fast, .wind]),
            (.combo(25), nil, 3, [.flySwarm]),
            (.survive(90), nil, 3, [.noHearts]),
            (.score(2000), nil, 2, [.bombRain]),
            (.catchKind(.diamond, 3), nil, 3, [.fast]),
            (.combo(30), nil, 3, [.tinyCup, .wind]),
            (.score(3000), nil, 3, [.fast, .night]),
        ]
        return rows.enumerated().map { C(id: $0.offset + 1, goal: $0.element.0, timeLimit: $0.element.1, lives: $0.element.2, modifiers: $0.element.3) }
    }()

    public static func stars(livesLeft: Int, startLives: Int) -> Int {
        if livesLeft >= startLives { return 3 }
        return livesLeft >= 2 ? 2 : 1
    }
}
