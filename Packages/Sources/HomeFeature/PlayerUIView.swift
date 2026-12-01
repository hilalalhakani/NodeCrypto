//
//  PlayerUIView.swift
//  Main
//
//  Created by Hilal Hakkani on 03/12/2024.
//

import AVFoundation
import Dependencies

#if canImport(UIKit)
import UIKit

class PlayerUIView: UIView {
    override static var layerClass: AnyClass {
        return AVPlayerLayer.self
    }

    var playerLayer: AVPlayerLayer {
        return self.layer as! AVPlayerLayer
    }

    @Dependency(\.videoPlayer) var videoPlayer

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        backgroundColor = .clear
        initializePlayer()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func initializePlayer() {
        playerLayer.backgroundColor = nil
        playerLayer.isOpaque = false
        playerLayer.player = videoPlayer.player()
        playerLayer.videoGravity = .resizeAspect
    }
}

#elseif canImport(AppKit)
import AppKit

class PlayerNSView: NSView {
    let playerLayer = AVPlayerLayer()

    @Dependency(\.videoPlayer) var videoPlayer

    override init(frame: CGRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer = playerLayer
        initializePlayer()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func initializePlayer() {
        playerLayer.backgroundColor = nil
        playerLayer.isOpaque = false
        playerLayer.player = videoPlayer.player()
        playerLayer.videoGravity = .resizeAspect
    }
}
#endif
