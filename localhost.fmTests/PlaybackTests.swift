import AVFoundation
import XCTest
@testable import LocalhostFM

final class PlaybackTests: XCTestCase {
    @MainActor
    func testStartsSilentlyAndPausesAndResumesSamePlayer() async throws {
        let controller = try makeController()
        XCTAssertEqual(controller.state, .ready)
        XCTAssertFalse(controller.player?.isPlaying ?? false)

        controller.togglePlayback()
        let player = try XCTUnwrap(controller.player)
        defer { pauseIfPlaying(controller) }
        XCTAssertEqual(controller.state, .playing)
        XCTAssertTrue(player.isPlaying)
        XCTAssertLessThan(player.currentTime, 0.25)
        try await waitUntil { player.currentTime >= 0.25 }

        controller.togglePlayback()
        let pausedPosition = player.currentTime
        XCTAssertEqual(controller.state, .paused)
        XCTAssertFalse(player.isPlaying)
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(player.currentTime, pausedPosition, accuracy: 0.02)

        controller.togglePlayback()
        XCTAssertEqual(controller.state, .playing)
        XCTAssertTrue(controller.player === player)
        XCTAssertGreaterThanOrEqual(player.currentTime, pausedPosition - 0.02)
        try await waitUntil { player.currentTime > pausedPosition + 0.05 }
    }

    @MainActor
    func testNaturalCompletionResetsAndWaitsForPlay() async throws {
        let controller = try makeController()
        controller.togglePlayback()
        let player = try XCTUnwrap(controller.player)
        defer { pauseIfPlaying(controller) }
        player.currentTime = max(0, player.duration - 0.25)
        try await waitUntil { controller.state == .ready }
        XCTAssertFalse(player.isPlaying)
        XCTAssertEqual(player.currentTime, 0, accuracy: 0.02)
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(controller.state, .ready)
        controller.togglePlayback()
        XCTAssertEqual(controller.state, .playing)
        XCTAssertLessThan(try XCTUnwrap(controller.player).currentTime, 0.25)
    }

    @MainActor
    func testRapidTogglesMatchActualPlaybackAndKeepOnePlayer() throws {
        let controller = try makeController()
        controller.togglePlayback()
        let player = try XCTUnwrap(controller.player)
        defer { pauseIfPlaying(controller) }
        for index in 0..<32 {
            controller.togglePlayback()
            XCTAssertTrue(controller.player === player)
            XCTAssertEqual(player.isPlaying, index.isMultiple(of: 2) == false)
            XCTAssertEqual(controller.state, player.isPlaying ? .playing : .paused)
        }
    }

    @MainActor
    func testMissingEmptyUnsupportedAndDamagedInputsCanBeRetried() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let empty = folder.appendingPathComponent("empty.mp3")
        try Data().write(to: empty)
        let unsupported = folder.appendingPathComponent("unsupported.txt")
        try Data("This is text.".utf8).write(to: unsupported)
        let damaged = folder.appendingPathComponent("damaged.mp3")
        try Data(try sampleData().prefix(8)).write(to: damaged)

        for url in [nil, folder.appendingPathComponent("missing.mp3"), empty, unsupported, damaged] {
            let controller = PlaybackController(audioURL: url)
            for _ in 0..<2 {
                controller.togglePlayback()
                XCTAssertEqual(controller.state, .paused, "Fixture: \(String(describing: url))")
                XCTAssertNil(controller.player)
            }
        }

        let retryURL = folder.appendingPathComponent("retry.mp3")
        let controller = PlaybackController(audioURL: retryURL)
        controller.togglePlayback()
        XCTAssertEqual(controller.state, .paused)
        try sampleData().write(to: retryURL)
        controller.togglePlayback()
        defer { pauseIfPlaying(controller) }
        XCTAssertEqual(controller.state, .playing)
        XCTAssertLessThan(try XCTUnwrap(controller.player).currentTime, 0.25)
    }

    @MainActor
    func testReportedFailuresDiscardThePlayerAndRetryFromZero() async throws {
        for decodeError in [true, false] {
            let controller = try makeController()
            controller.togglePlayback()
            let failedPlayer = try XCTUnwrap(controller.player)
            failedPlayer.currentTime = failedPlayer.duration / 2
            if decodeError {
                controller.audioPlayerDecodeErrorDidOccur(
                    failedPlayer,
                    error: NSError(domain: "PlaybackTests", code: 1)
                )
            } else {
                controller.audioPlayerDidFinishPlaying(failedPlayer, successfully: false)
            }

            try await waitUntil { controller.state == .paused }
            XCTAssertFalse(failedPlayer.isPlaying)
            XCTAssertNil(controller.player)
            try await Task.sleep(for: .milliseconds(100))
            XCTAssertEqual(controller.state, .paused)

            controller.togglePlayback()
            let replacement = try XCTUnwrap(controller.player)
            defer { pauseIfPlaying(controller) }
            XCTAssertFalse(replacement === failedPlayer)
            XCTAssertLessThan(replacement.currentTime, 0.25)
            controller.audioPlayerDidFinishPlaying(failedPlayer, successfully: true)
            try await Task.sleep(for: .milliseconds(100))
            XCTAssertEqual(controller.state, .playing)
            XCTAssertTrue(replacement.isPlaying)
        }
    }

    @MainActor
    func testAudioInterruptionRetainsPositionAndWaitsForPlay() async throws {
        let controller = try makeController()
        controller.togglePlayback()
        let player = try XCTUnwrap(controller.player)
        defer { pauseIfPlaying(controller) }
        try await waitUntil { player.currentTime > 0.25 }

        postInterruption(.began)
        try await waitUntil { controller.state == .paused }
        let interruptedPosition = player.currentTime
        XCTAssertGreaterThan(interruptedPosition, 0)
        XCTAssertFalse(player.isPlaying)
        postInterruption(.ended)
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(controller.state, .paused)
        XCTAssertEqual(player.currentTime, interruptedPosition, accuracy: 0.02)

        controller.togglePlayback()
        XCTAssertTrue(controller.player === player)
        XCTAssertEqual(controller.state, .playing)
        XCTAssertGreaterThanOrEqual(player.currentTime, interruptedPosition - 0.02)
    }

    @MainActor
    private func pauseIfPlaying(_ controller: PlaybackController) {
        if controller.state == .playing {
            controller.togglePlayback()
        }
    }

    @MainActor
    private func makeController() throws -> PlaybackController {
        try PlaybackController(audioURL: sampleURL())
    }

    private func sampleURL() throws -> URL {
        try XCTUnwrap(Bundle.main.url(forResource: "sample", withExtension: "mp3"))
    }

    private func sampleData() throws -> Data {
        try Data(contentsOf: sampleURL())
    }

    private func postInterruption(_ type: AVAudioSession.InterruptionType) {
        NotificationCenter.default.post(
            name: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            userInfo: [
                AVAudioSessionInterruptionTypeKey: type.rawValue,
                AVAudioSessionInterruptionOptionKey: AVAudioSession.InterruptionOptions.shouldResume.rawValue
            ]
        )
    }

    @MainActor
    private func waitUntil(
        _ condition: () -> Bool,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async throws {
        let deadline = ContinuousClock.now + .seconds(4)
        while !condition() && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertTrue(condition(), "Playback condition timed out", file: file, line: line)
    }
}
