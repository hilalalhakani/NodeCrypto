//
//  PlayerView.swift
//  Main
//
//  Created by Hilal Hakkani on 02/12/2024.
//

import AVFoundation
import StyleGuide
import SwiftUI
import ComposableArchitecture
import SharedModels
import SharedViews

public extension NFTItem {
    var hasPlayablePreview: Bool {
        guard let url = URL(string: videoURL) else { return false }
        return url.isFileURL || (["https", "http"].contains(url.scheme?.lowercased() ?? "") && url.host != nil)
    }
}

public extension View {
    func playerPresentation(item: Binding<StoreOf<PlayerFeature>?>) -> some View {
        #if canImport(UIKit)
        fullScreenCover(item: item) { PlayerView(store: $0) }
        #else
        sheet(item: item) { PlayerView(store: $0) }
        #endif
    }
}

@Reducer
public struct PlayerFeature: Sendable {
    // MARK: - Properties
    @Dependency(\.dismiss) var dismiss
    @Dependency(\.videoPlayer) var player
    private enum CancelID { case playback, playPause, volume }

    // MARK: - State
    @ObservableState
    public struct State: Equatable, Sendable {
        public var areControlsHidden: Bool
        public var isPlaying: Bool
        public var nft: NFTItem
        public var sliderState: PlaybackSlider.State
        public var volume: Double

        public init(
            isPlaying: Bool = true,
            areControlsHidden: Bool = false,
            nft: NFTItem,
            sliderState: PlaybackSlider.State = .init(),
            volume: Double = 0.4
        ) {
            self.isPlaying = isPlaying
            self.areControlsHidden = areControlsHidden
            self.nft = nft
            self.sliderState = sliderState
            self.volume = volume.isFinite ? min(1, max(0, volume)) : 0
        }
    }

    // MARK: - Action
    public enum Action: ViewAction, Sendable {
        case playbackStatusChanged(AVPlayer.TimeControlStatus)
        case slider(PlaybackSlider.Action)
        case view(View)

        @CasePathable
        public enum View: BindableAction, Sendable {
            case binding(BindingAction<State>)
            case hideControlsButtonTapped
            case playPauseButtonTapped
            case showControlsTapped
            case stopPlayerButtonTapped
            case task
        }
    }
    
    // MARK: - Initialization
    public init() {}

    // MARK: - Reducer
    public var body: some ReducerOf<Self> {
        BindingReducer(action: \.view)

        Scope(state: \.sliderState, action: \.slider) {
            PlaybackSlider()
        }

        Reduce { state, action in
            switch action {
            case .view(.binding(\.volume)):
                state.volume = state.volume.isFinite ? min(1, max(0, state.volume)) : 0
                return .run { @MainActor [player, volume = Float(state.volume)] _ in
                    guard !Task.isCancelled else { return }
                    player.setVolume(volume)
                }
                .cancellable(id: CancelID.volume, cancelInFlight: true)
                
            case .view(.binding):
                return .none

            case .view(.hideControlsButtonTapped):
                state.areControlsHidden = true
                return .none

            case .view(.task):
                return .run { @MainActor [player, url = state.nft.videoURL, volume = Float(state.volume)] send in
                    try Task.checkCancellation()
                    let playback = player.start(url, volume)
                    defer { playback.stop() }
                    for await status in playback.statuses {
                        send(.playbackStatusChanged(status))
                    }
                }
                .cancellable(id: CancelID.playback, cancelInFlight: true)

            case let .playbackStatusChanged(status):
                state.isPlaying = status != .paused
                return .none

            case .view(.playPauseButtonTapped):
                state.isPlaying.toggle()
                return .run { @MainActor [player, isPlaying = state.isPlaying] _ in
                    guard !Task.isCancelled else { return }
                    if isPlaying { player.play() } else { player.pause() }
                }
                .cancellable(id: CancelID.playPause, cancelInFlight: true)

            case .view(.showControlsTapped):
                state.areControlsHidden = false
                return .none

            case .slider:
                return .none

            case .view(.stopPlayerButtonTapped):
                return .run { _ in await dismiss() }
            }
        }
    }
}

@ViewAction(for: PlayerFeature.self)
public struct PlayerView: View {
    // MARK: - Properties
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable public var store: StoreOf<PlayerFeature>
    @State private var videoReady = false

    // MARK: - Initialization
    public init(store: StoreOf<PlayerFeature>) {
        self.store = store
    }

    // MARK: - Body
    public var body: some View {
        ZStack {
            Color.black
            VideoPlayerView { videoReady = $0 }
            if !videoReady {
                RemoteImageView(store.nft.image)
                    .aspectRatio(contentMode: .fit)
                    .accessibilityHidden(true)
            }
        }
        .ignoresSafeArea()
        .onTapGesture { send(.showControlsTapped) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Show playback controls", bundle: .module))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { send(.showControlsTapped) }
        .accessibilityHidden(!store.areControlsHidden)
        .overlay { controlsOverlay }
        .task { await send(.task).finish() }
    }
    
    // MARK: - View Components
    private var controlsOverlay: some View {
        VStack {
            Button { send(.stopPlayerButtonTapped) } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.white)
                    .padding()
            }
            .accessibilityLabel(Text("Close preview", bundle: .module))
            .frame(maxWidth: .infinity, alignment: .trailing)

            Spacer()

            VStack(spacing: 7) {
                ItemDetails(nft: store.nft)

                VStack(spacing: 10) {
                    HStack {
                        Button { send(.playPauseButtonTapped) } label: {
                            Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                                .frame(width: 20, height: 20)
                                .foregroundStyle(Color.neutral2)
                        }
                        .accessibilityLabel(Text(store.isPlaying ? "Pause" : "Play", bundle: .module))

                        CustomSlider(
                            store: store.scope(
                                state: \.sliderState,
                                action: \.slider
                            )
                        )

                        Button { send(.hideControlsButtonTapped) } label: {
                            Image(systemName: "arrow.down.right.and.arrow.up.left")
                                .frame(width: 20, height: 20)
                                .foregroundStyle(Color.neutral2)
                        }
                        .accessibilityLabel(Text("Hide playback controls", bundle: .module))
                    }
                    .frame(height: 44)

                    volumeIndicator
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(.white)
                .clipShape(.rect(cornerRadius: 20))

            }
            .padding(.vertical, 40)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .opacity(store.areControlsHidden ? 0 : 1)
        .allowsHitTesting(!store.areControlsHidden)
        .accessibilityHidden(store.areControlsHidden)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: store.areControlsHidden)
    }

    private var volumeIndicator: some View {
        HStack {
            Image(systemName: "speaker.fill")
                .foregroundStyle(Color.neutral2)
            Slider(value: $store.volume, in: 0...1)
                .accessibilityLabel(Text("Volume", bundle: .module))
                .tint(Color.neutral2)
            Image(systemName: "speaker.wave.3.fill")
                .foregroundStyle(Color.neutral2)
        }
    }
    
}

// MARK: - Preview
#Preview {
    PlayerView(store: Store(initialState: PlayerFeature.State(nft: .mock2)) { PlayerFeature() })
}
