//
//  CustomSlider.swift
//  Main
//
//  Created by Hilal Hakkani on 03/12/2024.
//

import AVFoundation
import ComposableArchitecture
import SwiftUI

@Reducer
public struct CustomSliderReducer: Sendable {
    // MARK: - Properties
    @Dependency(\.videoPlayer) var player
    @Dependency(\.haptics) var haptics

    // MARK: - State
    @ObservableState
    public struct State: Equatable, Sendable {
        var duration: Double
        var currentTime: Double
        var isDragging: Bool
        
        public init(
            duration: Double = 0,
            currentTime: Double = 0,
            isDragging: Bool = false
        ) {
            self.duration = duration
            self.currentTime = currentTime
            self.isDragging = isDragging
        }

        var progress: Double {
            guard duration.isFinite, duration > 0, currentTime.isFinite else { return 0 }
            return (currentTime / duration).clamped(to: 0...1)
        }
    }

    // MARK: - Action
    public enum Action: Sendable {
        case onAppear
        case gestureStarted
        case gestureChanged(CGPoint, size: CGSize)
        case gestureEnded
        case adjustProgress(Double)
        case videoAssetLoaded(duration: Double)
        case playbackTimeUpdated(CMTime)
    }

    // MARK: - Reducer
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .onAppear:
                return .merge(
                    .run { [player] send in
                        for await duration in await player.duration() {
                            await send(.videoAssetLoaded(duration: duration.seconds))
                        }
                    },
                    .run { [player] send in
                        for await time in await player.currentTime() {
                            await send(.playbackTimeUpdated(time))
                        }
                    }
                )

            case .gestureStarted:
                state.isDragging = true
                haptics.impactOccurred(.light)
                return .none

            case let .gestureChanged(point, size):
                guard state.duration.isFinite, state.duration > 0,
                      size.width.isFinite, size.width > 0, point.x.isFinite else { return .none }
                
                seek(to: point.x / size.width, state: &state)
                return .none

            case let .adjustProgress(delta):
                guard delta.isFinite, state.duration.isFinite, state.duration > 0 else { return .none }
                seek(to: state.progress + delta, state: &state)
                return .none

            case .gestureEnded:
                state.isDragging = false
                return .none

            case let .playbackTimeUpdated(time):
                guard !state.isDragging, state.duration > 0, time.seconds.isFinite else { return .none }
                state.currentTime = time.seconds.clamped(to: 0...state.duration)
                return .none

            case let .videoAssetLoaded(duration):
                guard duration.isFinite, duration > 0 else { return .none }
                state.duration = duration
                state.currentTime = state.currentTime.clamped(to: 0...duration)
                return .none
            }
        }
    }
    private func seek(to progress: Double, state: inout State) {
        let seconds = progress.clamped(to: 0...1) * state.duration
        state.currentTime = seconds
        player.seek(CMTime(seconds: seconds, preferredTimescale: 600))
    }

}

// MARK: - CustomSlider
struct CustomSlider: View {
    // MARK: - Properties
    let trackHeight: CGFloat = 8
    let store: StoreOf<CustomSliderReducer>
    
    // MARK: - Initialization
    init(
        store: StoreOf<CustomSliderReducer>
    ) {
        self.store = store
    }

    // MARK: - Body
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .foregroundStyle(.gray)
                    .frame(height: trackHeight)
                progressBar(in: geometry)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(.rect)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        if !store.isDragging { store.send(.gestureStarted) }
                        store.send(.gestureChanged(gesture.location, size: geometry.size))
                    }
                    .onEnded { _ in store.send(.gestureEnded) }
            )
        }
        .frame(height: 44)
        .task { await store.send(.onAppear).finish() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Playback position", bundle: .module))
        .accessibilityValue(Text(store.progress, format: .percent.precision(.fractionLength(0))))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: store.send(.adjustProgress(0.05))
            case .decrement: store.send(.adjustProgress(-0.05))
            @unknown default: break
            }
        }
    }

    private func progressBar(in geometry: GeometryProxy) -> some View {
        Capsule()
            .foregroundStyle(Color.primary1)
            .frame(
                width: CGFloat(store.progress) * geometry.size.width,
                height: trackHeight
            )
            .allowsHitTesting(false)
    }
    
}

private extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
