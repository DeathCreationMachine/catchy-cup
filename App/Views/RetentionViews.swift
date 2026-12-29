import SwiftUI
import CatchyCore

struct DailyView: View {
    @Environment(AppModel.self) private var model
    @State private var claimed: Reward? = nil
    var body: some View {
        let p = model.profile
        let canClaim = p.daily.canClaim(today: model.today)
        ZStack {
            WorldBackground(id: "sakura", dim: 0.05)
            VStack(spacing: 0) {
                ScreenHeader(title: L("daily.title", "Daily Rewards"), back: { model.go(.home) }) { CurrencyPill(icon: "icon_coin", value: p.coins) }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 12) {
                            ForEach(0..<6, id: \.self) { i in dayCard(i) }
                        }
                        dayCard(6).frame(maxWidth: .infinity)
                        if canClaim {
                            Button { claimed = model.claimDaily() } label: {
                                Label(L("daily.claim", "Claim"), systemImage: "gift.fill").font(Theme.title(30)).frame(maxWidth: .infinity)
                            }
                            .candy(Theme.sun, Theme.sunDeep, radius: 28).accessibilityIdentifier("claimDaily")
                        } else {
                            Text(L("daily.comeback", "Come back tomorrow for your next gift!")).font(Theme.body(17, .heavy)).foregroundStyle(Theme.ink)
                                .padding(14).frame(maxWidth: .infinity).panel(20, fill: Theme.cream)
                            if p.daily.canClaimAdBonus(today: model.today) && !AppModel.uiTesting {
                                Button {
                                    Ads.shared.showRewarded(placement: "daily_bonus") { ok in if ok { model.claimDailyAdBonus() } }
                                } label: {
                                    Label(L("daily.bonus", "Watch a video: get today's gift again"), systemImage: "play.rectangle.fill").font(Theme.title(18)).frame(maxWidth: .infinity)
                                }
                                .candy(Theme.grape, Theme.grapeDeep)
                            }
                        }
                        Text(L("daily.nopressure", "Missed a day? No worries: your calendar waits for you and never resets.")).font(Theme.body(13, .bold))
                            .foregroundStyle(Theme.ink.opacity(0.75)).multilineTextAlignment(.center).padding(.horizontal, 20)
                    }
                    .padding(16)
                }
            }
            if let r = claimed { claimPopup(r) }
        }
    }

    private func dayCard(_ i: Int) -> some View {
        let d = model.profile.daily
        let r = DailyState.reward(index: i, cycles: d.cycles)
        let done = i < d.nextIndex
        let isNext = i == d.nextIndex
        let today = isNext && d.canClaim(today: model.today)
        let lab = rewardLabel(r)
        return VStack(spacing: 4) {
            Text(String(format: L("daily.day", "Day %d"), i + 1)).font(Theme.title(17)).foregroundStyle(today ? .white : Theme.ink)
            if case .cosmetic(let key) = r, key.hasPrefix("cup.") {
                CupCharacter(cup: String(key.dropFirst(4)), face: "happy", size: 76)
            } else {
                Image(lab.0).resizable().frame(width: i == 6 ? 64 : 44, height: i == 6 ? 64 : 44)
            }
            Text(i == 6 && d.cycles == 0 ? L("daily.exclusive", "Exclusive cup!") : lab.1).font(Theme.title(17)).foregroundStyle(today ? .white : Theme.ink)
        }
        .padding(.vertical, 10).frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 20).fill(today ? Theme.coral : (done ? Color(red: 0.88, green: 0.97, blue: 0.92) : .white)))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.ink, lineWidth: today ? 3.5 : 2.5))
        .overlay {
            if done {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 34, weight: .heavy)).foregroundStyle(Theme.mintDeep)
                    .background(Circle().fill(.white)).rotationEffect(.degrees(-12))
            }
        }
        .scaleEffect(today ? 1.04 : 1)
    }

    private func claimPopup(_ r: Reward) -> some View {
        let lab = rewardLabel(r)
        return ZStack {
            Color.black.opacity(0.45).ignoresSafeArea().onTapGesture { claimed = nil }
            VStack(spacing: 14) {
                Text(L("daily.got", "You got")).font(Theme.title(32)).foregroundStyle(Theme.ink)
                if case .cosmetic(let key) = r, key.hasPrefix("cup.") { CupCharacter(cup: String(key.dropFirst(4)), face: "happy", size: 140) }
                else { Image(lab.0).resizable().frame(width: 90, height: 90) }
                Text(lab.1).font(Theme.title(36)).foregroundStyle(Theme.ink)
                Button { claimed = nil } label: { Text(L("common.yay", "Yay!")).font(Theme.title(24)).frame(maxWidth: .infinity) }.candy(Theme.mint, Theme.mintDeep)
            }
            .padding(26).panel(30, fill: Theme.cream).padding(.horizontal, 50)
        }
    }
}

