//
//  VideoPlayerView.swift
//  Main
//
//  Created by Hilal Hakkani on 03/12/2024.
//

import AVFoundation
import Dependencies
import SwiftUI

final class PlayerReadinessObserver {
    private var observation: NSKeyValueObservation?

    func observe(_ layer: AVPlayerLayer, onChange: @escaping @MainActor @Sendable (Bool) -> Void) {
        observation = layer.observe(\.isReadyForDisplay, options: [.initial, .new]) { _, change in
            let ready = change.newValue ?? false
            Task { @MainActor in onChange(ready) }
        }
    }
}

#if canImport(UIKit)
import UIKit

struct VideoPlayerView: UIViewRepresentable {
    @Dependency(\.videoPlayer.player) private var player
    let onReady: @MainActor @Sendable (Bool) -> Void

    func makeCoordinator() -> PlayerReadinessObserver { PlayerReadinessObserver() }

    func makeUIView(context: Context) -> PlayerUIView {
        let view = PlayerUIView(player: player())
        context.coordinator.observe(view.playerLayer, onChange: onReady)
        return view
    }

    func updateUIView(_ uiView: PlayerUIView, context: Context) {}
}

#elseif canImport(AppKit)
import AppKit

struct VideoPlayerView: NSViewRepresentable {
    @Dependency(\.videoPlayer.player) private var player
    let onReady: @MainActor @Sendable (Bool) -> Void

    func makeCoordinator() -> PlayerReadinessObserver { PlayerReadinessObserver() }

    func makeNSView(context: Context) -> PlayerNSView {
        let view = PlayerNSView(player: player())
        context.coordinator.observe(view.playerLayer, onChange: onReady)
        return view
    }

    func updateNSView(_ nsView: PlayerNSView, context: Context) {}
}
#endif
