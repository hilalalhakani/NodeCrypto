import AVFoundation
import Dependencies
import Foundation

extension VideoPlayerClient: DependencyKey {
    public static var liveValue: Self {
        let manager = VideoPlayerManager()
        return Self(
            currentTime: { manager.currentTimeStream },
            duration: { manager.durationStream },
            pause: { manager.pause() },
            play: { manager.play() },
            player: { manager.player },
            seek: { manager.seek(to: $0) },
            setVolume: { manager.player.volume = $0 },
            start: { manager.start(url: $0, volume: $1) }
        )
    }
}

private final class VideoPlayerManager: Sendable {
    let player = AVPlayer()

    // AVFoundation returns an opaque token. Its only operation is removing the observer.
    private final class TimeObserverToken: @unchecked Sendable {
        let token: Any
        init(token: Any) { self.token = token }
    }

    @MainActor
    func start(url: String, volume: Float) -> VideoPlayerClient.Playback {
        guard let url = URL(string: url), url.scheme != nil else {
            player.pause()
            player.replaceCurrentItem(with: nil)
            return .init(statuses: AsyncStream {
                $0.yield(.paused)
                $0.finish()
            }, stop: {})
        }

        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)
        player.volume = volume
        player.play()

        let statuses = AsyncStream<AVPlayer.TimeControlStatus>(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let observation = player.observe(\.timeControlStatus, options: [.initial, .new]) { player, _ in
                guard player.currentItem === item else { return }
                continuation.yield(player.timeControlStatus)
            }
            continuation.onTermination = { _ in observation.invalidate() }
        }
        return .init(statuses: statuses) { [player] in
            guard player.currentItem === item else { return }
            player.pause()
            player.replaceCurrentItem(with: nil)
        }
    }

    @MainActor
    var currentTimeStream: AsyncStream<CMTime> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let interval = CMTime(seconds: VideoPlayerClient.updateInterval, preferredTimescale: 600)
            let token = TimeObserverToken(token: player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { time in
                continuation.yield(time)
            })
            continuation.onTermination = { [player] _ in
                Task { @MainActor in player.removeTimeObserver(token.token) }
            }
        }
    }

    @MainActor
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

    @MainActor
    func play() {
        if let duration = player.currentItem?.duration.seconds, duration.isFinite,
           duration > 0, player.currentTime().seconds >= duration {
            player.seek(to: .zero)
        }
        player.play()
    }

    @MainActor
    func pause() { player.pause() }

    @MainActor
    func seek(to time: CMTime) {
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
    }

}
