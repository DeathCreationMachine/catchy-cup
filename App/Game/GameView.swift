import SwiftUI
import SpriteKit
import CatchyCore

struct GameView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var phase
    @State private var session: GameSession
    @State private var scene: GameScene?
    @State private var bannerShown: String? = nil
    @State private var reviveLeft = 6
    @State private var doubled = false
    @State private var showTutorial = false
    private let demo = AppModel.arg("-screen")

    init(config: GameConfig) {
        _session = State(initialValue: GameSession(config))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let scene {
                    SpriteView(scene: scene, preferredFramesPerSecond: 120, options: [.ignoresSiblingOrder])
                        .ignoresSafeArea()
                        .accessibilityIdentifier("gameScene")
                } else {
                    WorldBackground(id: model.profile.selectedID(.background))
                }
                hud
                if session.countdown > 0 && !session.over {
                    Text("\(session.countdown)").font(Theme.title(110)).foregroundStyle(.white).outlined(4)
                        .transition(.scale.combined(with: .opacity)).id(session.countdown)
                }
                if let b = bannerShown {
                    Text(b).font(Theme.title(40)).foregroundStyle(LinearGradient(colors: [.white, Theme.sun], startPoint: .top, endPoint: .bottom))
                        .outlined(3).transition(.scale(scale: 0.4).combined(with: .opacity)).offset(y: -geo.size.height * 0.12)
                        .allowsHitTesting(false)
                }
                if showTutorial && !session.over { tutorial }
                if session.paused && !session.over { PauseView(resume: resume, restart: { model.restart() }, home: { model.go(.home) }) }
                if session.over {
                    if session.revivePrompt { reviveView } else if let run = model.lastRun { GameOverView(run: run, rewards: model.lastRewards ?? RunRewards(), doubled: $doubled, again: again, home: home) }
                }
            }
            .onAppear { makeScene(geo.size) }
        }
        .statusBarHidden(true)
        .onChange(of: session.bannerID) { _, _ in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { bannerShown = session.banner }
            let id = session.bannerID
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_100_000_000)
                if session.bannerID == id { withAnimation(.easeOut(duration: 0.25)) { bannerShown = nil } }
            }
        }
        .onChange(of: session.over) { _, over in
            guard over else { return }
            if session.revivePrompt { startReviveTimer() } else { finalize() }
        }
        .onChange(of: phase) { _, p in if p != .active && !session.over { session.paused = true } }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: session.countdown)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: session.paused)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: session.over)
    }

    private func makeScene(_ size: CGSize) {
        guard scene == nil else { return }
        let p = model.profile
        let look = Look(cup: p.selectedID(.cup), face: p.selectedID(.face), background: p.selectedID(.background), effect: p.selectedID(.effect), sleeve: p.selectedID(.sleeve))
        let sc = GameScene(size: size, session: session, look: look)
        sc.leftHanded = model.leftHanded
        sc.reduceShake = model.reduceShake
        if let d = demo, ["play", "combo", "rush", "gameover", "timeattack", "challenge"].contains(d) { sc.demo = d }
        scene = sc
        showTutorial = model.showTutorial
        if demo == "gameover" {
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 600_000_000)
                let run = RunSummary(mode: .classic, challengeID: nil, score: 1240, bestCombo: 27, duration: 96, caught: [.gold: 88, .rainbow: 4, .diamond: 2],
                                     perfects: 14, livesLost: 3, hazardsHit: 2, gems: 2, coins: 168, xp: 59, won: false, stars: 0)
                model.finish(run)
                session.revivePrompt = false
                session.over = true
                session.finalized = true
            }
        }
        Sound.startMusic()
    }

    private func resume() { session.paused = false }

    private func finalize() {
        guard !session.finalized else { return }
        session.finalized = true
        model.finish(session.run.summary)
    }

    private func startReviveTimer() {
        reviveLeft = 6
        Task { @MainActor in
            while reviveLeft > 0 && session.revivePrompt && session.over {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                reviveLeft -= 1
            }
            if session.revivePrompt && session.over { session.revivePrompt = false; finalize() }
        }
    }

    private func again() { leave { model.restart() } }
    private func home() { leave { model.go(.home) } }
    private func leave(_ then: @escaping () -> Void) {
        if Ads.shared.shouldShowInterstitial(removeAds: model.profile.removeAds) { Ads.shared.showInterstitial(completion: then) } else { then() }
    }

    // MARK: HUD
    private var hud: some View {
        let run = session.run
        return VStack(spacing: 8) {
            HStack(alignment: .top) {
                Button { Sound.play("tap"); session.paused = true } label: {
                    Image(systemName: "pause.fill").font(.system(size: 20, weight: .black)).frame(width: 22, height: 24)
                }
                .candy(Theme.sky, Theme.skyDeep, radius: 20).accessibilityLabel(L("game.pause", "Pause")).accessibilityIdentifier("pause")
                Spacer()
                VStack(spacing: 0) {
                    Text(num(run.score)).font(Theme.title(46)).foregroundStyle(.white).outlined(3).monospacedDigit()
                        .contentTransition(.numericText()).animation(.spring(response: 0.25), value: run.score)
                    if run.mode != .challenge {
                        Text(L("game.best", "BEST") + " " + num(max(model.profile.bestScore(run.mode), run.score)))
                            .font(Theme.title(15)).foregroundStyle(Theme.sun).outlined(1.5)
                    }
                }
                Spacer()
                if run.mode == .timeAttack || run.timeLeft != nil {
                    timerPill(run.timeLeft ?? 0)
                } else {
                    livesView(run.lives)
                }
            }
            HStack {
                if run.combo >= 2 {
                    HStack(spacing: 6) {
                        Text("x\(run.multiplier)").font(Theme.title(22)).foregroundStyle(Theme.ink)
                        Text(String(format: L("game.comboCount", "%d combo"), run.combo)).font(Theme.body(14, .heavy)).foregroundStyle(Theme.ink.opacity(0.8))
                    }
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(Capsule().fill(run.rushActive ? Theme.sun : .white.opacity(0.92)).overlay(Capsule().stroke(Theme.ink, lineWidth: 2.5)))
                    .transition(.scale.combined(with: .opacity))
                }
                Spacer()
                if run.usesMissMeter {
                    HStack(spacing: 4) {
                        ForEach(0..<RunState.missesPerLife, id: \.self) { i in
                            Image(systemName: i < run.missTicks ? "drop.fill" : "drop")
                                .font(.system(size: 15, weight: .heavy)).foregroundStyle(i < run.missTicks ? Theme.coral : .white)
                                .shadow(color: Theme.ink, radius: 0, x: 0, y: 1.5)
                        }
                    }
                    .padding(.horizontal, 10).padding(.vertical, 6).background(Capsule().fill(Theme.ink.opacity(0.35)))
                    .accessibilityLabel(L("game.misses", "Missed balls"))
                }
            }
            .animation(.spring(response: 0.3), value: run.combo >= 2)
            if let c = run.challenge {
                let pr = run.goalProgress(c.goal)
                VStack(spacing: 4) {
                    Text(goalText(c.goal)).font(Theme.body(14, .heavy)).foregroundStyle(.white).shadow(color: Theme.ink, radius: 0, x: 0, y: 1.5)
                    ProgressView(value: min(pr.0, pr.1), total: pr.1).tint(Theme.mint).frame(maxWidth: 220)
                }
                .padding(.horizontal, 14).padding(.vertical, 8).background(Capsule().fill(Theme.ink.opacity(0.35)))
            }
            if run.rushActive {
                Text(L("game.rushShort", "GOLDEN RUSH")).font(Theme.title(18)).foregroundStyle(Theme.sun).outlined(1.5)
            }
            Spacer()
        }
        .padding(.horizontal, 16).padding(.top, 8)
        .opacity(session.over ? 0 : 1)
    }

    private func livesView(_ n: Int) -> some View {
        HStack(spacing: 2) {
            ForEach(0..<max(3, n), id: \.self) { i in
                Image(systemName: i < n ? "heart.fill" : "heart")
                    .font(.system(size: 22, weight: .black)).foregroundStyle(i < n ? Theme.coral : .white.opacity(0.8))
                    .shadow(color: Theme.ink, radius: 0, x: 0, y: 2)
                    .scaleEffect(i < n ? 1 : 0.85)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .background(Capsule().fill(.white.opacity(0.88)).overlay(Capsule().stroke(Theme.ink, lineWidth: 2.5)))
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: n)
        .accessibilityElement(children: .ignore).accessibilityLabel(String(format: L("game.lives", "%d lives"), n))
    }

    private func timerPill(_ t: Double) -> some View {
        HStack(spacing: 5) {
            Image(systemName: "stopwatch.fill").font(.system(size: 18, weight: .black)).foregroundStyle(t < 10 ? Theme.coral : Theme.skyDeep)
            Text("\(Int(ceil(t)))").font(Theme.title(24)).foregroundStyle(Theme.ink).monospacedDigit()
        }
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(Capsule().fill(.white.opacity(0.92)).overlay(Capsule().stroke(Theme.ink, lineWidth: 2.5)))
        .scaleEffect(t < 10 && Int(t * 2) % 2 == 0 ? 1.08 : 1)
    }

    private var tutorial: some View {
        VStack(spacing: 14) {
            Spacer()
            HStack(spacing: 18) {
                Image(systemName: "hand.draw.fill").font(.system(size: 44)).foregroundStyle(.white).shadow(color: Theme.ink, radius: 0, x: 0, y: 3)
                VStack(alignment: .leading, spacing: 6) {
                    Text(L("tut.drag", "Drag anywhere to move your cup")).font(Theme.body(17, .heavy))
                    HStack(spacing: 6) { Image("item_gold").resizable().frame(width: 28, height: 28); Text(L("tut.catch", "Catch golden balls")).font(Theme.body(15, .bold)) }
                    HStack(spacing: 6) { Image("item_fly1").resizable().frame(width: 28, height: 28); Image("item_bomb").resizable().frame(width: 28, height: 28); Text(L("tut.avoid", "Dodge flies & bombs")).font(Theme.body(15, .bold)) }
                }
                .foregroundStyle(Theme.ink)
            }
            .padding(18).panel(24, fill: Theme.cream)
            .onTapGesture { withAnimation { showTutorial = false } }
            Spacer().frame(height: 120)
        }
        .padding(.horizontal, 20)
        .task { try? await Task.sleep(nanoseconds: 5_000_000_000); withAnimation { showTutorial = false } }
    }

    private var reviveView: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(spacing: 16) {
                Text(L("revive.title", "Keep going?")).font(Theme.title(38)).foregroundStyle(.white).outlined(3)
                CupCharacter(cup: model.profile.selectedID(.cup), face: "ouch", size: 150)
                Text(String(format: L("revive.sub", "Watch a short video to continue with 1 life. %d"), reviveLeft))
                    .font(Theme.body(16, .bold)).foregroundStyle(Theme.ink).multilineTextAlignment(.center).padding(.horizontal)
                Button {
                    Ads.shared.showRewarded(placement: "revive") { ok in
                        if ok { scene?.revive() } else { session.revivePrompt = false; finalize() }
                    }
                } label: {
                    Label(L("revive.watch", "Revive"), systemImage: "play.rectangle.fill").font(Theme.title(24)).frame(maxWidth: .infinity)
                }
                .candy(Theme.mint, Theme.mintDeep).accessibilityIdentifier("revive")
                Button { session.revivePrompt = false; finalize() } label: {
                    Text(L("revive.no", "No thanks")).font(Theme.body(17, .heavy)).foregroundStyle(Theme.ink.opacity(0.7)).frame(minWidth: 120, minHeight: 44)
                }
                .accessibilityIdentifier("noRevive")
            }
            .padding(24).panel(30, fill: Theme.cream).padding(.horizontal, 30)
        }
    }
}

