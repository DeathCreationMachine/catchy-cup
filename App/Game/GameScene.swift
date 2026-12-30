import SpriteKit
import UIKit
import CatchyCore

/// HUD-facing state, published from the scene a few times per second and on every event.
@MainActor
@Observable
final class GameSession {
    var run: RunState
    var paused = false
    var countdown = 0
    var over = false
    var banner: String? = nil
    var bannerID = 0
    var finalized = false
    var revivePrompt = false
    init(_ c: GameConfig) { run = RunState(mode: c.mode, challenge: c.challenge) }
}

struct Look {
    var cup = "classic", face = "smile", background = "sunny", effect = "sparkle", sleeve = "mint"
}

final class ItemNode: SKSpriteNode {
    let kind: ItemKind
    var fall: CGFloat
    var wobble: CGFloat
    var baseX: CGFloat
    var phase: CGFloat
    var radius: CGFloat
    var prevY: CGFloat = 0
    var bounced = false
    var vx: CGFloat = 0
    var vy: CGFloat = 0
    var age: CGFloat = 0
    var done = false

    init(kind: ItemKind, texture: SKTexture, radius: CGFloat, fall: CGFloat, wobble: CGFloat, x: CGFloat) {
        self.kind = kind; self.fall = fall; self.wobble = wobble; self.baseX = x; self.radius = radius
        self.phase = CGFloat.random(in: 0...(2 * .pi))
        let d = radius * 2 * 100 / 72
        super.init(texture: texture, color: .clear, size: CGSize(width: d, height: d))
    }
    required init?(coder aDecoder: NSCoder) { fatalError("not used") }
}

final class GameScene: SKScene {
    let session: GameSession
    let look: Look
    let modifiers: Set<Modifier>
    var autopilot = false
    var demo: String? = nil
    var leftHanded = false
    var reduceShake = false
    var onGameOver: (() -> Void)?

    private(set) var run: RunState
    private var spawner: Spawner
    private let world = SKNode()
    private let itemLayer = SKNode()
    private let fxLayer = SKNode()
    private var bg = SKSpriteNode()
    private let cupRoot = SKNode()
    private let bounce = SKNode()
    private var cupSprite = SKSpriteNode()
    private var faceSprite = SKSpriteNode()
    private var handBack = SKSpriteNode()
    private var handFront = SKSpriteNode()
    private let aura = SKSpriteNode(imageNamed: "fx_dot")
    private let armOutline = SKShapeNode(), armFill = SKShapeNode(), armShine = SKShapeNode(), armStripe = SKShapeNode()
    private let cuffOutline = SKShapeNode(), cuff = SKShapeNode()
    private let rushGlow = SKSpriteNode(imageNamed: "fx_dot")
    private var night: SKSpriteNode?
    private var items: [ItemNode] = []
    private var lastTime: TimeInterval = 0
    private var spawnClock = 0.0
    private var pending: [(Double, SpawnSpec)] = []
    private var pos = CGPoint.zero
    private var target = CGPoint.zero
    private var tilt: CGFloat = 0
    private var s: CGFloat = 1
    private var prevTouch: CGPoint?
    private var faceTimer = 0.0
    private var publishClock = 0.0
    private var countdownLeft = 0.0
    private var invulnerable = 0.0
    private var whooshCooldown = 0.0
    private var demoClock = 0.0
    private var setUp = false
    private var textures: [String: SKTexture] = [:]

    init(size: CGSize, session: GameSession, look: Look) {
        self.session = session
        self.look = look
        self.run = session.run
        self.modifiers = session.run.challenge?.modifiers ?? []
        self.spawner = Spawner(seed: UInt64.random(in: 1...UInt64.max), mode: session.run.mode, modifiers: session.run.challenge?.modifiers ?? [])
        super.init(size: size)
        scaleMode = .resizeFill
        anchorPoint = .zero
        backgroundColor = UIColor(red: 0.62, green: 0.86, blue: 1, alpha: 1)
    }
    required init?(coder aDecoder: NSCoder) { fatalError("not used") }

    private func tex(_ name: String) -> SKTexture {
        if let t = textures[name] { return t }
        let t = SKTexture(imageNamed: name); textures[name] = t; return t
    }

