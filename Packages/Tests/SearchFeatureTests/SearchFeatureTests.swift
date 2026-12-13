import ComposableArchitecture
import Foundation
import SearchFeature
import SharedModels
import Testing

@MainActor
struct SearchFeatureTests {
    @Test func searchFiltersCatalogByTitleAndCreator() async {
        let items: [NFTItem] = [.mock1, .mock2]
        let store = TestStore(initialState: Search.State()) {
            Search()
        } withDependencies: {
            $0.apiClient.home.getNFTs = { items + [.mock1] }
        }
        await store.send(.view(.task))
        await store.receive(\.catalogResponse.success) {
            $0.searchResults = .init(uniqueElements: items)
            $0.isLoading = false
        }

        await store.send(\.view.searchTextChanged, "  SUNset ") {
            $0.searchText = "  SUNset "
        }
        expectNoDifference(store.state.matchingItems, [.mock2])
        await store.send(\.view.searchTextChanged, "alpha") { $0.searchText = "alpha" }
        expectNoDifference(store.state.matchingItems, [.mock1])
        await store.send(\.view.searchTextChanged, "absent") { $0.searchText = "absent" }
        #expect(store.state.matchingItems.isEmpty)
        await store.send(.view(.searchTextChanged(""))) { $0.searchText = "" }
        #expect(!store.state.isSearching)
    }

    @Test func historyNormalizesSubmissionsAndRestoresSelectedQuery() async {
        let store = TestStore(initialState: Search.State(searchHistory: ["bitcoin", "ETH"])) {
            Search()
        }
        await store.send(\.view.searchTextChanged, "  ") { $0.searchText = "  " }
        await store.send(.view(.searchSubmitted))
        #expect(!store.state.isSearching)
        await store.send(\.view.searchTextChanged, " Bitcoin ") { $0.searchText = " Bitcoin " }
        await store.send(\.view.searchSubmitted) {
            $0.searchHistory.removeFirst()
            $0.searchHistory.append("Bitcoin")
        }
        await store.send(.view(.historyItemTapped("ETH"))) { $0.searchText = "ETH" }
        await store.send(\.view.clearHistoryButtonTapped) { $0.searchHistory.removeAll() }
    }

    @Test func failedLoadCanRetryAndNewListingsAppearOnReturn() async {
        let store = TestStore(initialState: Search.State()) {
            Search()
        } withDependencies: {
            $0.apiClient.home.getNFTs = { throw URLError(.cannotLoadFromNetwork) }
        }
        await store.send(.view(.task))
        await store.receive(\.catalogResponse.failure) {
            $0.isLoading = false
            $0.loadFailed = true
        }
        store.dependencies.apiClient.home.getNFTs = { [] }
        await store.send(\.view.retryButtonTapped) {
            $0.loadFailed = false
            $0.isLoading = true
        }
        await store.receive(\.catalogResponse.success) { $0.isLoading = false }
        store.dependencies.apiClient.home.getNFTs = { [.mock1] }
        await store.send(.view(.task)) { $0.isLoading = true }
        await store.receive(\.catalogResponse.success) {
            $0.searchResults = [.mock1]
            $0.isLoading = false
        }
    }

    @Test func navigationTracksSelectionAndPopping() async {
        let store = TestStore(initialState: Search.State()) { Search() }
        await store.send(.view(.destinationChanged(.videos))) { $0.selectedDestination = .videos }
        await store.send(.view(.destinationChanged(nil))) { $0.selectedDestination = nil }
    }

    @Test func videosOpenThePlayerAndDismissBackToTheSameCollection() async {
        let state = Search.State(selectedDestination: .videos, searchResults: [.mock1, .mock2], isLoading: false)
        let store = TestStore(initialState: state) { Search() }

        await store.send(\.view.nftTapped, "removed")
        await store.send(\.view.nftTapped, NFTItem.mock1.id)
        await store.send(\.view.nftTapped, NFTItem.mock2.id) {
            $0.player = .init(nft: .mock2)
        }
        await store.send(\.player.view.stopPlayerButtonTapped)
        await store.receive(\.player.dismiss) { $0.player = nil }
        expectNoDifference(store.state.selectedDestination, .videos)
    }

    @Test func sortingByArtistReordersOnlyTheDisplayedResults() async {
        let first = NFTItem(
            image: "", name: "A", creator: "Zed", creatorImage: "", price: "", cryptoPrice: "", videoURL: ""
        )
        let state = Search.State(searchResults: [.mock1, first], isLoading: false)
        let store = TestStore(initialState: state) { Search() }

        expectNoDifference(store.state.matchingItems, [first, .mock1])
        await store.send(\.view.sortChanged, .artist) { $0.selectedSort = .artist }
        expectNoDifference(store.state.matchingItems, [.mock1, first])
    }
}