func goalText(_ g: ChallengeGoal) -> String {
    switch g {
    case .catchGold(let n): return String(format: L("goal.gold", "Catch %d golden balls"), n)
    case .score(let n): return String(format: L("goal.score", "Score %@ points"), num(n))
    case .combo(let n): return String(format: L("goal.combo", "Reach a %d combo"), n)
    case .survive(let s): return String(format: L("goal.survive", "Survive %d seconds"), Int(s))
    case .catchKind(let k, let n):
        return k == .diamond ? String(format: L("goal.diamond", "Catch %d diamond balls"), n) : String(format: L("goal.rainbow", "Catch %d rainbow balls"), n)
    case .perfects(let n): return String(format: L("goal.perfect", "Make %d perfect catches"), n)
    }
}

func modifierText(_ m: Modifier) -> String {
    switch m {
    case .wind: return L("mod.wind", "Windy")
    case .fast: return L("mod.fast", "Fast drops")
    case .flySwarm: return L("mod.flies", "Fly swarm")
    case .bombRain: return L("mod.bombs", "Bomb rain")
    case .tinyCup: return L("mod.tiny", "Tiny cup")
    case .noHearts: return L("mod.nohearts", "No hearts")
    case .giantBalls: return L("mod.giant", "Giant balls")
    case .night: return L("mod.night", "Night")
    }
}

