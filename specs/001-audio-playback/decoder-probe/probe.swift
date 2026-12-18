import AVFoundation
import Foundation
class Delegate: NSObject, AVAudioPlayerDelegate {
    var done = false
    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: (any Error)?) {
        print("decode callback at", player.currentTime, error as Any)
        done = true
    }
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        print("completion", flag)
        done = true
    }
}
for path in CommandLine.arguments.dropFirst() {
    let delegate = Delegate()
    do {
        let player = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
        player.delegate = delegate
        let started = player.play()
        print(path, "duration", player.duration, "started", started)
        let end = Date().addingTimeInterval(6)
        while started && !delegate.done && Date() < end {
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        }
        if started && !delegate.done { print("timeout; playhead", player.currentTime) }
        player.stop()
    } catch { print(path, "open failed", error) }
}
