#if os(iOS)
import HomeFeature
import SharedModels
import SwiftUI
import Testing

@MainActor
struct HomeSnapshotsTests {
    @Test func test_initialLoadingState() {
        assertScreenSnapshot(NavigationStack { HomeView(store: .snapshot(.init())) })
    }

    @Test func test_loadedState() {
        let state = HomeFeature.State(creators: [.mock1, .mock2], isLoading: false, nfts: [.mock1, .mock2])
        assertScreenSnapshot(NavigationStack { HomeView(store: .snapshot(state)) })
    }

    @Test func test_loadedState_french() {
        let state = HomeFeature.State(creators: [.mock1], isLoading: false, nfts: [.mock1])
        assertScreenSnapshot(
            NavigationStack { HomeView(store: .snapshot(state)) }.environment(\.locale, Locale(identifier: "fr")),
            named: "test_loadedState_fr"
        )
    }
}
#endif
