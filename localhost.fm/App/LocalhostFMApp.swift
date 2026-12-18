import SwiftUI

@main
struct LocalhostFMApp: App {
    @State private var controller: PlaybackController

    init() {
        var audioURL = Bundle.main.url(forResource: "sample", withExtension: "mp3")
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-missing-audio") {
            audioURL = nil
        }
        #endif
        _controller = State(initialValue: PlaybackController(audioURL: audioURL))
    }

    var body: some Scene {
        WindowGroup {
            PlaybackView(controller: controller)
        }
    }
}