struct PauseView: View {
    @Environment(AppModel.self) private var model
    let resume: () -> Void
    let restart: () -> Void
    let home: () -> Void
    var body: some View {
        @Bindable var m = model
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 14) {
                Text(L("pause.title", "Paused")).font(Theme.title(40)).foregroundStyle(.white).outlined(3)
                Button(action: resume) { Label(L("pause.resume", "Resume"), systemImage: "play.fill").font(Theme.title(24)).frame(maxWidth: .infinity) }
                    .candy(Theme.mint, Theme.mintDeep).accessibilityIdentifier("resume")
                Button(action: restart) { Label(L("pause.restart", "Restart"), systemImage: "arrow.counterclockwise").font(Theme.title(22)).frame(maxWidth: .infinity) }
                    .candy(Theme.sun, Theme.sunDeep)
                Button(action: home) { Label(L("pause.home", "Home"), systemImage: "house.fill").font(Theme.title(22)).frame(maxWidth: .infinity) }
                    .candy(Theme.sky, Theme.skyDeep).accessibilityIdentifier("pauseHome")
                VStack(spacing: 8) {
                    HStack { Image(systemName: "music.note"); Slider(value: $m.musicVolume, in: 0...1) }
                    HStack { Image(systemName: "speaker.wave.2.fill"); Slider(value: $m.sfxVolume, in: 0...1) }
                }
                .foregroundStyle(Theme.ink).tint(Theme.coral).padding(.top, 4)
            }
            .padding(24).panel(30, fill: Theme.cream).padding(.horizontal, 40)
        }
    }
}
