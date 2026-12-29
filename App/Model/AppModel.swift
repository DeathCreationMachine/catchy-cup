import SwiftUI
import CatchyCore

enum Screen: Equatable {
    case home, modes, challenges, game, collection, shop, daily, missions, settings
}

struct GameConfig: Equatable {
    var mode: GameMode
    var challenge: Challenge?
}

@MainActor
@Observable
final class AppModel {
    static let args = ProcessInfo.processInfo.arguments
    static let uiTesting = args.contains("-ui-testing")
    static let demo = args.contains("-demo")
    static func arg(_ name: String) -> String? {
        guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
        return args[i + 1]
    }

    var profile = PlayerProfile() { didSet { save() } }
    var screen: Screen = .home
    var config = GameConfig(mode: .classic, challenge: nil)
    var gameID = UUID()
    var lastRun: RunSummary? = nil
    var lastRewards: RunRewards? = nil
    var toasts: [Toast] = []
    var language: AppLanguage = Lang.override
    var store = Store()
    var musicVolume: Double = Double(Sound.musicVolume) { didSet { Sound.musicVolume = Float(musicVolume); UserDefaults.standard.set(Float(musicVolume), forKey: "cc.music"); Sound.refreshMusic() } }
    var sfxVolume: Double = Double(Sound.sfxVolume) { didSet { Sound.sfxVolume = Float(sfxVolume); UserDefaults.standard.set(Float(sfxVolume), forKey: "cc.sfx") } }
    var haptics: Bool = Haptics.enabled { didSet { Haptics.enabled = haptics; UserDefaults.standard.set(haptics, forKey: "cc.haptics") } }
    var reduceShake: Bool = UserDefaults.standard.bool(forKey: "cc.noshake") { didSet { UserDefaults.standard.set(reduceShake, forKey: "cc.noshake") } }
    var leftHanded: Bool = UserDefaults.standard.bool(forKey: "cc.lefty") { didSet { UserDefaults.standard.set(leftHanded, forKey: "cc.lefty") } }
    var analytics: Bool = Analytics.enabled { didSet { Analytics.enabled = analytics } }
    var showTutorial = false
    private var saving = false
    private let saveKey = "cc.profile.v1"

    init() {
        if Self.uiTesting {
            profile = Self.demo ? Self.demoProfile() : PlayerProfile()
            if let l = Self.arg("-lang") { Lang.override = AppLanguage(rawValue: l) ?? .system } else { Lang.override = .en }
            language = Lang.override
            store.demo = true
            Ads.shared.disabled = true
            GameCenter.shared.disabled = true
        } else if let d = UserDefaults.standard.data(forKey: saveKey), let p = try? JSONDecoder().decode(PlayerProfile.self, from: d) {
            profile = p
        }
        var p = profile
        p.missions.refresh(today: today)
        if p != profile { profile = p }
        store.grant = { [weak self] id in self?.applyPurchase(id) }
        if let s = Self.arg("-screen") { route(s) }
    }

    var today: Int { DayClock.day() }

    private func save() {
        guard !Self.uiTesting, let d = try? JSONEncoder().encode(profile) else { return }
        UserDefaults.standard.set(d, forKey: saveKey)
    }

    func setLanguage(_ l: AppLanguage) {
        Lang.override = l
        language = l
        Analytics.track("language", ["lang": l.rawValue])
    }

