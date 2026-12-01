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
import SharedModels

@Reducer
public struct SearchFeatureReducer: Sendable {
    @Dependency(\.apiClient.home) var catalog
    private enum CancelID { case load }
    
    // MARK: - Initialization
    public init() {}

    // MARK: - State
    public enum SearchDestination: Hashable, Sendable {
        case bestArtist
        case recentUploaded
        case videos
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        public var searchText = ""
        public var searchHistory: [String] = []
        public var isSearching: Bool { !query.isEmpty }
        var query: String { searchText.trimmingCharacters(in: .whitespacesAndNewlines) }
        public var selectedDestination: SearchDestination?
        public var selectedSort: SortOrder = .title
        public var searchResults: IdentifiedArrayOf<NFTItem> = []
        public var isLoading = true
        public var loadFailed = false

        public var matchingItems: [NFTItem] {
            searchResults.filter {
                query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)
                    || $0.creator.localizedCaseInsensitiveContains(query)
            }.sorted { lhs, rhs in
                switch selectedSort {
                case .title: lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
                case .artist: lhs.creator.localizedStandardCompare(rhs.creator) == .orderedAscending
                }
            }
        }

        public init(
            searchText: String = "",
            searchHistory: [String] = [],
            selectedDestination: SearchDestination? = nil,
            searchResults: IdentifiedArrayOf<NFTItem> = [],
            isLoading: Bool = true
        ) {
            self.searchText = searchText
            self.searchHistory = searchHistory
            self.selectedDestination = selectedDestination
            self.searchResults = searchResults
            self.isLoading = isLoading
        }
    }

    public enum SortOrder: Hashable, Sendable { case title, artist }

    public enum Action: ViewAction, Sendable {
        case catalogResponse(Result<[NFTItem], any Error>)
        case view(View)

        @CasePathable
        public enum View: Sendable {
            case sortChanged(SortOrder)
            case historyItemTapped(String)
            case destinationChanged(SearchDestination?)
            case searchTextChanged(String)
            case searchSubmitted
            case clearSearchHistory
            case retry
            case task
        }
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.task), .view(.retry):
                state.isLoading = state.searchResults.isEmpty
                state.loadFailed = false
                return .run { [catalog] send in
                    await send(.catalogResponse(Result { try await catalog.getNFTS() }))
                }
                .cancellable(id: CancelID.load, cancelInFlight: true)

            case .view(.clearSearchHistory):
                state.searchHistory.removeAll()

            case let .view(.historyItemTapped(query)), let .view(.searchTextChanged(query)):
                state.searchText = query

            case .view(.searchSubmitted):
                let query = state.query
                guard !query.isEmpty else { return .none }
                state.searchHistory.removeAll { $0.caseInsensitiveCompare(query) == .orderedSame }
                state.searchHistory.append(query)

            case let .view(.sortChanged(sort)):
                state.selectedSort = sort

            case let .view(.destinationChanged(destination)):
                state.selectedDestination = destination

            case let .catalogResponse(.success(nfts)):
                state.searchResults = .init(nfts, uniquingIDsWith: { first, _ in first })
                state.isLoading = false

            case .catalogResponse(.failure):
                state.loadFailed = true
                state.isLoading = false
            }
            return .none
        }
    }
}

@ViewAction(for: SearchFeatureReducer.self)
public struct SearchView: View {
    // MARK: - Properties
    @Bindable public var store: StoreOf<SearchFeatureReducer>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
        .animation(reduceMotion ? nil : .easeInOut, value: store.isSearching)
        .task { await send(.task).finish() }
        .navigationDestination(item: $store.selectedDestination.sending(\.view.destinationChanged)) { destination in
            destinationView(destination)
        }
    }

    @ViewBuilder
    private func destinationView(_ destination: SearchFeatureReducer.SearchDestination) -> some View {
        if store.isLoading {
            ProgressView()
        } else if store.loadFailed {
            retryView
        } else {
            switch destination {
            case .bestArtist:
                List(Array(Set(store.searchResults.map(\.creator))).sorted(), id: \.self) { Text($0) }
                    .navigationTitle(Text("Artist", bundle: .module))
            case .recentUploaded:
                nftGrid(store.searchResults.elements)
                    .navigationTitle(Text("Collection", bundle: .module))
            case .videos:
                nftGrid(store.searchResults.filter { !$0.videoURL.isEmpty })
                    .navigationTitle(Text("Videos", bundle: .module))
            }
        }
    }

    private func onHistoryItemTapped(_ item: String) {
        send(.historyItemTapped(item))
    }

    private func onClearSearchHistory() {
        send(.clearSearchHistory)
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
            searchText: $store.searchText.sending(\.view.searchTextChanged),
            onSubmit: { send(.searchSubmitted) }
        )
        .padding(.horizontal, 25)
    }

    @ViewBuilder
    private var contentView: some View {
        if store.isSearching {
            VStack {
                Picker(selection: $store.selectedSort.sending(\.view.sortChanged)) {
                    Text("Title", bundle: .module).tag(SearchFeatureReducer.SortOrder.title)
                    Text("Artist", bundle: .module).tag(SearchFeatureReducer.SortOrder.artist)
                } label: {
                    Text("Sort by", bundle: .module)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                searchResults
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
        if store.isLoading {
            ProgressView()
        } else if store.loadFailed {
            retryView
        } else if store.matchingItems.isEmpty {
            noResultsView
        } else {
            nftGrid(store.matchingItems)
        }
    }

    private var noResultsView: some View {
        Text("No results found for '\(store.searchText)'", bundle: .module)
        .foregroundStyle(Color.neutral4)
        .frame(maxHeight: .infinity, alignment: .center)
    }

    private var retryView: some View {
        VStack {
            Text("Could not load collection", bundle: .module)
            Button { send(.retry) } label: { Text("Retry", bundle: .module) }
        }
    }

    private func nftGrid(_ items: [NFTItem]) -> some View {
        ScrollView {
            LazyVGrid(columns: gridLayout, spacing: 20) {
                ForEach(items) { nft in
                    nftCellView(nft)
                }
            }
            .padding()
        }
    }

    @ViewBuilder
    private func nftCellView(_ nft: NFTItem) -> some View {
        if let url = URL(string: nft.image) {
            SharedViews.RemoteImageView(url: url)
                .frame(height: 168)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(alignment: .bottomLeading) {
                    Text(nft.name)
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .padding(6)
                        .background(.black.opacity(0.7), in: .capsule)
                        .padding(8)
                }
                .overlay(alignment: .center) {
                    if !nft.videoURL.isEmpty {
                        videoIndicator
                    }
                }
                .accessibilityLabel(Text("\(nft.name), \(nft.creator)"))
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
                title: "Best artist"
            )

            suggestionLink(
                .recentUploaded,
                icon: "square.and.arrow.up.fill",
                color: .green,
                title: "Collection"
            )

            suggestionLink(
                .videos,
                icon: "play.circle.fill",
                color: .red,
                title: "Videos"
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
        title: LocalizedStringKey
    ) -> some View {
        Button { send(.destinationChanged(destination)) } label: {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .frame(width: 24, height: 24)
                    .padding(8)
                    .background(color.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 4) {
                    Text(title, bundle: .module)
                        .font(.headline)
                        .foregroundStyle(Color.neutral2)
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
                searchText: "Bitcoin",
                searchHistory: ["Ethereum", "NFT", "DeFi", "Web3"],
                searchResults: []
            )
        ) {
            SearchFeatureReducer()
        }
    )
}
