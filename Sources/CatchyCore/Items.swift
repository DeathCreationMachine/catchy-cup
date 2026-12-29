import Foundation

public enum ItemKind: String, CaseIterable, Codable, Sendable {
    case gold, rainbow, diamond, glow, heart, fly, rotten, bomb

    public var isHazard: Bool { self == .fly || self == .rotten || self == .bomb }
    /// Items whose miss (falling past the cup) breaks the combo.
    public var breaksComboWhenMissed: Bool { self == .gold || self == .rainbow || self == .diamond }
    public var basePoints: Int {
        switch self {
        case .gold: return 10
        case .rainbow: return 30
        case .diamond: return 50
        case .glow: return 20
        case .heart: return 0
        case .fly, .bomb: return 0
        case .rotten: return -30
        }
    }
    /// Relative fall speed.
    public var speedFactor: Double {
        switch self {
        case .gold: return 1.0
        case .rainbow: return 1.08
        case .diamond: return 1.18
        case .glow: return 0.82
        case .heart: return 0.85
        case .fly: return 0.62
        case .rotten: return 1.04
        case .bomb: return 0.95
        }
    }
    /// Display radius as a fraction of the screen width.
    public var sizeFactor: Double {
        switch self {
        case .gold: return 0.044
        case .rainbow: return 0.048
        case .diamond: return 0.050
        case .glow: return 0.054
        case .heart: return 0.050
        case .fly: return 0.056
        case .rotten: return 0.048
        case .bomb: return 0.056
        }
    }
}
