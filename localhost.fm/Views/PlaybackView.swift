import SwiftUI

struct PlaybackView: View {
    let controller: PlaybackController

    var body: some View {
        Button {
            controller.togglePlayback()
        } label: {
            Label(isPlaying ? "Pause" : "Play", systemImage: isPlaying ? "pause.fill" : "play.fill")
                .frame(minWidth: 96, minHeight: 44)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityIdentifier("playback-control")
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var isPlaying: Bool {
        controller.state == .playing
    }
}
