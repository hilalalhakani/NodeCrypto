import AVFoundation
import Dependencies
import DependenciesMacros
import Foundation

extension VideoPlayerClient: DependencyKey {
    public static let liveValue: Self = {
        let manager = VideoPlayerManager()
        return Self(
            play: { manager.play()  },
            pause: { manager.pause() },
            seek: { manager.seek(to: $0) },
            load: { manager.load(url: $0) },
            player: { manager.player },
            timeControlStatus: { manager.timeControlStatusStream },
            currentTime: { manager.currentTimeStream },
            duration: { manager.durationStream },
            isPlaying : { manager.isPlaying() },
            destroy: { manager.cleanup() },
            setVolume: { manager.setVolume(volume: $0) }
        )
    }()
}

private final class VideoPlayerManager: Sendable {
    let player = AVPlayer()

    // AVFoundation returns an opaque token. Its only operation is removing the observer.
    private final class TimeObserverToken: @unchecked Sendable {
        let token: Any
        init(token: Any) { self.token = token }
    }

    var timeControlStatusStream: AsyncStream<AVPlayer.TimeControlStatus> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let observation = player.observe(\.timeControlStatus, options: [.initial, .new]) { player, _ in
                continuation.yield(player.timeControlStatus)
            }
            continuation.onTermination = { _ in observation.invalidate() }
        }
    }

    var currentTimeStream: AsyncStream<CMTime> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let interval = CMTime(seconds: 0.2, preferredTimescale: 600)
            let token = TimeObserverToken(token: player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { time in
                continuation.yield(time)
            })
            continuation.onTermination = { [player] _ in player.removeTimeObserver(token.token) }
        }
    }

    var durationStream: AsyncStream<CMTime> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let observation = player.observe(\.currentItem?.duration, options: [.initial, .new]) { player, _ in
                if let duration = player.currentItem?.duration {
                    continuation.yield(duration)
                }
            }
            continuation.onTermination = { _ in observation.invalidate() }
        }
    }

    func isPlaying() -> Bool { player.timeControlStatus != .paused }

    func cleanup() {
        player.pause()
        player.replaceCurrentItem(with: nil)
    }

    func play() {
        if let duration = player.currentItem?.duration.seconds, duration.isFinite,
           duration > 0, player.currentTime().seconds >= duration {
            player.seek(to: .zero)
        }
        player.play()
    }

    func pause() { player.pause() }

    func seek(to time: CMTime) {
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
    }

    func setVolume(volume: Float) { player.volume = volume }

    func load(url: String) {
        guard let url = URL(string: url), url.scheme != nil else {
            cleanup()
            return
        }
        player.replaceCurrentItem(with: AVPlayerItem(url: url))
        player.play()
    }
}
