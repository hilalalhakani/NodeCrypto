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
        await store.send(.view(.task))
        await store.receive(\.catalogResponse.success) {
            $0.searchResults = .init(uniqueElements: items)
            $0.isLoading = false
        }

        await store.send(\.view.searchTextChanged, "  SUNset ") {
            $0.searchText = "  SUNset "
        }
        #expect(store.state.matchingItems == [.mock2])
        await store.send(\.view.searchTextChanged, "alpha") { $0.searchText = "alpha" }
        #expect(store.state.matchingItems == [.mock1])
        await store.send(\.view.searchTextChanged, "absent") { $0.searchText = "absent" }
        #expect(store.state.matchingItems.isEmpty)
        await store.send(.view(.searchTextChanged(""))) { $0.searchText = "" }
        #expect(!store.state.isSearching)
    }

    @Test func historyNormalizesSubmissionsAndRestoresSelectedQuery() async {
        let store = TestStore(initialState: SearchFeatureReducer.State(searchHistory: ["bitcoin", "ETH"])) {
            SearchFeatureReducer()
        }
        await store.send(\.view.searchTextChanged, "  ") { $0.searchText = "  " }
        await store.send(.view(.searchSubmitted))
        #expect(!store.state.isSearching)
        await store.send(\.view.searchTextChanged, " Bitcoin ") { $0.searchText = " Bitcoin " }
        await store.send(\.view.searchSubmitted) { $0.searchHistory = ["ETH", "Bitcoin"] }
        await store.send(.view(.historyItemTapped("ETH"))) { $0.searchText = "ETH" }
        await store.send(.view(.clearSearchHistory)) { $0.searchHistory = [] }
    }

    @Test func failedLoadCanRetryAndNewListingsAppearOnReturn() async {
        let store = TestStore(initialState: SearchFeatureReducer.State()) {
            SearchFeatureReducer()
        } withDependencies: {
            $0.apiClient.home.getNFTS = { throw URLError(.cannotLoadFromNetwork) }
        }
        await store.send(.view(.task))
        await store.receive(\.catalogResponse.failure) {
            $0.isLoading = false
            $0.loadFailed = true
        }
        store.dependencies.apiClient.home.getNFTS = { [] }
        await store.send(.view(.retry)) {
            $0.loadFailed = false
            $0.isLoading = true
        }
        await store.receive(\.catalogResponse.success) { $0.isLoading = false }
        store.dependencies.apiClient.home.getNFTS = { [.mock1] }
        await store.send(.view(.task)) { $0.isLoading = true }
        await store.receive(\.catalogResponse.success) {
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
