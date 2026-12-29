import XCTest

/// Visual QA gate: every key screen in demo mode, plus a smoke test that taps every home button.
@MainActor
final class ScreenshotTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    private func shot(_ name: String, _ args: [String], wait: UInt32 = 3, then: ((XCUIApplication) -> Void)? = nil) {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"] + args
        app.launch()
        sleep(wait)
        then?(app)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
        app.terminate()
    }

    func test01Home() { shot("01-home", ["-demo"]) }
    func test02Classic() { shot("02-classic", ["-demo", "-screen", "play"], wait: 6) }
    func test03Combo() { shot("03-combo", ["-demo", "-screen", "combo"], wait: 6) }
    func test04Rush() { shot("04-rush", ["-demo", "-screen", "rush"], wait: 6) }
    func test05GameOver() { shot("05-gameover", ["-demo", "-screen", "gameover"], wait: 5) }
    func test06Collection() { shot("06-collection", ["-demo", "-screen", "collection"]) }
    func test07Shop() { shot("07-shop", ["-demo", "-screen", "shop"]) }
    func test08Daily() { shot("08-daily", ["-demo", "-screen", "daily"]) }
    func test09Settings() { shot("09-settings", ["-demo", "-screen", "settings"]) }
    func test10ArabicHome() { shot("10-arabic-home", ["-demo", "-lang", "ar"]) }
    func test11ArabicGame() { shot("11-arabic-gameover", ["-demo", "-lang", "ar", "-screen", "gameover"], wait: 5) }
    func test12Missions() { shot("12-missions", ["-demo", "-screen", "missions"]) }
    func test13Modes() { shot("13-modes", ["-demo", "-screen", "modes"]) }
    func test14Challenges() { shot("14-challenges", ["-demo", "-screen", "challenges"]) }
    func test15Challenge() { shot("15-challenge-play", ["-demo", "-screen", "challenge"], wait: 6) }
    func test16TimeAttack() { shot("16-timeattack", ["-demo", "-screen", "timeattack"], wait: 6) }
    func test17ArabicSettings() { shot("17-arabic-settings", ["-demo", "-lang", "ar", "-screen", "settings"]) }

    /// Taps every home button, checks a screen opens, and goes back.
    func test18ButtonSmoke() {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-demo"]
        app.launch()
        sleep(2)
        for id in ["cups", "shop", "daily", "missions", "settings", "modes"] {
            let b = app.buttons[id]
            XCTAssertTrue(b.waitForExistence(timeout: 5), "missing \(id)")
            b.tap()
            sleep(1)
            let back = app.buttons["back"]
            XCTAssertTrue(back.waitForExistence(timeout: 5), "no back after \(id)")
            back.tap()
            sleep(1)
        }
        let play = app.buttons["play"]
        XCTAssertTrue(play.waitForExistence(timeout: 5))
        play.tap()
        sleep(4)
        let pause = app.buttons["pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 6), "no pause button in game")
        pause.tap()
        sleep(1)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "19-pause"
        a.lifetime = .keepAlways
        add(a)
        let home = app.buttons["pauseHome"]
        XCTAssertTrue(home.waitForExistence(timeout: 4), "no home in pause")
        home.tap()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 5))
    }
}
