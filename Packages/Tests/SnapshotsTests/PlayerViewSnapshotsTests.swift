//
//  PlayerViewSnapshotsTests.swift
//
//
//  Created by Hilal Hakkani on 03/08/2024.
//

import ComposableArchitecture
import AVFoundation
import DependenciesTestSupport
import HomeFeature
import SharedModels
import SwiftUI
import Testing

#if os(iOS)
@Suite(.dependencies {
    $0.videoPlayer.player = { AVPlayer() }
})
@MainActor
struct PlayerViewSnapshotsTests {
    let nft = NFTItem.mock1

    @Test
    func testPlayerView_controlsVisible() {
        let store = StoreOf<PlayerViewReducer>.snapshot(
            .init(
                isPlaying: true,
                areControlsHidden: false,
                nft: nft
            )
        )

        let view = PlayerView(store: store)
        assertScreenSnapshot(view)
    }

    @Test
    func testPlayerView_controlsHidden() {
        let store = StoreOf<PlayerViewReducer>.snapshot(
            .init(
                isPlaying: true,
                areControlsHidden: true,
                nft: nft
            )
        )

        let view = PlayerView(store: store)
        assertScreenSnapshot(view)
    }

    @Test
    func testPlayerView_paused() {
        let store = StoreOf<PlayerViewReducer>.snapshot(
            .init(
                isPlaying: false,
                areControlsHidden: false,
                nft: nft
            )
        )

        let view = PlayerView(store: store)
        assertScreenSnapshot(view)
    }
}
#endif
