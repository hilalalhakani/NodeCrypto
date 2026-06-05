//
//  SearchView.swift
//  Main
//
//  Created by Hilal Hakkani on 23/02/2025.
//

import APIClient
import SwiftUI
import SharedViews
import StyleGuide
import ComposableArchitecture
import TCAHelpers
import Dependencies
import NavigatorUI

@Reducer
public struct SearchFeatureReducer: Sendable {
    @Dependency(\.apiClient.profile) var profileAPI
    
    // MARK: - Initialization
    public init() {}

    // MARK: - State
    public enum SearchDestination: Equatable, Sendable {
        case bestArtist
        case recentUploaded
        case videos
        case modeling
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        public var searchBar: SearchBarReducer.State = .init()
        public var searchHistory: [String] = []
        public var isSearching: Bool = false
        public var selectedDestination: SearchDestination? = nil
        public var selectedTitle: String = "Hot Bids"
        public var titles = ["Hot Bids", "Hot collection", "Hot artist"]
        public var searchResults: IdentifiedArrayOf<NFT> = []
        public var isLoading = true

        public init(
            searchBar: SearchBarReducer.State = .init(),
            searchHistory: [String] = [],
            isSearching: Bool = false,
            selectedDestination: SearchDestination? = nil,
            selectedTitle: String = "Hot Bids",
            titles: [String] = ["Hot Bids", "Hot collection", "Hot artist"],
            searchResults: IdentifiedArrayOf<NFT> = [],
            isLoading: Bool = true
        ) {
            self.searchBar = searchBar
            self.searchHistory = searchHistory
            self.isSearching = isSearching
            self.selectedDestination = selectedDestination
            self.selectedTitle = selectedTitle
            self.titles = titles
            self.searchResults = searchResults
            self.isLoading = isLoading
        }
    }

    // MARK: - Action
    @CasePathable
    public enum Action: TCAFeatureAction, Sendable {
        case view(ViewAction)
        case `internal`(InternalAction)
        case delegate(DelegateAction)
        case searchBar(SearchBarReducer.Action)
    }

    @CasePathable
    public enum InternalAction: Sendable {
        case onSelectedTitleChange(String)
        case onGetNFTResponse(Result<[NFT], Error>)
        case onSelectedDestinationChange(SearchDestination?)
    }

    @CasePathable
    public enum DelegateAction: Sendable {}

    @CasePathable
    public enum ViewAction: Sendable {
        case searchResultTapped(String)
        case historyItemTapped(String)
        case destinationSelected(SearchDestination)
        case clearSearchHistory
        case onAppear
    }

    // MARK: - Reducer
    public var body: some ReducerOf<Self> {
        Scope(state: \.searchBar, action: \.searchBar) {
            SearchBarReducer()
        }

        CombineReducers {
            NestedAction(\.view) { state, action in
                switch action {
                case .onAppear:
                    return .run { send in
                        await send(
                            .internal(
                                .onGetNFTResponse(
                                    .init(catching: {
                                        try await profileAPI.getSavedNFT()
                                    })
                                )
                            )
                        )
                    }

                case .clearSearchHistory:
                    state.searchHistory.removeAll()
                    return .none
                case .destinationSelected(let selectedDestination):
                    state.selectedDestination = selectedDestination
                    return .none
                default:
                    return .none
                }
            }

            NestedAction(\.internal) { state, action in
                switch action {
                case let .onGetNFTResponse(result):
                    switch result {
                    case .success(let nfts):
                        state.searchResults = .init(uniqueElements: nfts)
                        state.isLoading = false
                    case .failure:
                        state.isLoading = false
                    }
                    return .none
                case .onSelectedTitleChange(let title):
                    state.selectedTitle = title
                    return .none
                default:
                    return .none
                }
            }
        }

        NestedAction(\.searchBar) { state, action in
            switch action {
                case .delegate(let delegateAction):
                    switch delegateAction {
                        case let .searchTextDidChange(text):
                            state.isSearching = !text.isEmpty
                            return .none

                        case .searchDidClear:
                            state.isSearching = false
                            return .none

                        case .searchSubmitted:
                            state.searchHistory.append(state.searchBar.searchText)
                            return .none
                    }
                default:
                    return .none
            }

        }
    }
}

