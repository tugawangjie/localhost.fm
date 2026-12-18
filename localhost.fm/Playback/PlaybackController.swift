import AVFoundation
import Observation
import OSLog

enum PlaybackState {
    case ready
    case playing
    case paused
}

@MainActor
@Observable
final class PlaybackController: NSObject, AVAudioPlayerDelegate {
    private(set) var state: PlaybackState = .ready
    @ObservationIgnored private(set) var player: AVAudioPlayer?

    private let audioURL: URL?
    private let session = AVAudioSession.sharedInstance()
    private let logger = Logger(subsystem: "fm.localhost", category: "Playback")

    init(audioURL: URL?) {
        self.audioURL = audioURL
        super.init()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleInterruption(_:)),
            name: AVAudioSession.interruptionNotification,
            object: session
        )

        do {
            player = try openPlayer()
        } catch {
            failPlayback(error.localizedDescription)
        }
    }

    func togglePlayback() {
        if state == .playing {
            pausePlayback()
            return
        }

        do {
            let player = try player ?? openPlayer()
            self.player = player
            try session.setCategory(.playback)
            try session.setActive(true)
            guard player.play() else {
                failPlayback("The audio player could not start playback.")
                return
            }
            state = .playing
        } catch {
            failPlayback(error.localizedDescription)
        }
    }

    private func openPlayer() throws -> AVAudioPlayer {
        guard let audioURL else {
            throw CocoaError(.fileNoSuchFile)
        }
        let player = try AVAudioPlayer(contentsOf: audioURL)
        player.delegate = self
        return player
    }

    private func pausePlayback() {
        player?.pause()
        state = .paused
    }

    @objc private func handleInterruption(_ notification: Notification) {
        guard let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              rawType == AVAudioSession.InterruptionType.began.rawValue,
              state == .playing else { return }
        pausePlayback()
    }

    private func failPlayback(_ message: String) {
        player?.delegate = nil
        player?.stop()
        player = nil
        state = .paused
        logger.error("Playback failed: \(message, privacy: .private)")
    }

    nonisolated func audioPlayerDidFinishPlaying(
        _ player: AVAudioPlayer,
        successfully flag: Bool
    ) {
        let identity = ObjectIdentifier(player)
        Task { @MainActor [weak self] in
            guard let self, let player = self.player, ObjectIdentifier(player) == identity else { return }
            if flag {
                // Ignore a delayed completion if the user has already restarted this player.
                guard !player.isPlaying else { return }
                player.currentTime = 0
                self.state = .ready
            } else {
                self.failPlayback("The audio player reported unsuccessful completion.")
            }
        }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        let identity = ObjectIdentifier(player)
        let message = error?.localizedDescription ?? "The audio player reported a decoding error."
        Task { @MainActor [weak self] in
            guard let self, let player = self.player, ObjectIdentifier(player) == identity else { return }
            self.failPlayback(message)
        }
    }
}
