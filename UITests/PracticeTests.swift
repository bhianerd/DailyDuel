import XCTest
import Darwin

final class PracticeTests: XCTestCase {
    // The simulator shares loopback with the hosted Mac. Bind an ephemeral port
    // so the recorder can signal readiness without a timer or polling.
    private func awaitRecording() throws {
        let fd = socket(AF_INET, SOCK_DGRAM, 0)
        guard fd >= 0 else { throw POSIXError(.EIO) }
        defer { close(fd) }
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        var size = socklen_t(MemoryLayout<sockaddr_in>.size)
        try withUnsafeMutablePointer(to: &address) { pointer in
            try pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { addr in
                guard Darwin.bind(fd, addr, size) == 0, getsockname(fd, addr, &size) == 0 else {
                    throw POSIXError(.EADDRNOTAVAIL)
                }
            }
        }
        var timeout = timeval(tv_sec: 70, tv_usec: 0)
        guard setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size)) == 0 else {
            throw POSIXError(.EINVAL)
        }
        print("DuelRecordingStart \(UInt16(bigEndian: address.sin_port))")
        var byte: UInt8 = 0
        guard recv(fd, &byte, 1, 0) == 1, byte == 1 else { throw POSIXError(.ETIMEDOUT) }
    }

    @MainActor
    func testTournamentWebDuel() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let play = app.buttons["last-draw"]
        XCTAssertTrue(play.waitForExistence(timeout: 10))
        play.tap()
        let web = app.webViews.firstMatch
        XCTAssertTrue(web.waitForExistence(timeout: 10))
        func tapCard(_ name: String) {
            let match = NSPredicate(format: "label BEGINSWITH %@", name)
            let button = web.buttons.matching(match).firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 22), "Missing \(name)")
            button.tap()
        }
        tapCard("Effect Veiler")
        tapCard("Creature Swap")
        tapCard("T.G. Rush Rhino")
        tapCard("Effect Veiler")
        let victory = web.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Victory in one turn")).firstMatch
        XCTAssertTrue(victory.waitForExistence(timeout: 8))
        XCTAssertFalse(web.buttons["Share result"].exists)
        app.buttons["leave-tournament"].tap()
        XCTAssertTrue(play.waitForExistence(timeout: 5))
    }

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
        let host = ProcessInfo.processInfo.environment["SIMULATOR_HOST_HOME"] ?? NSHomeDirectory()
        if URL(fileURLWithPath: host).pathComponents.contains("runner") {
            try awaitRecording()
        } else {
            print("DuelRecordingStart 0")
        }
        sleep(2)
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
