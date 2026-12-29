import XCTest
@testable import CatchyCore

final class RunTests: XCTestCase {
    func testScoringAndComboMultiplier() {
        var r = RunState(mode: .classic)
        for _ in 0..<4 { r.caught(.gold) }
        XCTAssertEqual(r.score, 40)
        XCTAssertEqual(r.multiplier, 1)          // combo 4 -> x1; the 5th catch reaches x2
        r.caught(.gold)
        XCTAssertEqual(r.combo, 5)
        XCTAssertEqual(r.score, 40 + 20)
        r.caught(.gold, perfect: true)
        XCTAssertEqual(r.score, 60 + 30)         // 10 * 2 = 20, perfect +50% = 30
        XCTAssertEqual(r.perfects, 1)
    }
    func testMissMeterCostsALife() {
        var r = RunState(mode: .classic)
        r.caught(.gold)
        r.missed(.gold); r.missed(.gold)
        XCTAssertEqual(r.lives, 3); XCTAssertEqual(r.missTicks, 2); XCTAssertEqual(r.combo, 0)
        let ev = r.missed(.gold)
        XCTAssertTrue(ev.contains(.lifeLost)); XCTAssertEqual(r.lives, 2); XCTAssertEqual(r.missTicks, 0)
        // Missing hazards does nothing.
        XCTAssertEqual(r.missed(.bomb), [])
    }
    func testHazardsAndGameOverAndRevive() {
        var r = RunState(mode: .classic)
        r.caught(.fly); r.touched(.bomb)
        XCTAssertEqual(r.lives, 1)
        let ev = r.caught(.bomb)
        XCTAssertTrue(ev.contains(.gameOver)); XCTAssertTrue(r.isOver); XCTAssertTrue(r.canRevive)
        r.revive()
        XCTAssertFalse(r.isOver); XCTAssertEqual(r.lives, 1); XCTAssertFalse(r.canRevive)
        r.caught(.fly)
        XCTAssertTrue(r.isOver); XCTAssertFalse(r.canRevive)
        XCTAssertEqual(r.caught(.gold), [])      // nothing counts after game over
    }
    func testRottenLosesPointsNotBelowZero() {
        var r = RunState(mode: .classic)
        r.caught(.gold); r.caught(.rotten)
        XCTAssertEqual(r.score, 0); XCTAssertEqual(r.combo, 0); XCTAssertEqual(r.lives, 3)
    }
    func testHeartsAndRush() {
        var r = RunState(mode: .classic)
        r.caught(.fly); r.caught(.heart)
        XCTAssertEqual(r.lives, 3)
        r.caught(.heart); r.caught(.heart); r.caught(.heart)
        XCTAssertEqual(r.lives, 5)
        let s = r.score; r.caught(.heart); XCTAssertEqual(r.score, s + 50)
        r.caught(.glow)
        XCTAssertTrue(r.rushActive)
        XCTAssertEqual(r.multiplier, 2)
        r.tick(RunState.rushDuration + 0.1)
        XCTAssertFalse(r.rushActive)
    }
    func testTimeAttack() {
        var r = RunState(mode: .timeAttack)
        XCTAssertEqual(r.timeLeft, 60)
        r.caught(.bomb); XCTAssertEqual(r.timeLeft, 55); XCTAssertEqual(r.lives, 3)
        r.caught(.heart); XCTAssertEqual(r.timeLeft, 60)
        r.missed(.gold); XCTAssertEqual(r.missTicks, 0)
        let ev = r.tick(61)
        XCTAssertTrue(ev.contains(.gameOver)); XCTAssertTrue(r.won); XCTAssertFalse(r.canRevive)
    }
    func testEndlessMissesOnlyBreakCombo() {
        var r = RunState(mode: .endless)
        for _ in 0..<10 { r.missed(.gold) }
        XCTAssertEqual(r.lives, 3)
    }
    func testChallengeWin() {
        let c = Challenge.all[0]
        var r = RunState(mode: .challenge, challenge: c)
        for _ in 0..<14 { r.caught(.gold) }
        XCTAssertFalse(r.isOver)
        let ev = r.caught(.gold)
        XCTAssertTrue(ev.contains(.challengeWon)); XCTAssertTrue(r.won)
        XCTAssertEqual(r.summary.stars, 3)
        XCTAssertGreaterThan(r.summary.coins, c.rewardCoins)
    }
    func testChallengeTimeoutLoses() {
        let c = Challenge.all[5]       // catch 30 gold in 45 s
        var r = RunState(mode: .challenge, challenge: c)
        r.tick(46)
        XCTAssertTrue(r.isOver); XCTAssertFalse(r.won)
        XCTAssertEqual(Challenge.all.count, 30)
    }
    func testDiamondGivesGem() {
        var r = RunState(mode: .classic)
        r.caught(.diamond)
        XCTAssertEqual(r.gemsEarned, 1); XCTAssertEqual(r.score, 50)
    }
}

