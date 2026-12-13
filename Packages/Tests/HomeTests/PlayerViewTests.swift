import ComposableArchitecture
import Testing
@testable import HomeFeature
import AVFoundation
import SharedModels

@MainActor
struct PlayerViewTests {
    let nft = NFTItem(
        image: "Dummy",
        name: "Test Name",
        creator: "Test Creator",
        creatorImage: "Dummy HUD",
        price: "$10.0",
        cryptoPrice: "1 ETH",
        videoURL: "Dummy"
    )

    @Test func startingPlaybackUsesTheVideoURLAndVolume() async {
        let started = LockIsolated<(String, Float)?>(nil)
        let store = TestStore(initialState: PlayerFeature.State(nft: nft)) {
            PlayerFeature()
        } withDependencies: {
            $0.videoPlayer.start = { url, volume in
                started.setValue((url, volume))
                return .idle
            }
        }

        await store.send(\.view.task)
        await store.finish()
        expectNoDifference(started.value?.0, nft.videoURL)
        expectNoDifference(started.value?.1, 0.4)
    }

    @Test func testPlayPause() async {
        let playbackCommands = LockIsolated<[Bool]>([])
        let store = TestStore(initialState: PlayerFeature.State(isPlaying: true, nft: nft)) {
            PlayerFeature()
        } withDependencies: {
            $0.videoPlayer.pause = { playbackCommands.withValue { $0.append(false) } }
            $0.videoPlayer.play = { playbackCommands.withValue { $0.append(true) } }
        }

        await store.send(\.view.playPauseButtonTapped) {
            $0.isPlaying = false
        }
        
        await store.finish()

        await store.send(\.view.playPauseButtonTapped) {
            $0.isPlaying = true
        }
        await store.finish()
        expectNoDifference(playbackCommands.value, [false, true])
    }

    @Test func testShowHideControls() async {
        let store = TestStore(initialState: PlayerFeature.State(areControlsHidden: false, nft: nft)) {
            PlayerFeature()
        }

        await store.send(\.view.hideControlsButtonTapped) {
            $0.areControlsHidden = true
        }

        await store.send(\.view.showControlsTapped) {
            $0.areControlsHidden = false
        }
    }

    @Test func testVolume() async {
        let setVolume = LockIsolated<Float?>(nil)
        let store = TestStore(initialState: PlayerFeature.State(nft: nft)) {
            PlayerFeature()
        } withDependencies: {
            $0.videoPlayer.setVolume = { volume in setVolume.withValue { $0 = volume } }
        }

        await store.send(\.view.binding.volume, 0.8) {
            $0.volume = 0.8
        }
        await store.finish()
        expectNoDifference(setVolume.value, 0.8)
        await store.send(\.view.binding.volume, 2) { $0.volume = 1 }
        await store.finish()
        expectNoDifference(setVolume.value, 1)
        await store.send(\.view.binding.volume, .nan) { $0.volume = 0 }
        await store.finish()
        expectNoDifference(setVolume.value, 0)
    }

    @Test func closingStopsPlaybackExactlyOnceAndDismisses() async {
        let stopCount = LockIsolated(0)
        let (statuses, continuation) = AsyncStream<AVPlayer.TimeControlStatus>.makeStream()
        let store = TestStore(initialState: HomeFeature.State(isLoading: false, nfts: [.mock2])) {
            HomeFeature()
        } withDependencies: {
            $0.videoPlayer.start = { _, _ in
                .init(statuses: statuses) { stopCount.withValue { $0 += 1 } }
            }
        }

        await store.send(\.view.nftTapped, NFTItem.mock2.id) {
            $0.destination = .player(.init(nft: .mock2))
        }
        await store.send(\.destination.player.view.task)
        continuation.yield(.playing)
        await store.receive(\.destination.player.playbackStatusChanged)
        await store.send(\.destination.player.view.stopPlayerButtonTapped)
        await store.receive(\.destination.dismiss) { $0.destination = nil }
        await store.finish()
        expectNoDifference(stopCount.value, 1)
    }

    @Test func playbackStatusReflectsExternalPauses() async {
        let store = TestStore(initialState: PlayerFeature.State(nft: nft)) { PlayerFeature() }
        await store.send(.playbackStatusChanged(.paused)) { $0.isPlaying = false }
        await store.send(.playbackStatusChanged(.waitingToPlayAtSpecifiedRate)) { $0.isPlaying = true }
    }

    @Test func closingTheViewCancelsObservationAndStopsPlayback() async {
        let destroyed = LockIsolated(false)
        let (statuses, continuation) = AsyncStream<AVPlayer.TimeControlStatus>.makeStream()
        let store = TestStore(initialState: PlayerFeature.State(nft: nft)) { PlayerFeature() } withDependencies: {
            $0.videoPlayer.start = { _, _ in
                .init(statuses: statuses) { destroyed.setValue(true) }
            }
        }
        let task = await store.send(\.view.task)
        continuation.yield(.paused)
        await store.receive(\.playbackStatusChanged) { $0.isPlaying = false }
        await task.cancel()
        #expect(destroyed.value)
    }

    @Test func stoppingPreviousPlaybackKeepsTheNewItem() throws {
        let client = VideoPlayerClient.liveValue
        let previous = client.start(URL.temporaryDirectory.appending(path: "first-preview.mp4").absoluteString, 0.4)
        let current = client.start(URL.temporaryDirectory.appending(path: "second-preview.mp4").absoluteString, 0.4)
        defer { current.stop() }
        let player = client.player()
        let currentItem = try #require(player.currentItem)

        previous.stop()

        #expect(player.currentItem === currentItem)
    }

    @Test func sliderRejectsInvalidMediaAndGeometryAndClampsASeek() async {
        let feedback = LockIsolated<[HapticFeedbackStyle]>([])
        let seekTime = LockIsolated<Double?>(nil)
        let store = TestStore(initialState: PlaybackSlider.State()) { PlaybackSlider() } withDependencies: {
            $0.haptics.impactOccurred = { style in feedback.withValue { $0.append(style) } }
            $0.videoPlayer.seek = { time in seekTime.withValue { $0 = time.seconds } }
        }
        await store.send(.videoAssetLoaded(duration: .infinity))
        await store.send(.videoAssetLoaded(duration: -1))
        await store.send(.videoAssetLoaded(duration: 10)) { $0.duration = 10 }
        await store.send(.gestureChanged(.zero, size: .zero))
        await store.finish()
        expectNoDifference(seekTime.value, nil)
        expectNoDifference(feedback.value, [])
        await store.send(.gestureChanged(.init(x: 50, y: 0), size: .init(width: 100, height: 8))) {
            $0.currentTime = 5
            $0.isDragging = true
        }
        await store.send(.playbackTimeUpdated(.init(seconds: 2, preferredTimescale: 600)))
        await store.send(.gestureChanged(.init(x: 120, y: 0), size: .init(width: 100, height: 8))) {
            $0.currentTime = 10
        }
        await store.finish()
        expectNoDifference(feedback.value, [.light])
        expectNoDifference(seekTime.value, 10)
        await store.send(.gestureEnded) { $0.isDragging = false }
        await store.send(.accessibilityProgressAdjusted(-0.05)) { $0.currentTime = 9.5 }
        await store.finish()
        expectNoDifference(seekTime.value, 9.5)
        await store.send(.playbackTimeUpdated(.indefinite))
        await store.send(.playbackTimeUpdated(.init(seconds: -2, preferredTimescale: 600))) { $0.currentTime = 0 }
    }
}
