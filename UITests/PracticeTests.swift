import XCTest

final class PracticeTests: XCTestCase {
    @MainActor
    func testOverTheLine() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        func tap(_ id: String) {
            let button = app.buttons[id]
            XCTAssertTrue(button.waitForExistence(timeout: 10), "Missing \(id)")
            if !button.isHittable { app.swipeUp() }
            button.tap()
        }
        func capture(_ name: String) {
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = name
            shot.lifetime = .keepAlways
            add(shot)
        }
        XCTAssertTrue(app.buttons["practice-0"].waitForExistence(timeout: 10))
        tap("practice-0")
        XCTAssertTrue(app.buttons["Fissure"].waitForExistence(timeout: 5))
        capture("DailyDuel-board")
        print("DuelRecordingStart")
        // A cold hosted recorder took 14 seconds to attach on iOS 26.
        sleep(20)
        tap("Fissure")
        tap("Rush Recklessly")
        tap("ally-Vorse Raider")
        tap("ally-Vorse Raider")
        tap("foe-Alexandrite Dragon")
        tap("ally-Luster Dragon")
        tap("direct")
        XCTAssertTrue(app.staticTexts["Victory in one turn!"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["0 LP"].exists)
        capture("DailyDuel-solved")
        sleep(4)
        print("DuelRecordingFinish")
        sleep(1)
    }
}
