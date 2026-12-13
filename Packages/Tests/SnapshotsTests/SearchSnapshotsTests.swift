#if os(iOS)
import ComposableArchitecture
import SearchFeature
import SharedModels
import SwiftUI
import Testing

extension DatabaseSnapshots {
    @Suite
    @MainActor
    struct SearchSnapshotsTests {
        @Test(arguments: ScreenLanguage.allCases)
        func searchHistory(_ language: ScreenLanguage) {
            let state = Search.State(searchHistory: ["Ethereum", "NFT", "DeFi"])

            assertScreenSnapshot(
                NavigationStack { SearchView(store: .snapshot(state)) },
                language: language
            )
        }

        @Test func noResults() {
            let state = Search.State(searchText: "Cosmic", isLoading: false)

            assertScreenSnapshot(NavigationStack { SearchView(store: .snapshot(state)) })
        }

        @Test func results() {
            let state = Search.State(searchText: "Cosmic", searchResults: [.mock1], isLoading: false)

            assertScreenSnapshot(NavigationStack { SearchView(store: .snapshot(state)) })
        }

        @Test func searchLoadFailure() {
            var state = Search.State(searchText: "Cosmic", isLoading: false)
            state.loadFailed = true

            assertScreenSnapshot(NavigationStack { SearchView(store: .snapshot(state)) })
        }
    }
}
#endif