extension SearchFeatureReducer.SearchDestination: NavigationDestination {
    public var body: some View {
        switch self {
        case .bestArtist:
            Text("Artist", bundle: .module)
        case .modeling:
            Text("Modeling", bundle: .module)
        case .recentUploaded:
            Text("Recent Uploaded", bundle: .module)
        case .videos:
            Text("Videos", bundle: .module)
        }
    }
}

// MARK: - SearchView
public struct SearchView: View {
    // MARK: - Properties
    @Bindable var store: StoreOf<SearchFeatureReducer>
    @Environment(\.navigator) private var navigator

    // MARK: - Initialization
    public init(store: StoreOf<SearchFeatureReducer>) {
        self.store = store
    }

    // MARK: - Body
    public var body: some View {
        VStack(spacing: 20) {
            headerTitle
            searchBarView
            contentView
                .transition(.opacity)
        }
        .animation(.easeInOut, value: store.isSearching)
        .task { onAppearTask() }
    }

    // MARK: - Private Methods
    private func onAppearTask() {
        store.send(.view(.onAppear))
    }

    private func onTitleChange(_ title: String) {
        store.send(.internal(.onSelectedTitleChange(title)))
    }

    private func onDestinationSelected(_ destination: SearchFeatureReducer.SearchDestination) {
        store.send(.view(.destinationSelected(destination)))
        navigator.navigate(to: destination)
    }

    private func onHistoryItemTapped(_ item: String) {
        store.send(.view(.historyItemTapped(item)))
    }

    private func onClearSearchHistory() {
        store.send(.view(.clearSearchHistory))
    }

    private var headerTitle: some View {
        Text("Discover", bundle: .module)
            .foregroundStyle(Color.neutral2)
            .font(.custom(FontName.poppinsBold.rawValue, size: 24))
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var searchBarView: some View {
        SearchBar(
            store: store.scope(
                state: \.searchBar,
                action: \.searchBar
            )
        )
        .padding(.horizontal, 25)
    }

    @ViewBuilder
    private var contentView: some View {
        if store.isSearching {
            ZStack(alignment: .bottom) {
                searchResults
                ExpandingMenuButton(
                    selectedTitle: $store.selectedTitle.sending(
                        \.internal.onSelectedTitleChange
                    ),
                    titles: store.titles
                )
            }
        } else {
            suggestionsForm
        }
    }

    // MARK: - View Components
    private var gridLayout: [GridItem] {
        [
            GridItem(.flexible(), spacing: 8),
            GridItem(.flexible(), spacing: 8)
        ]
    }

    @ViewBuilder private var searchResults: some View {
        if store.searchResults.isEmpty {
            noResultsView
        } else {
            nftGridView
        }
    }

    private var noResultsView: some View {
        Text(
            String(
                format: String(localized: "No results found for '%@'", bundle: .module),
                store.searchBar.searchText
            )
        )
        .foregroundStyle(Color.neutral4)
        .frame(maxHeight: .infinity, alignment: .center)
    }

    private var nftGridView: some View {
        ScrollView {
            LazyVGrid(columns: gridLayout, spacing: 20) {
                ForEach(store.searchResults) { nft in
                    nftCellView(nft)
                }
            }
            .padding()
        }
    }

    @ViewBuilder
    private func nftCellView(_ nft: NFT) -> some View {
        if let url = URL(string: nft.imageURL) {
            SharedViews.RemoteImageView(url: url)
                .frame(height: 168)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(alignment: .topLeading) {
                    if nft.isNew {
                        newBadgeLabel
                    }
                }
                .overlay(alignment: .center) {
                    if nft.isVideo {
                        videoIndicator
                    }
                }
                .accessibilityLabel(Text("NFT artwork", bundle: .module))
        } else {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.neutral6)
                .frame(height: 168)
                .overlay {
                    Image(systemName: "photo")
                        .foregroundStyle(Color.neutral4)
                }
                .accessibilityLabel(Text("NFT artwork unavailable", bundle: .module))
        }
    }

