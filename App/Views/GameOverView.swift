import SwiftUI
import CatchyCore

struct GameOverView: View {
    @Environment(AppModel.self) private var model
    let run: RunSummary
    let rewards: RunRewards
    @Binding var doubled: Bool
    let again: () -> Void
    let home: () -> Void
    @State private var appear = false

    private var title: String {
        if run.mode == .challenge { return run.won ? L("over.cleared", "Challenge Clear!") : L("over.failed", "So close!") }
        if run.mode == .timeAttack { return L("over.timeup", "Time's Up!") }
        return rewards.newBest ? L("over.newbest", "New Best!") : L("over.title", "Game Over")
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.42).ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    Text(title).font(Theme.title(44)).foregroundStyle(LinearGradient(colors: [.white, Theme.sun], startPoint: .top, endPoint: .bottom))
                        .outlined(3).scaleEffect(appear ? 1 : 0.4).padding(.top, 30)
                    ZStack {
                        if rewards.newBest || run.won {
                            Image(systemName: "sparkles").font(.system(size: 120)).foregroundStyle(Theme.sun.opacity(0.7)).rotationEffect(.degrees(appear ? 20 : -20))
                        }
                        CupCharacter(cup: model.profile.selectedID(.cup), face: rewards.newBest || run.won ? "happy" : "smile", size: 140)
                            .offset(y: appear ? 0 : 30)
                    }
                    if run.mode == .challenge && run.won {
                        HStack(spacing: 6) {
                            ForEach(0..<3, id: \.self) { i in
                                Image(systemName: "star.fill").font(.system(size: 40, weight: .black))
                                    .foregroundStyle(i < run.stars ? Theme.sun : Color.white.opacity(0.5)).shadow(color: Theme.ink, radius: 0, x: 0, y: 3)
                            }
                        }
                    }
                    VStack(spacing: 10) {
                        Text(L("over.score", "SCORE")).font(Theme.title(18)).foregroundStyle(Theme.ink.opacity(0.6))
                        Text(num(run.score)).font(Theme.title(56)).foregroundStyle(Theme.ink).monospacedDigit()
                        if run.mode != .challenge {
                            HStack(spacing: 6) {
                                Image(systemName: "crown.fill").foregroundStyle(Theme.sunDeep)
                                Text(L("over.best", "Best") + ": " + num(model.profile.bestScore(run.mode))).font(Theme.body(17, .heavy)).foregroundStyle(Theme.ink)
                                if rewards.newBest { Text(L("over.new", "NEW")).font(Theme.title(14)).foregroundStyle(.white).padding(.horizontal, 8).padding(.vertical, 2).background(Capsule().fill(Theme.coral)) }
                            }
                        }
                        Divider().overlay(Theme.ink.opacity(0.2))
                        HStack(spacing: 18) {
                            stat("icon_coin", "+" + num(doubled ? rewards.coins * 2 : rewards.coins))
                            if rewards.gems > 0 { stat("icon_gem", "+" + num(rewards.gems)) }
                            VStack(spacing: 2) {
                                Text("x\(run.bestCombo)").font(Theme.title(22)).foregroundStyle(Theme.ink)
                                Text(L("over.combo", "best combo")).font(Theme.body(12, .bold)).foregroundStyle(Theme.ink.opacity(0.6))
                            }
                        }
                        levelBar
                        if !doubled && rewards.coins > 0 && !AppModel.uiTesting {
                            Button {
                                Ads.shared.showRewarded(placement: "double_coins") { ok in
                                    if ok { model.grant(.coins(rewards.coins)); doubled = true; Sound.play("coin") }
                                }
                            } label: {
                                Label(L("over.double", "Double coins"), systemImage: "play.rectangle.fill").font(Theme.title(20)).frame(maxWidth: .infinity)
                            }
                            .candy(Theme.grape, Theme.grapeDeep).accessibilityIdentifier("doubleCoins")
                        }
                    }
                    .padding(20).panel(28)
                    missions
                    HStack(spacing: 12) {
                        Button(action: home) { Image(systemName: "house.fill").font(.system(size: 24, weight: .heavy)).frame(width: 40, height: 30) }
                            .candy(Theme.sky, Theme.skyDeep).accessibilityLabel(L("pause.home", "Home")).accessibilityIdentifier("overHome")
                        Button(action: again) { Label(L("over.again", "Play Again"), systemImage: "arrow.counterclockwise").font(Theme.title(26)).frame(maxWidth: .infinity) }
                            .candy(Theme.sun, Theme.sunDeep).accessibilityIdentifier("playAgain")
                    }
                    .padding(.bottom, 30)
                }
                .padding(.horizontal, 22)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { appear = true }
            if rewards.newBest || run.won { Sound.play("win"); Haptics.success() }
        }
    }

    private func stat(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 6) {
            Image(icon).resizable().frame(width: 30, height: 30)
            Text(text).font(Theme.title(24)).foregroundStyle(Theme.ink)
        }
    }

    private var levelBar: some View {
        let p = model.profile
        return HStack(spacing: 8) {
            Text(String(format: L("common.level", "Lv %d"), p.level)).font(Theme.title(16)).foregroundStyle(.white)
                .padding(.horizontal, 8).padding(.vertical, 3).background(Capsule().fill(Theme.grape))
            ProgressView(value: p.levelProgress).tint(Theme.grape)
            Text("+\(rewards.xp) XP").font(Theme.body(13, .heavy)).foregroundStyle(Theme.grapeDeep)
        }
    }

    private var missions: some View {
        let ms = model.profile.missions
        return VStack(alignment: .leading, spacing: 8) {
            Text(L("missions.daily", "Daily missions")).font(Theme.title(20)).foregroundStyle(Theme.ink)
            ForEach(ms.daily) { m in
                let v = ms.progress[m.id, default: 0]
                HStack(spacing: 8) {
                    Image(systemName: v >= m.target ? "checkmark.circle.fill" : "circle").foregroundStyle(v >= m.target ? Theme.mintDeep : Theme.ink.opacity(0.4))
                    Text(missionText(m)).font(Theme.body(14, .bold)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
                    Spacer()
                    Text("\(min(v, m.target))/\(m.target)").font(Theme.body(13, .heavy)).foregroundStyle(Theme.ink.opacity(0.6)).monospacedDigit()
                }
                ProgressView(value: Double(min(v, m.target)), total: Double(m.target)).tint(Theme.mint)
            }
        }
        .padding(18).panel(24, fill: Theme.cream)
    }
}