struct MissionsView: View {
    @Environment(AppModel.self) private var model
    @State private var tab = 0
    var body: some View {
        ZStack {
            WorldBackground(id: "ocean", dim: 0.05)
            VStack(spacing: 0) {
                ScreenHeader(title: L("missions.title", "Missions"), back: { model.go(.home) }) { CurrencyPill(icon: "icon_coin", value: model.profile.coins) }
                HStack(spacing: 8) {
                    tabButton(0, L("missions.dailyTab", "Daily"))
                    tabButton(1, L("missions.weeklyTab", "Weekly"))
                    tabButton(2, L("missions.achTab", "Trophies"))
                }
                .padding(.vertical, 10)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        let ms = model.profile.missions
                        if tab == 0 { ForEach(ms.daily) { m in missionRow(m) } }
                        if tab == 1 { ForEach(ms.weeklies) { m in missionRow(m) } }
                        if tab == 2 {
                            ForEach(Achievement.all) { a in achRow(a) }
                            Button { GameCenter.shared.showAchievements() } label: {
                                Label(L("missions.gc", "Game Center achievements"), systemImage: "gamecontroller.fill").font(Theme.title(18)).frame(maxWidth: .infinity)
                            }
                            .candy(Theme.grape, Theme.grapeDeep)
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 30)
                }
            }
        }
        .onAppear { var p = model.profile; p.missions.refresh(today: model.today); if p != model.profile { model.profile = p } }
    }

    private func tabButton(_ i: Int, _ t: String) -> some View {
        Button { tab = i; Sound.play("tap") } label: {
            Text(t).font(Theme.title(17)).foregroundStyle(tab == i ? .white : Theme.ink).padding(.horizontal, 16).padding(.vertical, 8)
                .background(Capsule().fill(tab == i ? Theme.skyDeep : .white).overlay(Capsule().stroke(Theme.ink, lineWidth: 2.5)))
        }
        .accessibilityIdentifier("mtab.\(i)")
    }

    private func missionRow(_ m: Mission) -> some View {
        let ms = model.profile.missions
        let v = ms.progress[m.id, default: 0]
        let done = v >= m.target
        let claimed = ms.claimed.contains(m.id)
        let lab = rewardLabel(m.reward)
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(missionText(m)).font(Theme.body(16, .heavy)).foregroundStyle(Theme.ink)
                ProgressView(value: Double(min(v, m.target)), total: Double(m.target)).tint(done ? Theme.mint : Theme.sky)
                Text("\(min(v, m.target)) / \(m.target)").font(Theme.body(12, .heavy)).foregroundStyle(Theme.ink.opacity(0.6)).monospacedDigit()
            }
            Spacer(minLength: 0)
            if claimed {
                Image(systemName: "checkmark.seal.fill").font(.system(size: 32)).foregroundStyle(Theme.mintDeep)
            } else {
                Button { model.claimMission(m) } label: {
                    HStack(spacing: 4) { Image(lab.0).resizable().frame(width: 22, height: 22); Text(lab.1).font(Theme.title(17)) }
                }
                .candy(done ? Theme.sun : Color(white: 0.75), done ? Theme.sunDeep : Color(white: 0.55), radius: 16).disabled(!done)
            }
        }
        .padding(14).panel(22)
    }

    private func achRow(_ a: Achievement) -> some View {
        let p = model.profile
        let v = min(p.value(a.metric), a.target)
        let got = p.achievements.contains(a.id)
        let lab = rewardLabel(a.reward)
        return HStack(spacing: 12) {
            Image(systemName: got ? "rosette" : "lock.circle").font(.system(size: 30, weight: .heavy)).foregroundStyle(got ? Theme.sunDeep : Theme.ink.opacity(0.35)).frame(width: 40)
            VStack(alignment: .leading, spacing: 5) {
                Text(Lang.isArabic ? a.ar : a.en).font(Theme.body(15, .heavy)).foregroundStyle(Theme.ink)
                ProgressView(value: Double(v), total: Double(a.target)).tint(got ? Theme.sun : Theme.sky)
            }
            Spacer(minLength: 0)
            HStack(spacing: 3) { Image(lab.0).resizable().frame(width: 20, height: 20); Text(lab.1).font(Theme.title(14)).foregroundStyle(Theme.ink) }.opacity(got ? 0.5 : 1)
        }
        .padding(12).panel(20, fill: got ? Color(red: 1, green: 0.97, blue: 0.85) : .white)
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    var body: some View {
        @Bindable var m = model
        ZStack {
            WorldBackground(id: model.profile.selectedID(.background), dim: 0.15)
            VStack(spacing: 0) {
                ScreenHeader(title: L("settings.title", "Settings"), back: { model.go(.home) }) { EmptyView() }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        group(L("settings.language", "Language")) {
                            HStack(spacing: 8) {
                                langChip(.system, L("settings.system", "System"))
                                langChip(.en, "English")
                                langChip(.ar, "العربية")
                            }
                        }
                        group(L("settings.sound", "Sound")) {
                            HStack(spacing: 10) { Image(systemName: "music.note").frame(width: 26); Text(L("settings.music", "Music")).frame(width: 80, alignment: .leading); Slider(value: $m.musicVolume, in: 0...1) }
                            HStack(spacing: 10) { Image(systemName: "speaker.wave.2.fill").frame(width: 26); Text(L("settings.sfx", "Effects")).frame(width: 80, alignment: .leading); Slider(value: $m.sfxVolume, in: 0...1) }
                            Toggle(isOn: $m.haptics) { Label(L("settings.haptics", "Vibration"), systemImage: "iphone.radiowaves.left.and.right") }
                        }
                        group(L("settings.play", "Gameplay")) {
                            Toggle(isOn: $m.leftHanded) { Label(L("settings.lefty", "Arm from the right (left-handed)"), systemImage: "hand.raised.fill") }
                            Toggle(isOn: $m.reduceShake) { Label(L("settings.shake", "Reduce screen shake"), systemImage: "waveform.path") }
                        }
                        group(L("settings.account", "Purchases & privacy")) {
                            row("arrow.clockwise", L("shop.restore", "Restore Purchases")) { Task { await model.store.restore() } }
                            Toggle(isOn: $m.analytics) { Label(L("settings.analytics", "Share anonymous stats"), systemImage: "chart.bar.fill") }
                            if Ads.shared.privacyOptionsRequired { row("hand.raised.square.fill", L("settings.adprivacy", "Ad privacy choices")) { Ads.shared.showPrivacyOptions() } }
                            row("lock.shield.fill", L("settings.privacy", "Privacy Policy")) { openURL(Links.privacy) }
                            row("doc.text.fill", L("settings.terms", "Terms of Use")) { openURL(Links.terms) }
                        }
                        group(L("settings.more", "More")) {
                            row("trophy.fill", L("settings.gc", "Game Center")) { GameCenter.shared.showLeaderboards() }
                            row("envelope.fill", L("settings.contact", "Contact support")) { openURL(Links.mail) }
                            row("questionmark.circle.fill", L("settings.help", "Help & support")) { openURL(Links.support) }
                        }
                        VStack(spacing: 4) {
                            Text("Catchy Cup " + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"))
                            Text("© SQUiDSAiF")
                        }
                        .font(Theme.body(13, .heavy)).foregroundStyle(.white).shadow(color: Theme.ink, radius: 0, x: 0, y: 1.5).padding(.bottom, 30)
                    }
                    .padding(.horizontal, 16).padding(.top, 12)
                }
            }
        }
        .alert(L("shop.title", "Shop"), isPresented: Binding(get: { model.store.message != nil }, set: { if !$0 { model.store.message = nil } })) {
            Button(L("common.ok", "OK")) { model.store.message = nil }
        } message: { Text(model.store.message ?? "") }
    }

    private func group<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(Theme.title(20)).foregroundStyle(Theme.coralDeep)
            content()
        }
        .font(Theme.body(15, .bold)).foregroundStyle(Theme.ink).tint(Theme.mint)
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).panel(22)
    }

    private func row(_ icon: String, _ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: { Sound.play("tap"); action() }) {
            HStack { Label(title, systemImage: icon); Spacer(); Image(systemName: Lang.isArabic ? "chevron.left" : "chevron.right").foregroundStyle(Theme.ink.opacity(0.4)) }
                .frame(minHeight: 36).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func langChip(_ l: AppLanguage, _ title: String) -> some View {
        Button { model.setLanguage(l); Sound.play("tap") } label: {
            Text(title).font(Theme.body(15, .heavy)).foregroundStyle(model.language == l ? .white : Theme.ink)
                .padding(.horizontal, 14).padding(.vertical, 9).frame(maxWidth: .infinity)
                .background(Capsule().fill(model.language == l ? Theme.coral : Color(white: 0.95)).overlay(Capsule().stroke(Theme.ink, lineWidth: 2)))
        }
        .accessibilityIdentifier("lang.\(l.rawValue)")
    }
}
