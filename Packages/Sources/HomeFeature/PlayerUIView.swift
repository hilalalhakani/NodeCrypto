//
//  PlayerUIView.swift
//  Main
//
//  Created by Hilal Hakkani on 03/12/2024.
//

import AVFoundation

#if canImport(UIKit)
import UIKit

class PlayerUIView: UIView {
    override static var layerClass: AnyClass {
        return AVPlayerLayer.self
    }

    var playerLayer: AVPlayerLayer {
        return self.layer as! AVPlayerLayer
    }

    init(player: AVPlayer) {
        super.init(frame: .zero)
        isOpaque = false
        backgroundColor = .clear
        playerLayer.backgroundColor = nil
        playerLayer.isOpaque = false
        playerLayer.player = player
        playerLayer.videoGravity = .resizeAspect
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

}

#elseif canImport(AppKit)
import AppKit

class PlayerNSView: NSView {
    let playerLayer = AVPlayerLayer()

    init(player: AVPlayer) {
        super.init(frame: .zero)
        wantsLayer = true
        layer = playerLayer
        playerLayer.backgroundColor = nil
        playerLayer.isOpaque = false
        playerLayer.player = player
        playerLayer.videoGravity = .resizeAspect
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

}
#endif
