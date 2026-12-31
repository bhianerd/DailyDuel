import XCTest

final class PracticeTests: XCTestCase {
    @MainActor
    func testBreakTheTide() throws {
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
        tap("play")
        XCTAssertTrue(app.buttons["spell"].waitForExistence(timeout: 5))
        capture("DailyDuel-board")
        tap("spell")
        tap("Tide Guard")
        tap("Ember Fox")
        tap("attack")
        tap("Sun Kite")
        tap("attack")
        XCTAssertTrue(app.staticTexts["Victory in one turn!"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["0 LP"].exists)
        capture("DailyDuel-solved")
    }
}