    // MARK: Setup
    override func didMove(to view: SKView) {
        guard !setUp else { return }
        setUp = true
        view.ignoresSiblingOrder = true
        addChild(world)
        bg = SKSpriteNode(texture: tex("bg_\(look.background)"))
        bg.zPosition = 0
        world.addChild(bg)
        itemLayer.zPosition = 20; world.addChild(itemLayer)
        fxLayer.zPosition = 60; world.addChild(fxLayer)

        rushGlow.color = UIColor(red: 1, green: 0.8, blue: 0.25, alpha: 1); rushGlow.colorBlendFactor = 1
        rushGlow.alpha = 0; rushGlow.zPosition = 5; rushGlow.blendMode = .add
        world.addChild(rushGlow)

        if modifiers.contains(.night) {
            let n = SKSpriteNode(color: UIColor(red: 0.05, green: 0.03, blue: 0.2, alpha: 1), size: size)
            n.alpha = 0.42; n.zPosition = 10; n.anchorPoint = .zero
            world.addChild(n); night = n
        }

        for (n, z) in [(armOutline, 30), (armFill, 31), (armShine, 32), (armStripe, 33), (cuffOutline, 34), (cuff, 35)] as [(SKShapeNode, CGFloat)] {
            n.zPosition = z; n.lineCap = .round; n.lineJoin = .round; n.isAntialiased = true; n.fillColor = .clear
            world.addChild(n)
        }
        armStripe.lineCap = .butt
        let sl = sleeveColors()
        armOutline.strokeColor = UIColor(red: 0.29, green: 0.18, blue: 0.165, alpha: 1)
        armFill.strokeColor = sl.fill
        armShine.strokeColor = UIColor.white.withAlphaComponent(0.35)
        armStripe.strokeColor = sl.stripe ?? .clear
        cuffOutline.strokeColor = armOutline.strokeColor
        cuff.strokeColor = sl.cuff

        cupRoot.zPosition = 40
        world.addChild(cupRoot)
        cupRoot.addChild(bounce)
        aura.color = UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1); aura.colorBlendFactor = 1; aura.alpha = 0
        aura.size = CGSize(width: 420, height: 420); aura.zPosition = -1; aura.blendMode = .add
        bounce.addChild(aura)
        handBack = SKSpriteNode(texture: tex("hand_back")); handBack.size = CGSize(width: 260, height: 280); handBack.position = CGPoint(x: 0, y: -10); handBack.zPosition = 0
        cupSprite = SKSpriteNode(texture: tex("cup_\(look.cup)")); cupSprite.size = CGSize(width: 260, height: 260); cupSprite.zPosition = 1
        faceSprite = SKSpriteNode(texture: tex("face_\(look.face)")); faceSprite.size = CGSize(width: 260, height: 260); faceSprite.zPosition = 2
        handFront = SKSpriteNode(texture: tex("hand_front")); handFront.size = CGSize(width: 260, height: 280); handFront.position = CGPoint(x: 0, y: -10); handFront.zPosition = 3
        bounce.addChild(handBack); bounce.addChild(cupSprite); bounce.addChild(faceSprite); bounce.addChild(handFront)

        // Ambient floating sparkles for a living background.
        let amb = SKEmitterNode()
        amb.particleTexture = tex("fx_dot"); amb.particleBirthRate = 1.6; amb.particleLifetime = 7
        amb.particlePositionRange = CGVector(dx: size.width, dy: size.height * 0.4)
        amb.position = CGPoint(x: size.width / 2, y: size.height * 0.55)
        amb.particleSpeed = 14; amb.particleSpeedRange = 10; amb.emissionAngle = .pi / 2
        amb.particleAlpha = 0; amb.particleAlphaSequence = SKKeyframeSequence(keyframeValues: [0, 0.55, 0], times: [0, 0.5, 1])
        amb.particleScale = 0.18; amb.particleScaleRange = 0.12; amb.particleColor = .white; amb.particleColorBlendFactor = 1
        amb.zPosition = 6; amb.advanceSimulationTime(6)
        world.addChild(amb)

