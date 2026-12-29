import SwiftUI
import CatchyCore

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @State private var bob = false
    @State private var drop = false

    var body: some View {
        let p = model.profile
        ZStack {
            WorldBackground(id: p.selectedID(.background))
            VStack(spacing: 0) {
                topBar
                Image("logo").resizable().scaledToFit().frame(maxWidth: 340).padding(.top, 4)
                    .accessibilityLabel("Catchy Cup")
                Text(L("home.tagline", "Catch the gold. Dodge the flies!")).font(Theme.body(16, .heavy)).foregroundStyle(.white)
                    .shadow(color: Theme.ink, radius: 0, x: 0, y: 2).padding(.top, -6)
                Spacer(minLength: 6)
                hero
                Spacer(minLength: 6)
                if p.bestOverall > 0 {
                    HStack(spacing: 6) {
                        Image(systemName: "crown.fill").foregroundStyle(Theme.sun)
                        Text(L("home.best", "Best") + " " + num(p.bestScore(.classic))).font(Theme.title(20)).foregroundStyle(.white)
                    }
                    .outlined(1.5).padding(.bottom, 8)
                }
                Button { model.play(.classic) } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "play.fill").font(.system(size: 30, weight: .black))
                        Text(L("home.play", "PLAY")).font(Theme.title(42))
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .candy(Theme.sun, Theme.sunDeep, radius: 30)
                .padding(.horizontal, 40)
                .scaleEffect(bob ? 1.03 : 0.98)
                .accessibilityIdentifier("play")
                Button { model.go(.modes) } label: {
                    Label(L("home.modes", "Game Modes"), systemImage: "square.grid.2x2.fill").font(Theme.title(22)).frame(maxWidth: .infinity)
                }
                .candy(Theme.grape, Theme.grapeDeep).padding(.horizontal, 70).padding(.top, 12)
                .accessibilityIdentifier("modes")
                grid.padding(.top, 16).padding(.bottom, 10)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { bob = true }
            withAnimation(.easeIn(duration: 1.4).repeatForever(autoreverses: false)) { drop = true }
            Sound.startMusic()
        }
    }

    private var topBar: some View {
        let p = model.profile
        return HStack(spacing: 8) {
            HStack(spacing: 6) {
                ZStack {
                    Circle().fill(Theme.grape).overlay(Circle().stroke(Theme.ink, lineWidth: 2.5))
                    Text("\(p.level)").font(Theme.title(20)).foregroundStyle(.white)
                }
                .frame(width: 40, height: 40)
                ProgressView(value: p.levelProgress).tint(Theme.grape).frame(width: 46)
            }
            .padding(.trailing, 8).padding(.leading, 3).frame(height: 44)
            .background(Capsule().fill(.white.opacity(0.92)).overlay(Capsule().stroke(Theme.ink, lineWidth: 2.5)))
            .accessibilityElement(children: .ignore).accessibilityLabel(String(format: L("common.level", "Lv %d"), p.level))
            Spacer(minLength: 4)
            CurrencyPill(icon: "icon_coin", value: p.coins)
            CurrencyPill(icon: "icon_gem", value: p.gems) { model.go(.shop) }
        }
        .padding(.horizontal, 14).padding(.top, 6)
    }

    private var hero: some View {
        let p = model.profile
        return ZStack {
            Ellipse().fill(Theme.ink.opacity(0.18)).frame(width: 170, height: 26).offset(y: 118).blur(radius: 4)
            ForEach(0..<3, id: \.self) { i in
                Image(i == 1 ? "item_rainbow" : "item_gold").resizable().frame(width: 40, height: 40)
                    .offset(x: CGFloat(i - 1) * 46, y: drop ? -30 : -170 - CGFloat(i) * 30)
                    .opacity(drop ? 0 : 1)
            }
            CupCharacter(cup: p.selectedID(.cup), face: p.selectedID(.face), size: 210, showHand: true)
                .rotationEffect(.degrees(bob ? 3 : -3), anchor: .bottom)
                .offset(y: bob ? -6 : 4)
        }
        .frame(height: 250)
    }

    private var grid: some View {
        let p = model.profile
        let dailyReady = p.daily.canClaim(today: model.today)
        let missionReady = (p.missions.daily + p.missions.weeklies).filter { p.missions.isComplete($0) && !p.missions.claimed.contains($0.id) }.count
        return HStack(spacing: 10) {
            homeButton("cup.and.saucer.fill", L("home.cups", "Cups"), Theme.coral, Theme.coralDeep, id: "cups") { model.go(.collection) }
            homeButton("bag.fill", L("home.shop", "Shop"), Theme.mint, Theme.mintDeep, id: "shop") { model.go(.shop) }
            homeButton("gift.fill", L("home.daily", "Daily"), Theme.sun, Theme.sunDeep, badge: dailyReady ? "!" : nil, id: "daily") { model.go(.daily) }
            homeButton("checklist", L("home.missions", "Missions"), Theme.sky, Theme.skyDeep, badge: missionReady > 0 ? "\(missionReady)" : nil, id: "missions") { model.go(.missions) }
            homeButton("trophy.fill", L("home.ranks", "Ranks"), Theme.grape, Theme.grapeDeep, id: "ranks") { GameCenter.shared.showLeaderboards() }
            homeButton("gearshape.fill", L("home.settings", "Settings"), Color(white: 0.62), Color(white: 0.45), id: "settings") { model.go(.settings) }
        }
        .padding(.horizontal, 10)
    }

    private func homeButton(_ icon: String, _ title: String, _ c: Color, _ d: Color, badge: String? = nil, id: String, _ action: @escaping () -> Void) -> some View {
        VStack(spacing: 4) {
            Button(action: action) {
                Image(systemName: icon).font(.system(size: 21, weight: .heavy)).frame(width: 22, height: 24)
            }
            .candy(c, d, radius: 18)
            .overlay(alignment: .topTrailing) {
                if let badge {
                    Text(badge).font(Theme.title(13)).foregroundStyle(.white).frame(minWidth: 20, minHeight: 20)
                        .background(Circle().fill(Theme.coral).overlay(Circle().stroke(.white, lineWidth: 2))).offset(x: 6, y: -6)
                }
            }
            .accessibilityLabel(title).accessibilityIdentifier(id)
            Text(title).font(Theme.title(13)).foregroundStyle(.white).outlined(1.2).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }
}

