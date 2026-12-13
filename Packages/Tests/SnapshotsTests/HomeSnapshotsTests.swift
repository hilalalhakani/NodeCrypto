#if os(iOS)
import HomeFeature
import SharedModels
import SwiftUI
import Testing

extension DatabaseSnapshots {
    @Suite
    @MainActor
    struct HomeSnapshotsTests {
        @Test func catalogLoading() {
            assertScreenSnapshot(NavigationStack { HomeView(store: .snapshot(.init())) })
        }

        @Test(arguments: ScreenLanguage.allCases)
        func catalogLoaded(_ language: ScreenLanguage) {
            let state = HomeFeature.State(creators: [.mock1, .mock2], isLoading: false, nfts: [.mock1, .mock2])

            assertScreenSnapshot(
                NavigationStack { HomeView(store: .snapshot(state)) },
                language: language
            )
        }

        @Test func catalogLoadFailure() {
            let state = HomeFeature.State(errorMessage: "Failed to load items", isLoading: false)

            assertScreenSnapshot(NavigationStack { HomeView(store: .snapshot(state)) })
        }
    }
}
#endif