final class SpawnerTests: XCTestCase {
    func testDeterministicAndFair() {
        var a = Spawner(seed: 42, mode: .classic), b = Spawner(seed: 42, mode: .classic)
        var t = 0.0, streak = 0, maxStreak = 0
        var kinds: [ItemKind: Int] = [:]
        while t < 300 {
            let sa = a.next(time: t, livesMissing: true, rushActive: false)
            let sb = b.next(time: t, livesMissing: true, rushActive: false)
            XCTAssertEqual(sa, sb)
            for s in sa {
                kinds[s.kind, default: 0] += 1
                XCTAssertTrue((0.08...0.92).contains(s.x))
                XCTAssertGreaterThan(s.speed, 0)
                if s.kind.isHazard { streak += 1; maxStreak = max(maxStreak, streak) } else { streak = 0 }
            }
            t += a.interval(time: t)
        }
        XCTAssertLessThanOrEqual(maxStreak, 2)
        XCTAssertGreaterThan(kinds[.gold, default: 0], kinds[.fly, default: 0])
        XCTAssertGreaterThan(kinds[.bomb, default: 0], 0)
        XCTAssertGreaterThan(kinds[.rainbow, default: 0], 0)
    }
    func testEarlyGameIsGentle() {
        var s = Spawner(seed: 1, mode: .classic)
        var t = 0.0
        while t < 8 {
            for sp in s.next(time: t, livesMissing: false, rushActive: false) {
                XCTAssertNotEqual(sp.kind, .bomb); XCTAssertNotEqual(sp.kind, .rotten); XCTAssertNotEqual(sp.kind, .heart)
            }
            t += s.interval(time: t)
        }
    }
    func testDifficultyRamps() {
        let a = Difficulty.at(time: 0, mode: .classic), b = Difficulty.at(time: 120, mode: .classic)
        XCTAssertLessThan(b.spawnInterval, a.spawnInterval)
        XCTAssertGreaterThan(b.fallSpeed, a.fallSpeed)
        XCTAssertGreaterThan(Difficulty.at(time: 120, mode: .endless).fallSpeed, b.fallSpeed)
    }
}

final class ProfileTests: XCTestCase {
    func run(_ mode: GameMode = .classic, gold: Int = 20, score: Int = 300, combo: Int = 12, duration: Double = 65) -> RunSummary {
        RunSummary(mode: mode, challengeID: nil, score: score, bestCombo: combo, duration: duration, caught: [.gold: gold, .rainbow: 1],
                   perfects: 3, livesLost: 3, hazardsHit: 1, gems: 1, coins: score / 10, xp: 10 + score / 25, won: false, stars: 0)
    }
    func testRecordRunUpdatesEverything() {
        var p = PlayerProfile()
        let r = p.record(run(gold: 60), today: 9000)
        XCTAssertTrue(r.newBest)
        XCTAssertEqual(p.bestScore(.classic), 300)
        XCTAssertEqual(p.coins, 30 + 100 + 150 + 100)   // run coins + gold50 + survive60 + combo10 rewards
        XCTAssertEqual(Set(r.achievements), ["gold50", "survive60", "combo10"])
        XCTAssertEqual(p.gems, 1)
        XCTAssertEqual(p.stats.games, 1)
        let r2 = p.record(run(score: 100), today: 9000)
        XCTAssertFalse(r2.newBest)
        XCTAssertEqual(r2.achievements, [])
    }
    func testLevelsAndLevelUnlocks() {
        XCTAssertEqual(PlayerProfile.xpFor(level: 2), 100)
        XCTAssertEqual(PlayerProfile.xpFor(level: 3), 250)
        var p = PlayerProfile()
        p.xp = PlayerProfile.xpFor(level: 5) - 1
        XCTAssertEqual(p.level, 4)
        let r = p.record(run(score: 100), today: 1)
        XCTAssertTrue(r.levelUps.contains(5))
        XCTAssertTrue(p.owned.contains("cup.lemon"))
    }
    func testBuyingAndSelecting() {
        var p = PlayerProfile()
        let straw = Catalog.item(.cup, "strawberry")!
        XCTAssertEqual(p.buy(straw), .notEnough)
        p.coins = 600
        XCTAssertEqual(p.buy(straw), .ok); XCTAssertEqual(p.coins, 100)
        XCTAssertEqual(p.buy(straw), .alreadyOwned)
        XCTAssertTrue(p.select(straw)); XCTAssertEqual(p.selectedID(.cup), "strawberry")
        XCTAssertFalse(p.select(Catalog.item(.cup, "galaxy")!))
        XCTAssertEqual(p.buy(Catalog.item(.cup, "galaxy")!), .needsPurchase)
        p.gems = 200
        XCTAssertEqual(p.buy(Catalog.item(.cup, "christmas")!), .ok); XCTAssertEqual(p.gems, 50)
    }
    func testCatalogSizes() {
        XCTAssertGreaterThanOrEqual(Catalog.cups.count, 15)
        XCTAssertEqual(Set(Catalog.cups.map(\.id)).count, Catalog.cups.count)
        for k in CosmeticKind.allCases { XCTAssertEqual(Catalog.items(k).first?.unlock, .free) }
    }
    func testPurchasesAreIdempotent() {
        var p = PlayerProfile()
        p.applyPurchase(ProductID.starter)
        XCTAssertEqual(p.coins, 250); XCTAssertEqual(p.gems, 50); XCTAssertTrue(p.owned.contains("cup.sunflower"))
        p.applyPurchase(ProductID.starter)      // restore
        XCTAssertEqual(p.coins, 250); XCTAssertEqual(p.gems, 50)
        p.applyPurchase(ProductID.gems100); p.applyPurchase(ProductID.gems100)
        XCTAssertEqual(p.gems, 250)
        p.applyPurchase(ProductID.removeAds); XCTAssertTrue(p.removeAds)
        p.applyPurchase(ProductID.premium)
        XCTAssertTrue(p.owned.isSuperset(of: ["cup.cottoncandy", "cup.mintchoco", "cup.peach"]))
        XCTAssertEqual(ProductID.all.count, 11)
    }
    func testPersistenceRoundTripAndOldSaves() throws {
        var p = PlayerProfile()
        p.coins = 77; p.challengeStars[3] = 2; p.daily.nextIndex = 4
        let data = try JSONEncoder().encode(p)
        XCTAssertEqual(try JSONDecoder().decode(PlayerProfile.self, from: data), p)
        let old = #"{"coins": 5, "selected": {"cup": "strawberry"}}"#.data(using: .utf8)!
        let q = try JSONDecoder().decode(PlayerProfile.self, from: old)
        XCTAssertEqual(q.coins, 5); XCTAssertEqual(q.selectedID(.cup), "strawberry"); XCTAssertEqual(q.selectedID(.face), "smile")
        XCTAssertTrue(q.owned.contains("cup.classic"))
    }
}