struct ModesView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let p = model.profile
        ZStack {
            WorldBackground(id: p.selectedID(.background), dim: 0.12)
            VStack(spacing: 0) {
                ScreenHeader(title: L("modes.title", "Game Modes"), back: { model.go(.home) }) { EmptyView() }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        card(.classic, "cup.and.saucer.fill", L("mode.classic", "Classic"), L("mode.classic.d", "3 lives. Miss 3 golden balls and you lose a life. How long can you last?"), Theme.sun, Theme.sunDeep, best: p.bestScore(.classic))
                        card(.timeAttack, "stopwatch.fill", L("mode.ta", "Time Attack"), L("mode.ta.d", "60 seconds. Catch as much gold as you can. Hearts add time, bombs steal it."), Theme.coral, Theme.coralDeep, best: p.bestScore(.timeAttack))
                        Button { model.go(.challenges) } label: {
                            modeLabel("flag.checkered", L("mode.challenge", "Challenges"), String(format: L("mode.challenge.d", "30 missions with wind, fly swarms, bomb rain and more. %d / 30 cleared."), p.challengeStars.count), trailing: "\(p.challengeStars.values.reduce(0, +)) ★")
                        }
                        .candy(Theme.mint, Theme.mintDeep, radius: 26).accessibilityIdentifier("mode.challenge")
                        card(.endless, "infinity", L("mode.endless", "Endless"), L("mode.endless.d", "Misses don't cost lives, but it keeps getting faster. Forever."), Theme.grape, Theme.grapeDeep, best: p.bestScore(.endless))
                    }
                    .padding(.horizontal, 18).padding(.vertical, 16)
                }
            }
        }
    }

    private func card(_ mode: GameMode, _ icon: String, _ title: String, _ desc: String, _ c: Color, _ d: Color, best: Int) -> some View {
        Button { model.play(mode) } label: {
            modeLabel(icon, title, desc, trailing: best > 0 ? num(best) : nil)
        }
        .candy(c, d, radius: 26).accessibilityIdentifier("mode.\(mode.rawValue)")
    }

    private func modeLabel(_ icon: String, _ title: String, _ desc: String, trailing: String?) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 34, weight: .heavy)).frame(width: 52)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(Theme.title(28))
                Text(desc).font(Theme.body(14, .bold)).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true).opacity(0.95)
            }
            Spacer(minLength: 0)
            if let trailing {
                VStack(spacing: 0) {
                    Image(systemName: "crown.fill").font(.system(size: 14))
                    Text(trailing).font(Theme.title(18))
                }
            }
        }
        .padding(.vertical, 6)
    }
}

