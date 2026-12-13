//
//  VideoPlayer.swift
//  Main
//
//  Created by Hilal Hakkani on 04/12/2024.
//

import AVFoundation
import Dependencies
import DependenciesMacros

@DependencyClient
public struct VideoPlayerClient: Sendable {
    public var currentTime: @MainActor @Sendable () -> AsyncStream<CMTime> = { AsyncStream { $0.finish() } }
    public var duration: @MainActor @Sendable () -> AsyncStream<CMTime> = { AsyncStream { $0.finish() } }
    public var pause: @MainActor @Sendable () -> Void
    public var play: @MainActor @Sendable () -> Void
    public var player: @MainActor @Sendable () -> AVPlayer = { AVPlayer() }
    public var seek: @MainActor @Sendable (_ time: CMTime) -> Void
    public var setVolume: @MainActor @Sendable (_ volume: Float) -> Void
    public var start: @MainActor @Sendable (_ url: String, _ volume: Float) -> Playback = { _, _ in .idle }

    public struct Playback: Sendable {
        public let statuses: AsyncStream<AVPlayer.TimeControlStatus>
        public let stop: @MainActor @Sendable () -> Void

        public init(
            statuses: AsyncStream<AVPlayer.TimeControlStatus>,
            stop: @escaping @MainActor @Sendable () -> Void
        ) {
            self.statuses = statuses
            self.stop = stop
        }

        static let idle = Self(statuses: AsyncStream { $0.finish() }, stop: {})
    }
}

extension VideoPlayerClient {
    static let updateInterval: TimeInterval = 0.2

    public static var testValue: Self { Self() }

    public static var previewValue: Self {
        let player = AVPlayer()
        return Self(
            currentTime: { AsyncStream { $0.finish() } },
            duration: { AsyncStream { $0.finish() } },
            pause: {},
            play: {},
            player: { player },
            seek: { _ in },
            setVolume: { _ in },
            start: { _, _ in .idle }
        )
    }
}

extension DependencyValues {
    public var videoPlayer: VideoPlayerClient {
        get { self[VideoPlayerClient.self] }
        set { self[VideoPlayerClient.self] = newValue }
    }
}
