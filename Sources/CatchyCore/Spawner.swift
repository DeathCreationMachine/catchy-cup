import Foundation

public struct SpawnSpec: Equatable, Sendable {
    public var kind: ItemKind
    /// Horizontal position, 0...1 of the play width.
    public var x: Double
    /// Final fall speed in screen-heights per second.
    public var speed: Double
    /// Sideways wobble amplitude (fraction of width); flies and glow balls drift.
    public var wobble: Double
    /// Seconds after the spawn moment (used by burst patterns).
    public var delay: Double
    public var size: Double
    public init(kind: ItemKind, x: Double, speed: Double, wobble: Double, delay: Double, size: Double) {
        self.kind = kind; self.x = x; self.speed = speed; self.wobble = wobble; self.delay = delay; self.size = size
    }
}

/// Unpredictable but fair spawning: weighted kinds that change over time, no long hazard streaks,
/// bombs never stacked right on top of the last good item, and regular golden-rain bursts.
public struct Spawner: Sendable {
    public private(set) var rng: SeededRNG
    public let mode: GameMode
    public let modifiers: Set<Modifier>
    private var hazardStreak = 0
    private var lastX = 0.5
    private var lastGoodX = 0.5
    private var nextBurstAt: Double
    public private(set) var spawned = 0

    public init(seed: UInt64, mode: GameMode, modifiers: Set<Modifier> = []) {
        rng = SeededRNG(seed: seed); self.mode = mode; self.modifiers = modifiers
        nextBurstAt = mode == .timeAttack ? 12 : 20
    }

    /// Returns the items to spawn now (usually one; a burst returns several with delays).
    public mutating func next(time t: Double, livesMissing: Bool, rushActive: Bool) -> [SpawnSpec] {
        let d = Difficulty.at(time: t, mode: mode, modifiers: modifiers)
        let sizeMul = modifiers.contains(.giantBalls) ? 1.35 : 1.0
        if t >= nextBurstAt {
            nextBurstAt = t + rng.range(18, 26)
            let count = 5 + Int(rng.range(0, 3))
            let start = rng.range(0.15, 0.85)
            let dir: Double = start > 0.5 ? -1 : 1
            var out: [SpawnSpec] = []
            for i in 0..<count {
                let x = min(0.92, max(0.08, start + dir * Double(i) * 0.09))
                out.append(SpawnSpec(kind: i == count - 1 && rng.chance(0.4) ? .rainbow : .gold, x: x, speed: d.fallSpeed * 0.95,
                                     wobble: 0, delay: Double(i) * 0.16, size: ItemKind.gold.sizeFactor * sizeMul))
            }
            spawned += out.count
            lastGoodX = out.last?.x ?? lastGoodX; lastX = lastGoodX; hazardStreak = 0
            return out
        }
        var kind: ItemKind
        if hazardStreak < 2 && rng.chance(d.hazardChance) {
            var w: [(ItemKind, Double)] = [(.fly, modifiers.contains(.flySwarm) ? 1.4 : 0.5)]
            if d.rottenAllowed { w.append((.rotten, 0.3)) }
            if d.bombAllowed { w.append((.bomb, modifiers.contains(.bombRain) ? 0.9 : 0.22)) }
            kind = pick(w)
            hazardStreak += 1
        } else {
            var w: [(ItemKind, Double)] = [(.gold, 1.0), (.rainbow, 0.07)]
            if t >= 10 { w.append((.diamond, 0.025)) }
            if t >= 12 && !rushActive { w.append((.glow, 0.035)) }
            if livesMissing && t >= 20 && !modifiers.contains(.noHearts) { w.append((.heart, mode == .timeAttack ? 0.03 : 0.028)) }
            if mode == .timeAttack && t >= 15 && !modifiers.contains(.noHearts) { w.append((.heart, 0.02)) }
            kind = pick(w)
            hazardStreak = 0
        }
        var x = rng.range(0.08, 0.92)
        // Fairness: a bomb never lands right on top of the previous good item's lane.
        if kind == .bomb && abs(x - lastGoodX) < 0.14 { x = lastGoodX > 0.5 ? lastGoodX - 0.3 : lastGoodX + 0.3 }
        // Avoid repeating the exact same lane twice in a row.
        if abs(x - lastX) < 0.04 { x = min(0.92, max(0.08, x + 0.12)) }
        x = min(0.92, max(0.08, x))
        let jitter = rng.range(0.9, 1.12)
        let wobble: Double = kind == .fly ? rng.range(0.05, 0.10) : (kind == .glow ? 0.03 : 0)
        lastX = x
        if !kind.isHazard { lastGoodX = x }
        spawned += 1
        return [SpawnSpec(kind: kind, x: x, speed: d.fallSpeed * kind.speedFactor * jitter, wobble: wobble, delay: 0, size: kind.sizeFactor * sizeMul)]
    }

    public func interval(time t: Double) -> Double { Difficulty.at(time: t, mode: mode, modifiers: modifiers).spawnInterval }

    private mutating func pick(_ w: [(ItemKind, Double)]) -> ItemKind {
        let total = w.reduce(0) { $0 + $1.1 }
        var r = rng.range(0, total)
        for (k, v) in w { if r < v { return k }; r -= v }
        return w.last!.0
    }
}