    func go(_ s: Screen) {
        withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) { screen = s }
        Analytics.track("screen", ["name": "\(s)"])
    }

    func play(_ mode: GameMode, challenge: Challenge? = nil) {
        config = GameConfig(mode: mode, challenge: challenge)
        gameID = UUID()
        lastRun = nil; lastRewards = nil
        showTutorial = !profile.tutorialDone && mode == .classic && !Self.uiTesting
        go(.game)
        Analytics.track("game_start", ["mode": mode.rawValue, "challenge": challenge?.id ?? 0, "cup": profile.selectedID(.cup)])
    }

    func restart() { play(config.mode, challenge: config.challenge) }

    /// Records a finished run (after revive is no longer possible).
    func finish(_ run: RunSummary) {
        var p = profile
        let r = p.record(run, today: today)
        p.tutorialDone = true
        profile = p
        lastRun = run; lastRewards = r
        GameCenter.shared.submit(run)
        GameCenter.shared.report(profile)
        Ads.shared.gameFinished()
        Analytics.track("game_end", ["mode": run.mode.rawValue, "score": run.score, "duration": Int(run.duration), "combo": run.bestCombo,
                                     "won": run.won, "cup": profile.selectedID(.cup), "games": profile.stats.games])
        for a in r.achievements {
            if let ach = Achievement.all.first(where: { $0.id == a }) { toast("rosette", L("toast.achievement", "Achievement unlocked") + ": " + (Lang.isArabic ? ach.ar : ach.en)) }
        }
        for l in r.levelUps { toast("arrow.up.circle.fill", String(format: L("toast.level", "Level %d reached!"), l)) }
        for m in r.missionsDone where !m.isEmpty { _ = m; toast("checkmark.seal.fill", L("toast.mission", "Mission complete! Claim it in Missions.")) }
        if profile.stats.games == 1 { Ads.shared.startIfNeeded() }
    }

    func toast(_ icon: String, _ text: String) {
        let t = Toast(icon: icon, text: text)
        withAnimation(.spring()) { toasts.append(t) }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            withAnimation(.easeOut) { self.toasts.removeAll { $0.id == t.id } }
        }
    }

    func applyPurchase(_ id: String) {
        var p = profile
        let g = p.applyPurchase(id)
        _ = p.checkAchievements()
        profile = p
        if !g.isEmpty { Sound.play("unlock") }
    }

    func grant(_ r: Reward) {
        var p = profile
        p.grant(r)
        _ = p.checkAchievements()
        profile = p
    }

    func claimDaily() -> Reward? {
        var p = profile
        guard let r = p.daily.claim(today: today) else { return nil }
        p.grant(r)
        _ = p.checkAchievements()
        profile = p
        Sound.play("coin"); Haptics.success()
        Analytics.track("daily_claim", ["index": p.daily.nextIndex])
        return r
    }

    func claimDailyAdBonus() {
        var p = profile
        guard p.daily.canClaimAdBonus(today: today) else { return }
        let idx = (p.daily.nextIndex + 6) % 7
        if case .coins(let c) = DailyState.reward(index: idx, cycles: 0) { p.coins += c } else { p.gems += 10 }
        p.daily.adBonusDay = today
        profile = p
        Sound.play("coin")
    }

    func claimMission(_ m: Mission) {
        var p = profile
        guard let r = p.missions.claim(m) else { return }
        p.grant(r)
        profile = p
        Sound.play("coin"); Haptics.success()
        Analytics.track("mission_claim", ["kind": m.kind.rawValue, "weekly": m.weekly])
    }

    func buy(_ c: Cosmetic) -> PlayerProfile.BuyResult {
        var p = profile
        let r = p.buy(c)
        if r == .ok { _ = p.select(c); _ = p.checkAchievements(); profile = p; Sound.play("unlock"); Haptics.success()
            Analytics.track("cosmetic_unlock", ["item": c.key]) }
        return r
    }

    func select(_ c: Cosmetic) {
        var p = profile
        if p.select(c) { profile = p; Sound.play("tap"); Analytics.track("cosmetic_select", ["item": c.key]) }
    }

    private func route(_ s: String) {
        switch s {
        case "modes": screen = .modes
        case "challenges": screen = .challenges
        case "collection": screen = .collection
        case "shop": screen = .shop
        case "daily": screen = .daily
        case "missions": screen = .missions
        case "settings": screen = .settings
        case "play", "combo", "rush", "gameover": config = GameConfig(mode: .classic, challenge: nil); screen = .game
        case "timeattack": config = GameConfig(mode: .timeAttack, challenge: nil); screen = .game
        case "challenge": config = GameConfig(mode: .challenge, challenge: Challenge.all[7]); screen = .game
        default: screen = .home
        }
    }

    static func demoProfile() -> PlayerProfile {
        var p = PlayerProfile()
        p.coins = 2450; p.gems = 180; p.xp = PlayerProfile.xpFor(level: 7) + 60
        p.best = ["classic": 1860, "timeAttack": 940, "endless": 2310]
        p.owned.formUnion(["cup.strawberry", "cup.chocolate", "cup.matcha", "cup.lemon", "cup.bubblegum", "cup.ocean", "face.wink", "face.cat",
                           "background.sunset", "background.ocean", "effect.hearts", "sleeve.pink", "sleeve.stripes", "cup.rainbow"])
        p.selected = ["cup": "classic", "face": "smile", "background": "sunny", "effect": "sparkle", "sleeve": "mint"]
        p.stats.games = 23; p.stats.totalGold = 812; p.stats.bestCombo = 31; p.stats.bestSurvival = 142; p.stats.totalPerfects = 64
        p.stats.totalRainbow = 19; p.stats.totalDiamond = 6; p.stats.challengesWon = 7
        p.achievements = ["gold50", "gold500", "survive60", "combo10", "combo25", "score1000", "perfect50", "collector5"]
        p.challengeStars = [1: 3, 2: 3, 3: 2, 4: 3, 5: 1, 6: 2, 7: 3]
        p.daily.nextIndex = 3; p.daily.lastClaimDay = DayClock.day() - 1
        p.tutorialDone = true
        p.missions.refresh(today: DayClock.day())
        if let m = p.missions.daily.first { p.missions.progress[m.id] = m.target }
        if p.missions.daily.count > 1 { let m = p.missions.daily[1]; p.missions.progress[m.id] = m.target / 2 }
        if let w = p.missions.weeklies.first { p.missions.progress[w.id] = w.target * 2 / 3 }
        return p
    }
}
