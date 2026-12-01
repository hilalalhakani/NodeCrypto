import ComposableArchitecture
import Foundation
import SearchFeature
import SharedModels
import Testing

@MainActor
struct SearchFeatureTests {
    @Test func searchFiltersCatalogByTitleAndCreator() async {
        let items: [NFTItem] = [.mock1, .mock2]
        let store = TestStore(initialState: SearchFeatureReducer.State()) {
            SearchFeatureReducer()
        } withDependencies: {
            $0.apiClient.home.getNFTS = { items + [.mock1] }
        }
        await store.send(.view(.onAppear))
        await store.receive(\.internal.onGetNFTResponse.success) {
            $0.searchResults = .init(uniqueElements: items)
            $0.isLoading = false
        }

        await store.send(.searchBar(.internal(.queryChanged("  SUNset ")))) {
            $0.searchBar.searchText = "  SUNset "
        }
        #expect(store.state.matchingItems == [.mock2])
        await store.send(.searchBar(.internal(.queryChanged("alpha")))) { $0.searchBar.searchText = "alpha" }
        #expect(store.state.matchingItems == [.mock1])
        await store.send(.searchBar(.internal(.queryChanged("absent")))) { $0.searchBar.searchText = "absent" }
        #expect(store.state.matchingItems.isEmpty)
        await store.send(.searchBar(.view(.clearSearchTextTapped))) { $0.searchBar.searchText = "" }
        #expect(!store.state.isSearching)
    }

    @Test func historyNormalizesSubmissionsAndRestoresSelectedQuery() async {
        let store = TestStore(initialState: SearchFeatureReducer.State(searchHistory: ["bitcoin", "ETH"])) {
            SearchFeatureReducer()
        }
        await store.send(.searchBar(.internal(.queryChanged("  ")))) { $0.searchBar.searchText = "  " }
        await store.send(.searchBar(.view(.searchButtonTapped)))
        #expect(!store.state.isSearching)
        await store.send(.searchBar(.internal(.queryChanged(" Bitcoin ")))) { $0.searchBar.searchText = " Bitcoin " }
        await store.send(.searchBar(.view(.searchButtonTapped)))
        await store.receive(\.searchBar.delegate.searchSubmitted) { $0.searchHistory = ["ETH", "Bitcoin"] }
        await store.send(.view(.historyItemTapped("ETH"))) { $0.searchBar.searchText = "ETH" }
        await store.send(.view(.clearSearchHistory)) { $0.searchHistory = [] }
    }

    @Test func failedLoadCanRetryAndNewListingsAppearOnReturn() async {
        let store = TestStore(initialState: SearchFeatureReducer.State()) {
            SearchFeatureReducer()
        } withDependencies: {
            $0.apiClient.home.getNFTS = { throw URLError(.cannotLoadFromNetwork) }
        }
        await store.send(.view(.onAppear))
        await store.receive(\.internal.onGetNFTResponse.failure) {
            $0.isLoading = false
            $0.loadFailed = true
        }
        store.dependencies.apiClient.home.getNFTS = { [] }
        await store.send(.view(.retry)) {
            $0.loadFailed = false
            $0.isLoading = true
        }
        await store.receive(\.internal.onGetNFTResponse.success) { $0.isLoading = false }
        store.dependencies.apiClient.home.getNFTS = { [.mock1] }
        await store.send(.view(.onAppear)) { $0.isLoading = true }
        await store.receive(\.internal.onGetNFTResponse.success) {
            $0.searchResults = [.mock1]
            $0.isLoading = false
        }
    }

    @Test func navigationTracksSelectionAndPopping() async {
        let store = TestStore(initialState: SearchFeatureReducer.State()) { SearchFeatureReducer() }
        await store.send(.view(.destinationChanged(.videos))) { $0.selectedDestination = .videos }
        await store.send(.view(.destinationChanged(nil))) { $0.selectedDestination = nil }
    }
}