struct ChallengesView: View {
    @Environment(AppModel.self) private var model
    @State private var picked: Challenge? = nil
    var body: some View {
        let p = model.profile
        ZStack {
            WorldBackground(id: "sunset", dim: 0.08)
            VStack(spacing: 0) {
                ScreenHeader(title: L("mode.challenge", "Challenges"), back: { model.go(.modes) }) {
                    Text("\(p.challengeStars.values.reduce(0, +))/90 ★").font(Theme.title(18)).foregroundStyle(.white).outlined(1.5)
                }
                ScrollView(showsIndicators: false) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 16) {
                        ForEach(Challenge.all) { c in
                            let unlocked = c.id <= p.challengesUnlocked
                            let stars = p.challengeStars[c.id] ?? 0
                            Button { if unlocked { picked = c } else { Haptics.hurt() } } label: {
                                VStack(spacing: 2) {
                                    if unlocked { Text("\(c.id)").font(Theme.title(24)) } else { Image(systemName: "lock.fill").font(.system(size: 20, weight: .heavy)) }
                                    HStack(spacing: 0) {
                                        ForEach(0..<3, id: \.self) { i in Image(systemName: "star.fill").font(.system(size: 9)).foregroundStyle(i < stars ? Theme.sun : .white.opacity(0.45)) }
                                    }
                                }
                                .frame(width: 34, height: 40)
                            }
                            .candy(unlocked ? (stars > 0 ? Theme.mint : Theme.sky) : Color(white: 0.7), unlocked ? (stars > 0 ? Theme.mintDeep : Theme.skyDeep) : Color(white: 0.5), radius: 18)
                            .accessibilityIdentifier("challenge.\(c.id)")
                        }
                    }
                    .padding(18)
                }
            }
            if let c = picked { detail(c) }
        }
    }

    private func detail(_ c: Challenge) -> some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { picked = nil }
            VStack(spacing: 14) {
                Text(String(format: L("challenge.n", "Challenge %d"), c.id)).font(Theme.title(34)).foregroundStyle(Theme.ink)
                Text(goalText(c.goal)).font(Theme.body(20, .heavy)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                HStack(spacing: 8) {
                    if let t = c.timeLimit { chip("stopwatch.fill", String(format: L("challenge.time", "%d s"), Int(t))) }
                    chip("heart.fill", "\(c.lives)")
                }
                if !c.modifiers.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(Array(c.modifiers).sorted { $0.rawValue < $1.rawValue }, id: \.self) { m in chip("sparkles", modifierText(m)) }
                    }
                }
                HStack(spacing: 6) {
                    Image("icon_coin").resizable().frame(width: 28, height: 28)
                    Text("+\(c.rewardCoins)").font(Theme.title(22)).foregroundStyle(Theme.ink)
                }
                Button { let ch = c; picked = nil; model.play(.challenge, challenge: ch) } label: {
                    Label(L("challenge.go", "Start"), systemImage: "play.fill").font(Theme.title(26)).frame(maxWidth: .infinity)
                }
                .candy(Theme.sun, Theme.sunDeep).accessibilityIdentifier("challengeStart")
            }
            .padding(24).panel(30, fill: Theme.cream).padding(.horizontal, 28)
        }
    }

    private func chip(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 4) { Image(systemName: icon); Text(text).lineLimit(1) }
            .font(Theme.body(13, .heavy)).foregroundStyle(Theme.ink)
            .padding(.horizontal, 10).padding(.vertical, 6).background(Capsule().fill(.white).overlay(Capsule().stroke(Theme.ink, lineWidth: 2)))
    }
}
