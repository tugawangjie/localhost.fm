import XCTest

final class PlaybackUITests: XCTestCase {
    @MainActor
    func testOneControlReflectsPlayPauseAndCompletion() {
        let app = XCUIApplication()
        app.launch()
        let control = app.buttons["playback-control"]
        XCTAssertTrue(control.waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.count, 1)
        XCTAssertEqual(control.label, "Play")

        control.tap()
        XCTAssertTrue(control.wait(for: \.label, toEqual: "Pause", timeout: 3))
        control.tap()
        XCTAssertTrue(control.wait(for: \.label, toEqual: "Play", timeout: 3))
        control.tap()
        XCTAssertTrue(control.wait(for: \.label, toEqual: "Pause", timeout: 3))
        XCTAssertTrue(control.wait(for: \.label, toEqual: "Play", timeout: 30))
        XCTAssertTrue(control.isEnabled)
    }

    @MainActor
    func testMissingAudioLeavesPlayEnabledForAnotherTap() {
        let app = XCUIApplication()
        app.launchArguments = ["-missing-audio"]
        app.launch()
        let control = app.buttons["playback-control"]
        XCTAssertTrue(control.waitForExistence(timeout: 5))
        for _ in 0..<2 {
            XCTAssertTrue(control.isEnabled)
            XCTAssertEqual(control.label, "Play")
            control.tap()
        }
        XCTAssertTrue(control.isEnabled)
        XCTAssertEqual(control.label, "Play")
        XCTAssertEqual(app.buttons.count, 1)
    }
}
