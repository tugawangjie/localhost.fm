import AVFoundation
import ObjectiveC
import XCTest
@testable import LocalhostFM

final class PlaybackStartRejectionTests: XCTestCase {
    @MainActor
    func testRejectedStartDiscardsPlayerAndWaitsForManualRetry() async throws {
        let url = try XCTUnwrap(Bundle.main.urls(forResourcesWithExtension: "mp3", subdirectory: nil)?.first)
        let controller = PlaybackController(audioURL: url)
        let rejectedPlayer = try XCTUnwrap(controller.player)
        rejectedPlayer.currentTime = 1

        let play = try XCTUnwrap(class_getInstanceMethod(AVAudioPlayer.self, NSSelectorFromString("play")))
        let original = method_getImplementation(play)
        var attempts = 0
        let reject: @convention(block) (AVAudioPlayer) -> Bool = { _ in
            attempts += 1
            return false
        }
        let rejection = imp_implementationWithBlock(reject)
        do {
            method_setImplementation(play, rejection)
            defer {
                method_setImplementation(play, original)
                imp_removeBlock(rejection)
            }
            controller.togglePlayback()
        }

        XCTAssertEqual(attempts, 1)
        XCTAssertEqual(controller.state, .paused)
        XCTAssertNil(controller.player)
        XCTAssertNil(rejectedPlayer.delegate)
        XCTAssertFalse(rejectedPlayer.isPlaying)

        try await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(controller.state, .paused)
        XCTAssertNil(controller.player)

        controller.togglePlayback()
        let replacement = try XCTUnwrap(controller.player)
        defer {
            if replacement.isPlaying {
                controller.togglePlayback()
            }
        }
        XCTAssertFalse(replacement === rejectedPlayer)
        XCTAssertEqual(controller.state, .playing)
        XCTAssertTrue(replacement.isPlaying)
        XCTAssertLessThan(replacement.currentTime, 0.25)
    }
}