func missionText(_ m: Mission) -> String {
    switch m.kind {
    case .catchGold: return String(format: L("m.gold", "Catch %d golden balls"), m.target)
    case .playGames: return String(format: L("m.games", "Play %d games"), m.target)
    case .reachScore: return String(format: L("m.score", "Score %d in one game"), m.target)
    case .reachCombo: return String(format: L("m.combo", "Reach a %d combo"), m.target)
    case .catchRainbow: return String(format: L("m.rainbow", "Catch %d rainbow balls"), m.target)
    case .perfects: return String(format: L("m.perfect", "Make %d perfect catches"), m.target)
    case .survive: return String(format: L("m.survive", "Survive %d seconds"), m.target)
    case .playTimeAttack: return String(format: L("m.ta", "Play Time Attack %d times"), m.target)
    case .playChallenge: return String(format: L("m.ch", "Play a challenge %d times"), m.target)
    case .catchDiamond: return String(format: L("m.diamond", "Catch %d diamond balls"), m.target)
    }
}

func rewardLabel(_ r: Reward) -> (String, String) {
    switch r {
    case .coins(let n): return ("icon_coin", num(n))
    case .gems(let n): return ("icon_gem", num(n))
    case .cosmetic(let key):
        let parts = key.split(separator: ".")
        if parts.count == 2, parts[0] == "cup" { return ("cup_\(parts[1])", L("reward.cup", "Cup")) }
        return ("icon_gem", key)
    }
}
