//
//  CustomSlider.swift
//  Main
//
//  Created by Hilal Hakkani on 03/12/2024.
//

import AVFoundation
import ComposableArchitecture
import StyleGuide
import SwiftUI

@Reducer
public struct PlaybackSlider: Sendable {
    // MARK: - Properties
    @Dependency(\.haptics) var haptics
    @Dependency(\.videoPlayer) var player
    private enum CancelID { case observe, seek }

    // MARK: - State
    @ObservableState
    public struct State: Equatable, Sendable {
        var currentTime: Double
        var duration: Double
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
        case accessibilityProgressAdjusted(Double)
        case gestureChanged(CGPoint, size: CGSize)
        case gestureEnded
        case playbackTimeUpdated(CMTime)
        case task
        case videoAssetLoaded(duration: Double)
    }

    // MARK: - Reducer
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .task:
                return .merge(
                    .run { @MainActor [player] send in
                        for await duration in player.duration() {
                            send(.videoAssetLoaded(duration: duration.seconds))
                        }
                    },
                    .run { @MainActor [player] send in
                        for await time in player.currentTime() {
                            send(.playbackTimeUpdated(time))
                        }
                    }
                )
                .cancellable(id: CancelID.observe, cancelInFlight: true)

            case let .gestureChanged(point, size):
                guard state.duration.isFinite, state.duration > 0,
                      size.width.isFinite, size.width > 0, point.x.isFinite else { return .none }
                let effect = seek(to: point.x / size.width, state: &state)
                guard !state.isDragging else { return effect }
                state.isDragging = true
                return .merge(effect, .run { _ in haptics.impactOccurred(.light) })

            case let .accessibilityProgressAdjusted(delta):
                guard delta.isFinite, state.duration.isFinite, state.duration > 0 else { return .none }
                return seek(to: state.progress + delta, state: &state)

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

    private func seek(to progress: Double, state: inout State) -> Effect<Action> {
        let seconds = progress.clamped(to: 0...1) * state.duration
        state.currentTime = seconds
        return .run { @MainActor [player] _ in
            guard !Task.isCancelled else { return }
            player.seek(CMTime(seconds: seconds, preferredTimescale: 600))
        }
        .cancellable(id: CancelID.seek, cancelInFlight: true)
    }

}

// MARK: - CustomSlider
struct CustomSlider: View {
    // MARK: - Properties
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let trackHeight: CGFloat = 8
    let store: StoreOf<PlaybackSlider>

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
                    .onChanged { store.send(.gestureChanged($0.location, size: geometry.size)) }
                    .onEnded { _ in store.send(.gestureEnded) }
            )
        }
        .frame(height: 44)
        .task { await store.send(.task).finish() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Playback position", bundle: .module))
        .accessibilityValue(Text(store.progress, format: .percent.precision(.fractionLength(0))))
        .accessibilityAdjustableAction(accessibilityProgressAdjusted)
    }

    private func accessibilityProgressAdjusted(_ direction: AccessibilityAdjustmentDirection) {
        switch direction {
        case .increment: store.send(.accessibilityProgressAdjusted(0.05))
        case .decrement: store.send(.accessibilityProgressAdjusted(-0.05))
        @unknown default: break
        }
    }

    private func progressBar(in geometry: GeometryProxy) -> some View {
        Capsule()
            .foregroundStyle(Color.primary1)
            .frame(
                width: CGFloat(store.progress) * geometry.size.width,
                height: trackHeight
            )
            .animation(
                reduceMotion || store.isDragging ? nil : .linear(duration: VideoPlayerClient.updateInterval),
                value: store.progress
            )
            .allowsHitTesting(false)
    }
    
}

private extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
