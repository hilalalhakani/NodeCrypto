//
//  SearchFeatureTests.swift
//  Main
//
//  Created by Hilal Hakkani on 22/03/2025.
//

import ComposableArchitecture
import DependenciesTestSupport
import Foundation
import SearchFeature
import SharedModels
import SwiftUI
import Testing

#if os(iOS)
@Suite(.dependencies {
    $0.defaultInMemoryStorage = .init()
})
@MainActor
struct SearchSnapshotsTests {

    @Test
    func testInitialStateWithSearchHistory() {
        let store = StoreOf<SearchFeatureReducer>.snapshot(
            SearchFeatureReducer.State(
                searchHistory: ["Ethereum", "NFT", "DeFi"]
            )
        )

        let searchView = NavigationStack { SearchView(store: store) }
        assertScreenSnapshot(searchView)
    }

    @Test
    func testSearchingStateWithNoResults() {
        let store = StoreOf<SearchFeatureReducer>.snapshot(
            SearchFeatureReducer.State(
                searchBar: .init(searchText: "Cosmic"),
                searchHistory: ["Ethereum", "NFT", "DeFi", "Web3"],
                searchResults: [],
                isLoading: false
            )
        )

        let searchView = NavigationStack { SearchView(store: store) }
        assertScreenSnapshot(searchView)
    }

    @Test
    func testSearchingStateWithResults() {
        let store = StoreOf<SearchFeatureReducer>.snapshot(
            SearchFeatureReducer.State(
                searchBar: .init(searchText: "Cosmic"),
                searchHistory: ["Ethereum", "NFT", "DeFi", "Web3"],
                searchResults: .init(uniqueElements: [.mock1]),
                isLoading: false
            )
        )

        let searchView = NavigationStack { SearchView(store: store) }
        assertScreenSnapshot(searchView)
    }

    @Test
    func testInitialStateWithSearchHistory_french() {
        let store = StoreOf<SearchFeatureReducer>.snapshot(
            SearchFeatureReducer.State(
                searchHistory: ["Ethereum", "NFT", "DeFi"]
            )
        )

        let searchView = NavigationStack { SearchView(store: store) }
            .environment(\.locale, Locale(identifier: "fr"))

        assertScreenSnapshot(searchView, named: "testInitialStateWithSearchHistory_fr")
    }
}
#endif
