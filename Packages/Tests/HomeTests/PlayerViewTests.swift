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

    @Test func testOnAppear() async {
        let loadedURL = LockIsolated<String?>(nil)
        let store = TestStore(initialState: PlayerViewReducer.State(nft: nft)) {
            PlayerViewReducer()
        } withDependencies: {
            $0.videoPlayer.load = { url in loadedURL.withValue { $0 = url } }
            $0.videoPlayer.setVolume = { _ in }
            $0.videoPlayer.timeControlStatus = { AsyncStream { $0.finish() } }
        }

        await store.send(\.onAppear)
        #expect(loadedURL.value == "Dummy")
    }

    @Test func testPlayPause() async {
        let store = TestStore(initialState: PlayerViewReducer.State(isPlaying: true, nft: nft)) {
            PlayerViewReducer()
        } withDependencies: {
            $0.videoPlayer.isPlaying = { true }
            $0.videoPlayer.pause = { }
            $0.videoPlayer.play = { }
        }

        await store.send(\.playPauseButtonTapped) {
            $0.isPlaying = false
        }
        
        store.dependencies.videoPlayer.isPlaying = { false }

        await store.send(\.playPauseButtonTapped) {
            $0.isPlaying = true
        }
    }

    @Test func testShowHideControls() async {
        let store = TestStore(initialState: PlayerViewReducer.State(areControlsHidden: false, nft: nft)) {
            PlayerViewReducer()
        }

        await store.send(\.hideControlsButtonTapped) {
            $0.areControlsHidden = true
        }

        await store.send(\.showControlsTapped) {
            $0.areControlsHidden = false
        }
    }

    @Test func testVolume() async {
        let setVolume = LockIsolated<Float?>(nil)
        let store = TestStore(initialState: PlayerViewReducer.State(nft: nft)) {
            PlayerViewReducer()
        } withDependencies: {
            $0.videoPlayer.setVolume = { volume in setVolume.withValue { $0 = volume } }
        }

        await store.send(.binding(.set(\.volume, 0.8))) {
            $0.volume = 0.8
        }
        #expect(setVolume.value == 0.8)
    }

    @Test func testStopPlayer() async {
        let destroyed = LockIsolated(false)
        let store = TestStore(initialState: PlayerViewReducer.State(nft: nft)) {
            PlayerViewReducer()
        } withDependencies: {
            $0.videoPlayer.destroy = { destroyed.withValue { $0 = true } }
        }

        await store.send(\.stopPlayerButtonTapped)
        await store.receive(\.delegate.playerClosed)
        #expect(destroyed.value)
    }

    @Test func playbackStatusReflectsExternalPauses() async {
        let store = TestStore(initialState: PlayerViewReducer.State(nft: nft)) { PlayerViewReducer() }
        await store.send(.playbackStatusChanged(.paused)) { $0.isPlaying = false }
        await store.send(.playbackStatusChanged(.waitingToPlayAtSpecifiedRate)) { $0.isPlaying = true }
    }

    @Test func closingTheViewCancelsObservationAndStopsPlayback() async {
        let destroyed = LockIsolated(false)
        let (statuses, continuation) = AsyncStream<AVPlayer.TimeControlStatus>.makeStream()
        let store = TestStore(initialState: PlayerViewReducer.State(nft: nft)) { PlayerViewReducer() } withDependencies: {
            $0.videoPlayer.load = { _ in }
            $0.videoPlayer.setVolume = { _ in }
            $0.videoPlayer.timeControlStatus = { statuses }
            $0.videoPlayer.destroy = { destroyed.setValue(true) }
        }
        let task = await store.send(.onAppear)
        continuation.yield(.paused)
        await store.receive(\.playbackStatusChanged) { $0.isPlaying = false }
        await task.cancel()
        #expect(destroyed.value)
    }

    @Test func sliderRejectsInvalidMediaAndGeometryAndClampsASeek() async {
        let seekTime = LockIsolated<Double?>(nil)
        let store = TestStore(initialState: CustomSliderReducer.State()) { CustomSliderReducer() } withDependencies: {
            $0.haptics.impactOccurred = { _ in }
            $0.videoPlayer.seek = { time in seekTime.withValue { $0 = time.seconds } }
        }
        await store.send(.videoAssetLoaded(duration: .infinity))
        await store.send(.videoAssetLoaded(duration: -1))
        await store.send(.videoAssetLoaded(duration: 10)) { $0.duration = 10 }
        await store.send(.gestureStarted) { $0.isDragging = true }
        await store.send(.playbackTimeUpdated(.init(seconds: 2, preferredTimescale: 600)))
        await store.send(.gestureChanged(.zero, size: .zero))
        #expect(seekTime.value == nil)
        await store.send(.gestureChanged(.init(x: 120, y: 0), size: .init(width: 100, height: 8))) {
            $0.currentTime = 10
        }
        #expect(seekTime.value == 10)
        await store.send(.gestureEnded) { $0.isDragging = false }
        await store.send(.adjustProgress(-0.05)) { $0.currentTime = 9.5 }
        #expect(seekTime.value == 9.5)
        await store.send(.playbackTimeUpdated(.indefinite))
        await store.send(.playbackTimeUpdated(.init(seconds: -2, preferredTimescale: 600))) { $0.currentTime = 0 }
    }
}