    private var newBadgeLabel: some View {
        Text("New", bundle: .module)
            .padding(8)
            .foregroundStyle(Color.neutral8)
            .font(.custom(FontName.dmSansBold.rawValue, size: 14))
            .background(Color.primary4)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .circular))
            .padding(8)
    }

    private var videoIndicator: some View {
        Image(systemName: "play.circle.fill")
            .resizable()
            .frame(width: 44, height: 44)
            .foregroundStyle(Color.neutral8)
    }

    private var suggestionsForm: some View {
        Form {
            suggestionsSection
            searchHistorySection
        }
        .scrollContentBackground(.hidden)
    }

    private var suggestionsSection: some View {
        Section {
            suggestionLink(
                .bestArtist,
                icon: "star.fill",
                color: .yellow,
                title: String(localized: "Best artist", bundle: .module),
                subtitle: String(localized: "Top 50 artist of the month", bundle: .module)
            )

            suggestionLink(
                .recentUploaded,
                icon: "square.and.arrow.up.fill",
                color: .green,
                title: String(localized: "Recent uploaded", bundle: .module),
                subtitle: String(localized: "Top 50 artist of the month", bundle: .module)
            )

            suggestionLink(
                .videos,
                icon: "play.circle.fill",
                color: .red,
                title: String(localized: "Videos", bundle: .module),
                subtitle: String(localized: "Top 50 artist of the month", bundle: .module)
            )
        } header: {
            Text("Suggestions", bundle: .module)
                .font(.custom(FontName.poppinsRegular.rawValue, size: 12))
                .foregroundStyle(Color.neutral4)
        }
    }

    private var searchHistorySection: some View {
        Section {
            if store.searchHistory.isEmpty {
                Text("No search history", bundle: .module)
                    .foregroundStyle(Color.neutral4)
                    .italic()
            } else {
                ForEach(store.searchHistory, id: \.self) { item in
                    historyItemRow(item)
                }

                clearHistoryButton
            }
        } header: {
            Text("Search history", bundle: .module)
                .font(.custom(FontName.poppinsRegular.rawValue, size: 12))
                .foregroundStyle(Color.neutral4)
        }
    }

    private func historyItemRow(_ item: String) -> some View {
        Button { onHistoryItemTapped(item) } label: {
            HStack {
                Image(systemName: "clock.arrow.circlepath")
                    .foregroundStyle(.secondary)
                Text(item)
                    .foregroundStyle(.primary)
                Spacer()
            }
        }
    }

    private var clearHistoryButton: some View {
        Button { onClearSearchHistory() } label: {
            Text("Clear History", bundle: .module)
        }
        .foregroundStyle(.red)
    }

    private func suggestionLink(
        _ destination: SearchFeatureReducer.SearchDestination,
        icon: String,
        color: Color,
        title: String,
        subtitle: String
    ) -> some View {
        Button { onDestinationSelected(destination) } label: {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .frame(width: 24, height: 24)
                    .padding(8)
                    .background(color.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(Color.neutral2)
                    Text(subtitle)
                        .foregroundStyle(Color.neutral4)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(Color.neutral4)
            }
        }
        .contentShape(Rectangle())
        .buttonStyle(.plain)
        .padding(.vertical, 4)
    }
}

#Preview {
    SearchView(
        store: Store(
            initialState: SearchFeatureReducer.State(
                searchHistory: ["Ethereum", "NFT", "DeFi"]
            )
        ) {
            SearchFeatureReducer()
        }
    )
}

#Preview {
    SearchView(
        store: Store(
            initialState: SearchFeatureReducer.State(
                searchBar: .init(searchText: "Bitcoin"),
                searchHistory: ["Ethereum", "NFT", "DeFi", "Web3"],
                isSearching: true,
                searchResults: []
            )
        ) {
            SearchFeatureReducer()
        }
    )
}