final class RetentionTests: XCTestCase {
    func testDailyCalendarNoPressure() {
        var d = DailyState()
        XCTAssertEqual(d.claim(today: 100), .coins(100))
        XCTAssertNil(d.claim(today: 100))
        XCTAssertTrue(d.canClaimAdBonus(today: 100))
        // Skipping days never resets the calendar.
        XCTAssertEqual(d.claim(today: 105), .coins(150))
        for day in 106...109 { _ = d.claim(today: day) }
        XCTAssertEqual(d.claim(today: 110), .cosmetic("cup.bubblegum"))
        XCTAssertEqual(d.claim(today: 111), .coins(100))
        for day in 112...116 { _ = d.claim(today: day) }
        XCTAssertEqual(d.claim(today: 117), .gems(50))
    }
    func testMissions() {
        var m = MissionState()
        m.refresh(today: 500)
        XCTAssertEqual(m.daily.count, 3); XCTAssertEqual(m.weeklies.count, 3)
        XCTAssertEqual(Set(m.daily.map(\.kind)).count, 3)
        var again = MissionState(); again.refresh(today: 500)
        XCTAssertEqual(again.daily, m.daily)
        let big = RunSummary(mode: .timeAttack, challengeID: 1, score: 5000, bestCombo: 50, duration: 200, caught: [.gold: 900, .rainbow: 10, .diamond: 10],
                             perfects: 20, livesLost: 0, hazardsHit: 0, gems: 0, coins: 0, xp: 0, won: true, stars: 3)
        let done = m.record(big)
        XCTAssertGreaterThanOrEqual(done.count, 3)
        let gold = m.weeklies[0]
        XCTAssertTrue(m.isComplete(gold))
        XCTAssertEqual(m.claim(gold), .gems(20)); XCTAssertNil(m.claim(gold))
        m.refresh(today: 501)
        XCTAssertNotEqual(m.daily.first?.id, again.daily.first?.id)
        XCTAssertTrue(m.claimed.contains(gold.id))     // same week keeps weekly claims
    }
    func testDayClock() {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "Asia/Riyadh")!
        let a = DayClock.day(Date(timeIntervalSinceReferenceDate: 0), calendar: cal)
        let b = DayClock.day(Date(timeIntervalSinceReferenceDate: 86400), calendar: cal)
        XCTAssertEqual(b - a, 1)
    }
}
