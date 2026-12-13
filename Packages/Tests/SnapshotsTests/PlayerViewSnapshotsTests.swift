//
//  Created by Hilal Hakkani on 03/08/2024.
//

#if os(iOS)
import AVFoundation
import DependenciesTestSupport
import HomeFeature
import SharedModels
import Testing

@Suite(.dependencies {
    $0.videoPlayer.player = { AVPlayer() }
})
@MainActor
struct PlayerViewSnapshotsTests {
    @Test func playing() {
        assertScreenSnapshot(PlayerView(store: .snapshot(.init(isPlaying: true, nft: .mock1))))
    }

    @Test func controlsHidden() {
        assertScreenSnapshot(
            PlayerView(store: .snapshot(.init(isPlaying: true, areControlsHidden: true, nft: .mock1)))
        )
    }

    @Test func paused() {
        assertScreenSnapshot(PlayerView(store: .snapshot(.init(isPlaying: false, nft: .mock1))))
    }
}
#endif