        layout()
        pos = CGPoint(x: size.width * 0.5, y: size.height * 0.22); target = pos
        countdownLeft = demo == nil ? 2.4 : 0
        session.countdown = demo == nil ? 3 : 0
        if let d = demo { prepareDemo(d) }
        updateCup(1 / 60)
    }

    override func didChangeSize(_ oldSize: CGSize) { if setUp { layout() } }

    private func layout() {
        let tex = bg.texture?.size() ?? CGSize(width: 1290, height: 2796)
        let k = max(size.width / tex.width, size.height / tex.height)
        bg.size = CGSize(width: tex.width * k, height: tex.height * k)
        bg.position = CGPoint(x: size.width / 2, y: size.height / 2)
        rushGlow.size = CGSize(width: size.width * 1.6, height: size.height * 0.9)
        rushGlow.position = CGPoint(x: size.width / 2, y: size.height * 0.2)
        night?.size = size
        s = (size.width * 0.30) / 176 * (modifiers.contains(.tinyCup) ? 0.78 : 1)
        cupRoot.setScale(s)
        if leftHanded { cupRoot.xScale = -s }
    }

    private struct Sleeve { var fill: UIColor; var stripe: UIColor?; var cuff: UIColor }
    private func sleeveColors() -> Sleeve {
        switch look.sleeve {
        case "pink": return Sleeve(fill: UIColor(red: 1, green: 0.62, blue: 0.78, alpha: 1), stripe: nil, cuff: UIColor(red: 1, green: 0.85, blue: 0.92, alpha: 1))
        case "denim": return Sleeve(fill: UIColor(red: 0.36, green: 0.55, blue: 0.85, alpha: 1), stripe: nil, cuff: UIColor(red: 0.62, green: 0.76, blue: 0.95, alpha: 1))
        case "stripes": return Sleeve(fill: .white, stripe: UIColor(red: 0.2, green: 0.33, blue: 0.72, alpha: 1), cuff: UIColor(red: 1, green: 0.42, blue: 0.42, alpha: 1))
        case "gold": return Sleeve(fill: UIColor(red: 1, green: 0.79, blue: 0.24, alpha: 1), stripe: nil, cuff: UIColor(red: 1, green: 0.93, blue: 0.6, alpha: 1))
        default: return Sleeve(fill: UIColor(red: 0.49, green: 0.86, blue: 0.77, alpha: 1), stripe: nil, cuff: UIColor(red: 0.86, green: 0.98, blue: 0.94, alpha: 1))
        }
    }

    // MARK: Input (relative drag: the finger never covers the cup)
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        prevTouch = touches.first?.location(in: self)
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first, !session.paused, !session.over else { return }
        let p = t.location(in: self)
        if let q = prevTouch {
            target.x += (p.x - q.x) * 1.25
            target.y += (p.y - q.y) * 1.0
            clampTarget()
        }
        prevTouch = p
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { prevTouch = nil }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { prevTouch = nil }

    private func clampTarget() {
        let half = 88 * s
        target.x = min(size.width - half * 0.9, max(half * 0.75, target.x))
        target.y = min(size.height * 0.36, max(size.height * 0.13, target.y))
    }

    // MARK: Loop
    override func update(_ currentTime: TimeInterval) {
        let dt = lastTime == 0 ? 1.0 / 60 : min(1.0 / 30, currentTime - lastTime)
        lastTime = currentTime
        world.isPaused = session.paused || session.over
        if session.paused || session.over { return }
        if countdownLeft > 0 {
            countdownLeft -= dt
            let c = max(0, Int(ceil(countdownLeft / 0.8)))
            if c != session.countdown { session.countdown = c; Sound.play(c == 0 ? "perfect" : "tap") }
            updateCup(dt)
            return
        }
        if autopilot { steer() }
        updateCup(dt)
        if invulnerable > 0 { invulnerable -= dt }
        whooshCooldown -= dt
        handle(run.tick(dt))
        spawn(dt)
        updateItems(dt)
        if faceTimer > 0 { faceTimer -= dt; if faceTimer <= 0 { faceSprite.texture = tex("face_\(look.face)") } }
        aura.alpha = run.rushActive ? 0.55 + 0.2 * CGFloat(sin(currentTime * 8)) : max(0, aura.alpha - 0.05)
        rushGlow.alpha = run.rushActive ? 0.22 + 0.06 * CGFloat(sin(currentTime * 5)) : max(0, rushGlow.alpha - 0.02)
        if demo == "combo" || demo == "rush" { demoTick(dt) }
        publishClock += dt
        if publishClock > 0.1 { publishClock = 0; session.run = run }
    }

    private func updateCup(_ dt: Double) {
        let k = CGFloat(min(1, dt * 20))
        let old = pos
        pos.x += (target.x - pos.x) * k
        pos.y += (target.y - pos.y) * k
        let vx = (pos.x - old.x) / CGFloat(max(dt, 0.001))
        tilt += ((-vx * 0.00032).clamped(-0.2, 0.2) - tilt) * 0.25
        cupRoot.position = pos
        cupRoot.zRotation = tilt
        if abs(vx) > 1400 && whooshCooldown <= 0 { Sound.play("whoosh", volume: 0.5); whooshCooldown = 0.35 }
        updateArm()
    }

    private func local(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        let lx = (leftHanded ? -x : x) * s, ly = y * s
        let c = cos(tilt), sn = sin(tilt)
        return CGPoint(x: pos.x + lx * c - ly * sn, y: pos.y + lx * sn + ly * c)
    }

    private func updateArm() {
        let W = size.width, H = size.height
        let e = local(-108, -124)
        let start = CGPoint(x: leftHanded ? W * 1.10 : -W * 0.10, y: -H * 0.05)
        let c1 = CGPoint(x: start.x + (e.x - start.x) * 0.45, y: start.y + (e.y - start.y) * 0.12)
        let inDir = CGPoint(x: leftHanded ? -0.66 : 0.66, y: 0.75)
        let c2 = CGPoint(x: e.x - inDir.x * 70 * s, y: e.y - inDir.y * 70 * s)
        let path = CGMutablePath()
        path.move(to: start)
        path.addCurve(to: e, control1: c1, control2: c2)
        let w = 54 * s
        armOutline.path = path; armOutline.lineWidth = w + 7
        armFill.path = path; armFill.lineWidth = w
        var t = CGAffineTransform(translationX: leftHanded ? 3 * s : -3 * s, y: 7 * s)
        armShine.path = path.copy(using: &t); armShine.lineWidth = 7 * s
        if look.sleeve == "stripes" {
            armStripe.path = path.copy(dashingWithPhase: 0, lengths: [14 * s, 14 * s]); armStripe.lineWidth = w * 0.98
        }
        let d = CGPoint(x: e.x - c2.x, y: e.y - c2.y)
        let len = max(0.001, hypot(d.x, d.y))
        let u = CGPoint(x: d.x / len, y: d.y / len)
        let cp = CGMutablePath()
        cp.move(to: CGPoint(x: e.x - u.x * 22 * s, y: e.y - u.y * 22 * s))
        cp.addLine(to: CGPoint(x: e.x - u.x * 6 * s, y: e.y - u.y * 6 * s))
        cuffOutline.path = cp; cuffOutline.lineWidth = w + 18
        cuff.path = cp; cuff.lineWidth = w + 11
    }

    private func steer() {
        let rim = pos.y + 66 * s
        let good = items.filter { !$0.done && !$0.bounced && !$0.kind.isHazard && $0.position.y > rim }.min { $0.position.y < $1.position.y }
        if let g = good { target.x = g.position.x }
        for h in items where h.kind.isHazard && !h.done && h.position.y > rim && h.position.y < rim + 140 && abs(h.position.x - pos.x) < 70 * s {
            target.x += h.position.x > pos.x ? -90 * s : 90 * s
        }
        clampTarget()
    }

    private func spawn(_ dt: Double) {
        spawnClock -= dt
        if spawnClock <= 0 {
            spawnClock = spawner.interval(time: run.elapsed) * Double.random(in: 0.85...1.15)
            let specs = spawner.next(time: run.elapsed, livesMissing: run.lives < RunState.maxLives, rushActive: run.rushActive)
            for sp in specs { pending.append((sp.delay, sp)) }
        }
        var still: [(Double, SpawnSpec)] = []
        for (d, sp) in pending {
            let nd = d - dt
            if nd <= 0 { addItem(sp) } else { still.append((nd, sp)) }
        }
        pending = still
    }

    private func addItem(_ sp: SpawnSpec) {
        let W = size.width
        let name: String
        switch sp.kind {
        case .fly: name = "item_fly1"
        default: name = "item_\(sp.kind.rawValue)"
        }
        let r = CGFloat(sp.size) * W
        let n = ItemNode(kind: sp.kind, texture: tex(name), radius: r, fall: CGFloat(sp.speed) * size.height, wobble: CGFloat(sp.wobble) * W, x: CGFloat(sp.x) * W)
        n.position = CGPoint(x: n.baseX, y: size.height + r * 1.5)
        n.prevY = n.position.y
        n.zPosition = sp.kind.isHazard ? 2 : 1
        if sp.kind == .fly {
            n.run(.repeatForever(.animate(with: [tex("item_fly1"), tex("item_fly2")], timePerFrame: 0.05)))
        } else if sp.kind == .bomb {
            let spark = SKEmitterNode()
            spark.particleTexture = tex("fx_dot"); spark.particleBirthRate = 40; spark.particleLifetime = 0.3
            spark.particleSpeed = 40; spark.emissionAngleRange = .pi * 2; spark.particleScale = 0.12; spark.particleScaleSpeed = -0.3
            spark.particleColor = UIColor(red: 1, green: 0.7, blue: 0.2, alpha: 1); spark.particleColorBlendFactor = 1; spark.particleBlendMode = .add
            spark.position = CGPoint(x: n.size.width * 0.34, y: n.size.height * 0.36)
            spark.targetNode = itemLayer
            n.addChild(spark)
        } else if sp.kind == .glow {
            n.run(.repeatForever(.sequence([.scale(to: 1.12, duration: 0.35), .scale(to: 0.95, duration: 0.35)])))
        } else {
            n.run(.repeatForever(.rotate(byAngle: (Bool.random() ? 1 : -1) * .pi * 2, duration: Double.random(in: 2.4...4))))
        }
        if run.rushActive && sp.kind == .gold { n.color = UIColor(red: 1, green: 0.9, blue: 0.5, alpha: 1); n.colorBlendFactor = 0.25 }
        itemLayer.addChild(n)
        items.append(n)
    }

    private func updateItems(_ dt: Double) {
        let fdt = CGFloat(dt)
        let rim = pos.y + 66 * s * cos(tilt)
        let mouth = 72 * s * (modifiers.contains(.tinyCup) ? 0.95 : 1)
        let wind: CGFloat = modifiers.contains(.wind) ? CGFloat(sin(run.elapsed * 0.45)) * size.width * 0.09 : 0
        for n in items where !n.done {
            n.age += fdt
            n.prevY = n.position.y
            if n.bounced {
                n.vy -= 1400 * fdt
                n.position.x += n.vx * fdt; n.position.y += n.vy * fdt
                n.alpha = max(0, n.alpha - fdt * 1.2)
            } else {
                n.baseX += wind * fdt
                n.position.y -= n.fall * fdt
                n.position.x = n.baseX + sin(n.age * 3 + n.phase) * n.wobble
                if n.kind == .fly { n.zRotation = sin(n.age * 10) * 0.15 }
            }
            let x = n.position.x, y = n.position.y
            if !n.bounced {
                let dx = x - pos.x
                // 1) Through the mouth
                if n.prevY >= rim && y < rim && abs(dx) <= mouth - n.radius * 0.25 {
                    n.done = true
                    caught(n, perfect: abs(dx) < mouth * 0.28)
                    continue
                }
                // 2) Body / hand contact
                let bodyL = pos.x - 92 * s, bodyR = pos.x + 92 * s
                let bodyB = pos.y - 98 * s
                let inBody = x + n.radius * 0.7 > bodyL && x - n.radius * 0.7 < bodyR && y - n.radius * 0.6 < rim && y + n.radius * 0.6 > bodyB
                let hx = leftHanded ? pos.x + 70 * s : pos.x - 70 * s
                let inHand = abs(x - hx) < 44 * s + n.radius * 0.6 && y < pos.y - 30 * s && y > pos.y - 130 * s
                if inBody || inHand {
                    if (n.kind == .fly || n.kind == .bomb) {
                        if invulnerable <= 0 { n.done = true; hurtBy(n); continue }
                    } else if y < rim - n.radius * 0.3 {
                        n.bounced = true
                        n.vx = (dx >= 0 ? 1 : -1) * CGFloat.random(in: 160...260)
                        n.vy = CGFloat.random(in: 220...320)
                        n.run(.rotate(byAngle: .pi * 2, duration: 0.6))
                        Sound.play("miss", volume: 0.6)
                    }
                }
            }
            if y < -n.radius * 2 || x < -n.radius * 3 || x > size.width + n.radius * 3 {
                n.done = true
                n.removeFromParent()
                if !n.kind.isHazard {
                    let ev = run.missed(n.kind)
                    if !ev.isEmpty { missFX(at: CGPoint(x: min(max(x, 20), size.width - 20), y: 14)) }
                    handle(ev)
                }
            }
        }
        items.removeAll { $0.done && $0.parent == nil }
        for n in items where n.done && n.parent != nil && !n.hasActions() { n.removeFromParent() }
        items.removeAll { $0.parent == nil }
    }

    // MARK: Catch / hurt
    private func caught(_ n: ItemNode, perfect: Bool) {
        let mouth = local(0, 66)
        n.removeAllActions()
        n.run(.sequence([.group([.move(to: local(0, 40), duration: 0.08), .scale(to: 0.3, duration: 0.08), .fadeOut(withDuration: 0.08)]), .removeFromParent()]))
        let before = run.combo
        let ev = run.caught(n.kind, perfect: perfect && !n.kind.isHazard)
        squash(perfect ? 1.25 : 1)
        switch n.kind {
        case .rotten:
            setFace("ouch", 0.8); Sound.play("rotten"); Haptics.hurt()
            burst(at: mouth, colors: [UIColor(red: 0.55, green: 0.62, blue: 0.25, alpha: 1)], texture: "fx_dot", count: 12)
        case .fly, .bomb:
            hurtFX(n.kind, at: mouth)
        case .heart:
            setFace("happy", 0.6); Sound.play("heart"); Haptics.perfect()
            burst(at: mouth, colors: [UIColor(red: 1, green: 0.35, blue: 0.5, alpha: 1)], texture: "fx_heart", count: 14)
        default:
            setFace("happy", 0.5)
            let step = min(8, max(1, before + 1 > 8 ? 8 : before + 1))
            switch n.kind {
            case .rainbow: Sound.play("rainbow")
            case .diamond: Sound.play("diamond")
            case .glow: Sound.play("glow")
            default: Sound.play("catch\(step)")
            }
            if perfect { Sound.play("perfect", volume: 0.7); Haptics.perfect() } else { Haptics.catchSoft() }
            effectBurst(at: mouth, kind: n.kind, big: perfect)
            if perfect { ring(at: mouth, color: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1)) }
        }
        handle(ev, at: mouth)
    }

    private func hurtBy(_ n: ItemNode) {
        let p = n.position
        n.removeAllActions()
        n.run(.sequence([.group([.scale(to: 1.6, duration: 0.12), .fadeOut(withDuration: 0.12)]), .removeFromParent()]))
        hurtFX(n.kind, at: p)
        handle(run.touched(n.kind), at: p)
    }

    private func hurtFX(_ kind: ItemKind, at p: CGPoint) {
        setFace("ouch", 0.9)
        invulnerable = 0.6
        cupSprite.run(.sequence([.colorize(with: .red, colorBlendFactor: 0.45, duration: 0.05), .colorize(withColorBlendFactor: 0, duration: 0.3)]))
        if kind == .bomb {
            Sound.play("bomb"); Haptics.boom()
            burst(at: p, colors: [UIColor(red: 1, green: 0.55, blue: 0.15, alpha: 1), UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1), UIColor(white: 0.45, alpha: 1)], texture: "fx_dot", count: 34, speed: 320)
            ring(at: p, color: UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1), scale: 4)
            shake(12)
        } else {
            Sound.play("fly"); Haptics.hurt()
            bounce.run(.sequence([.rotate(byAngle: 0.18, duration: 0.05), .rotate(byAngle: -0.36, duration: 0.1), .rotate(byAngle: 0.18, duration: 0.05)]))
            burst(at: p, colors: [UIColor(white: 0.35, alpha: 1)], texture: "fx_dot", count: 10, speed: 140)
            shake(5)
        }
    }

    private func handle(_ ev: [RunEvent], at p: CGPoint? = nil) {
        guard !ev.isEmpty else { return }
        let at = p ?? local(0, 80)
        for e in ev {
            switch e {
            case .scored(let pts, _, let m, let perfect):
                popup(perfect ? "+\(pts)  " + L("game.perfect", "PERFECT!") : "+\(pts)", at: CGPoint(x: at.x, y: at.y + 40 * s),
                      color: perfect ? UIColor(red: 1, green: 0.86, blue: 0.25, alpha: 1) : (m > 1 ? UIColor(red: 1, green: 0.95, blue: 0.6, alpha: 1) : .white), size: perfect ? 30 : 26)
            case .pointsLost(let n): if n > 0 { popup("-\(n)", at: CGPoint(x: at.x, y: at.y + 40 * s), color: UIColor(red: 0.6, green: 0.75, blue: 0.3, alpha: 1), size: 26) }
            case .comboMilestone(let c):
                Sound.play("combo")
                banner(String(format: L("game.combo", "COMBO %d!"), c))
                ring(at: local(0, 66), color: .white, scale: 3)
            case .rushStarted:
                banner(L("game.rush", "GOLDEN RUSH x2!")); Haptics.success()
            case .lifeGained: popup("+1 ❤︎", at: CGPoint(x: at.x, y: at.y + 50 * s), color: UIColor(red: 1, green: 0.4, blue: 0.55, alpha: 1), size: 28)
            case .lifeLost: flash(UIColor(red: 1, green: 0.2, blue: 0.3, alpha: 1)); Haptics.hurt()
            case .timeBonus(let t): popup("+\(Int(t))s", at: CGPoint(x: at.x, y: at.y + 50 * s), color: UIColor(red: 0.5, green: 1, blue: 0.75, alpha: 1), size: 28)
            case .timePenalty(let t): popup("-\(Int(t))s", at: CGPoint(x: at.x, y: at.y + 50 * s), color: UIColor(red: 1, green: 0.45, blue: 0.45, alpha: 1), size: 28); flash(UIColor(red: 1, green: 0.2, blue: 0.3, alpha: 1))
            case .gemEarned: popup("+1 💎", at: CGPoint(x: at.x + 40, y: at.y + 70 * s), color: UIColor(red: 1, green: 0.55, blue: 0.85, alpha: 1), size: 24)
            case .missTick: Sound.play("miss", volume: 0.8)
            case .challengeWon: Sound.play("win"); Haptics.success()
            case .gameOver: gameOver()
            case .comboBroken, .rushEnded: break
            }
        }
        session.run = run
    }

    private func gameOver() {
        session.run = run
        for n in items where !n.done { n.run(.fadeAlpha(to: 0.4, duration: 0.2)) }
        if !run.won { Sound.play("gameover"); setFace("ouch", 99) } else { setFace("happy", 99) }
        session.revivePrompt = run.canRevive && demo == nil
        session.over = true
        onGameOver?()
    }

    func revive() {
        run.revive()
        for n in items where !n.done && n.kind.isHazard { n.done = true; n.removeFromParent() }
        items.removeAll { $0.parent == nil }
        invulnerable = 2.0
        faceSprite.texture = tex("face_\(look.face)")
        countdownLeft = 2.4; session.countdown = 3
        session.run = run
        session.over = false
        session.revivePrompt = false
        Sound.play("heart")
    }

    // MARK: FX
    private func setFace(_ f: String, _ t: Double) { faceSprite.texture = tex("face_\(f)"); faceTimer = t }

    private func squash(_ k: CGFloat) {
        bounce.removeAction(forKey: "sq")
        bounce.run(.sequence([.scaleX(to: 1 + 0.08 * k, y: 1 - 0.12 * k, duration: 0.06), .scaleX(to: 1 - 0.03 * k, y: 1 + 0.06 * k, duration: 0.08), .scale(to: 1, duration: 0.1)]), withKey: "sq")
    }

    private func effectBurst(at p: CGPoint, kind: ItemKind, big: Bool) {
        let gold = UIColor(red: 1, green: 0.82, blue: 0.22, alpha: 1)
        var colors: [UIColor] = [gold, UIColor(red: 1, green: 0.95, blue: 0.65, alpha: 1)]
        if kind == .rainbow { colors = [.systemPink, .systemOrange, .systemYellow, .systemGreen, .systemBlue, .systemPurple] }
        if kind == .diamond { colors = [UIColor(red: 0.55, green: 0.9, blue: 1, alpha: 1), .white] }
        if kind == .glow { colors = [UIColor(red: 0.85, green: 0.55, blue: 1, alpha: 1), gold] }
        let texName: String
        switch look.effect {
        case "hearts": texName = "fx_heart"; if kind == .gold { colors = [UIColor(red: 1, green: 0.45, blue: 0.6, alpha: 1), gold] }
        case "stars": texName = "fx_star"
        case "confetti": texName = "fx_confetti"; if kind == .gold { colors = [.systemPink, .systemTeal, .systemYellow, .systemPurple, .systemGreen] }
        default: texName = kind == .gold ? "fx_star" : "fx_dot"
        }
        burst(at: p, colors: colors, texture: texName, count: big ? 26 : 16)
        burst(at: p, colors: [UIColor(white: 1, alpha: 1)], texture: "fx_dot", count: 6, speed: 60, scale: 0.5)
    }

    private func burst(at p: CGPoint, colors: [UIColor], texture: String, count: Int, speed: CGFloat = 200, scale: CGFloat = 0.32) {
        for (i, c) in colors.enumerated() {
            let e = SKEmitterNode()
            e.particleTexture = tex(texture)
            e.numParticlesToEmit = max(2, count / colors.count + (i == 0 ? count % colors.count : 0))
            e.particleBirthRate = 900
            e.particleLifetime = 0.7; e.particleLifetimeRange = 0.3
            e.particleSpeed = speed; e.particleSpeedRange = speed * 0.6
            e.emissionAngle = .pi / 2; e.emissionAngleRange = .pi * 1.1
            e.yAcceleration = -520
            e.particleAlphaSpeed = -1.3
            e.particleScale = scale; e.particleScaleRange = scale * 0.5; e.particleScaleSpeed = -0.3
            e.particleRotationRange = .pi * 2; e.particleRotationSpeed = 4
            e.particleColor = c; e.particleColorBlendFactor = 1
            e.position = p; e.zPosition = 5
            fxLayer.addChild(e)
            e.run(.sequence([.wait(forDuration: 1.3), .removeFromParent()]))
        }
    }

    private func ring(at p: CGPoint, color: UIColor, scale: CGFloat = 2.2) {
        let r = SKSpriteNode(texture: tex("fx_ring"))
        r.size = CGSize(width: 60, height: 60); r.color = color; r.colorBlendFactor = 1; r.position = p; r.zPosition = 4
        fxLayer.addChild(r)
        r.run(.sequence([.group([.scale(to: scale, duration: 0.35), .fadeOut(withDuration: 0.35)]), .removeFromParent()]))
    }

    private func missFX(at p: CGPoint) {
        burst(at: p, colors: [UIColor(white: 1, alpha: 0.9)], texture: "fx_dot", count: 8, speed: 120, scale: 0.25)
    }

    private func popup(_ text: String, at p: CGPoint, color: UIColor, size fs: CGFloat) {
        let node = SKNode(); node.position = p; node.zPosition = 10
        for (off, c) in [(CGPoint(x: 0, y: -3), UIColor(red: 0.29, green: 0.18, blue: 0.165, alpha: 1)), (CGPoint.zero, color)] {
            let l = SKLabelNode(fontNamed: "LilitaOne")
            l.text = text; l.fontSize = fs; l.fontColor = c; l.position = off
            l.verticalAlignmentMode = .center
            node.addChild(l)
        }
        let w = node.calculateAccumulatedFrame().width
        let m = 14 * s
        node.position.x = min(size.width - w / 2 - m, max(w / 2 + m, p.x))
        node.setScale(0.6)
        fxLayer.addChild(node)
        node.run(.sequence([.group([.scale(to: 1, duration: 0.12), .moveBy(x: 0, y: 60, duration: 0.7), .sequence([.wait(forDuration: 0.4), .fadeOut(withDuration: 0.3)])]), .removeFromParent()]))
    }

    private func banner(_ text: String) {
        session.banner = text
        session.bannerID += 1
    }

    private func flash(_ c: UIColor) {
        let f = SKSpriteNode(color: c, size: size); f.anchorPoint = .zero; f.alpha = 0.28; f.zPosition = 90
        fxLayer.addChild(f)
        f.run(.sequence([.fadeOut(withDuration: 0.35), .removeFromParent()]))
    }

    private func shake(_ amount: CGFloat) {
        guard !reduceShake else { return }
        var acts: [SKAction] = []
        for i in 0..<6 {
            let a = amount * CGFloat(6 - i) / 6
            acts.append(.moveTo(x: CGFloat.random(in: -a...a), duration: 0.03))
        }
        acts.append(.moveTo(x: 0, duration: 0.03))
        world.run(.sequence(acts), withKey: "shake")
    }

    // MARK: Demo (screenshots / App Review demo)
    private func prepareDemo(_ d: String) {
        autopilot = true
        spawner = Spawner(seed: 2024, mode: run.mode, modifiers: modifiers)
        // Warm up: run the simulation so the screen is full of play right away.
        for _ in 0..<(d == "combo" || d == "rush" ? 9 : 6) { _ = run.caught(.gold) }
        if d == "combo" || d == "rush" { _ = run.caught(.glow); for _ in 0..<4 { _ = run.caught(.gold, perfect: true) } }
        for i in 0..<5 {
            addItem(SpawnSpec(kind: [.gold, .rainbow, .gold, .fly, .gold][i], x: [0.3, 0.62, 0.82, 0.2, 0.5][i], speed: 0.32, wobble: i == 3 ? 0.06 : 0, delay: 0, size: [ItemKind.gold, .rainbow, .gold, .fly, .gold][i].sizeFactor))
            items.last?.position.y = size.height * [0.82, 0.62, 0.5, 0.7, 0.4][i]
        }
        session.run = run
    }

    private func demoTick(_ dt: Double) {
        demoClock += dt
        if demoClock > 0.45 {
            demoClock = 0
            let p = local(0, 66)
            effectBurst(at: p, kind: Bool.random() ? .gold : .rainbow, big: true)
            ring(at: p, color: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1))
            popup("+\(10 * run.multiplier)", at: CGPoint(x: p.x, y: p.y + 50 * s), color: UIColor(red: 1, green: 0.95, blue: 0.6, alpha: 1), size: 28)
            setFace("happy", 0.4)
            squash(1)
        }
    }
}

extension CGFloat {
    func clamped(_ lo: CGFloat, _ hi: CGFloat) -> CGFloat { Swift.min(hi, Swift.max(lo, self)) }
}
