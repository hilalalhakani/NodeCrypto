import APIClient
import StyleGuide
import SwiftUI
import ComposableArchitecture
import SharedModels
import TCAHelpers
import SharedViews

@Reducer
public struct HomeFeature: Sendable {
    @Dependency(\.apiClient.home) var api
    private enum CancelID { case load }

    // MARK: - Initialization
    public init() {}

    // MARK: - State
    @ObservableState
    public struct State: Equatable, Sendable {

        @Presents public var allCreatorsState: AllCreatorsReducer.State?
        public var creators: IdentifiedArrayOf<Creator> = []
        public var errorMessage: String?
        public var isLoading = true
        public var nfts: IdentifiedArrayOf<NFTItem> = []
        @Presents public var playerViewReducerState: PlayerViewReducer.State?

        public init() {}
        
        public init(
            allCreatorsState: AllCreatorsReducer.State? = nil,
            creators: [Creator] = [],
            errorMessage: String? = nil,
            isLoading: Bool = true,
            nfts: [NFTItem] = [],
            playerViewReducerState: PlayerViewReducer.State? = nil
        ) {
            self.allCreatorsState = allCreatorsState
            self.creators = .init(uniqueElements: creators)
            self.errorMessage = errorMessage
            self.isLoading = isLoading
            self.nfts = .init(uniqueElements: nfts)
            self.playerViewReducerState = playerViewReducerState
        }
    }

    public struct Catalog: Equatable, Sendable {
        let creators: [Creator]
        let nfts: [NFTItem]
    }

    // MARK: - Action
    @CasePathable
    public enum Action: Sendable, TCAFeatureAction {
        case delegate(DelegateAction)
        case `internal`(InternalAction)
        case view(ViewAction)
    }

    @CasePathable
    public enum DelegateAction: Sendable {}

    @CasePathable
    public enum InternalAction: Sendable {
        case allCreatorsAction(PresentationAction<AllCreatorsReducer.Action>)
        case catalogResponse(Result<Catalog, any Error>)
        case playerViewAction(PresentationAction<PlayerViewReducer.Action>)
    }

    @CasePathable
    public enum ViewAction: Sendable {
        case allCreatorsButtonTapped
        case nftTapped(NFTItem)
        case retryButtonTapped
        case task
    }

    // MARK: - Reducer
    public var body: some Reducer<State, Action> {

        CombineReducers {
            // MARK: Internal Actions
            NestedAction(\.internal) { state, action in

                switch action {
                case .allCreatorsAction:
                    return .none

                case let .catalogResponse(.success(catalog)):
                    state.creators = .init(catalog.creators, uniquingIDsWith: { first, _ in first })
                    state.nfts = .init(catalog.nfts, uniquingIDsWith: { first, _ in first })
                    state.isLoading = false
                    return .none

                case .catalogResponse(.failure):
                    state.errorMessage = String(localized: "Failed to load items", bundle: .module)
                    state.isLoading = false
                    return .none

                case .playerViewAction(.presented(.delegate(.playerClosed))):
                    state.playerViewReducerState = nil
                    return .none

                case .playerViewAction:
                    return .none
                }
            }

            // MARK: View Actions
            NestedAction(\.view) { state, action in

                switch action {

                case .allCreatorsButtonTapped:
                    state.allCreatorsState = .init(
                        creators: state.creators.elements
                    )
                    return .none

                case let .nftTapped(nftItem):
                    guard nftItem.hasPlayablePreview else { return .none }
                    state.playerViewReducerState = .init(nft: nftItem)
                    return .none

                case .retryButtonTapped, .task:
                    state.errorMessage = nil
                    state.isLoading = state.nfts.isEmpty && state.creators.isEmpty
                    return .run { [api] send in
                        async let creators = api.getCreators()
                        async let nfts = api.getNFTS()
                        let catalog = try await Catalog(creators: creators, nfts: nfts)
                        await send(.internal(.catalogResponse(.success(catalog))))
                    } catch: { error, send in
                        await send(.internal(.catalogResponse(.failure(error))))
                    }
                    .cancellable(id: CancelID.load, cancelInFlight: true)

                }
            }
        }
        .ifLet(\.$allCreatorsState, action: \.internal.allCreatorsAction) {
            AllCreatorsReducer()
        }
        .ifLet(\.$playerViewReducerState, action: \.internal.playerViewAction) {
            PlayerViewReducer()
        }
    }
}

public struct HomeView: View {
    // MARK: - Properties
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable var store: StoreOf<HomeFeature>

    // MARK: - Initialization
    public init(store: StoreOf<HomeFeature>) {
        self.store = store
    }

    // MARK: - Body
    public var body: some View {
        VStack(spacing: 0) {
            if let errorMessage = store.errorMessage {
                HomeErrorView(
                    message: errorMessage,
                    onRetry: {
                        store.send(.view(.retryButtonTapped))
                    }
                )
            }
            if store.errorMessage == nil || !store.nfts.isEmpty || !store.creators.isEmpty {
                mainContentView
            }
        }
        .transition(.opacity)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: store.errorMessage)
        #if canImport(UIKit)
        .fullScreenCover(
            item: $store.scope(
                state: \.playerViewReducerState,
                action: \.internal.playerViewAction
            )
        ) { store in
            PlayerView(store: store)
        }
        #else
        .sheet(
            item: $store.scope(
                state: \.playerViewReducerState,
                action: \.internal.playerViewAction
            )
        ) { store in
            PlayerView(store: store)
        }
        #endif
        .navigationDestination(
            item: $store.scope(state: \.allCreatorsState, action: \.internal.allCreatorsAction),
            destination: AllCreatorsView.init
        )
        .task {
            await store.send(.view(.task)).finish()
        }
    }

    // MARK: - View Components
    private var mainContentView: some View {
        VStack(alignment: .leading, spacing: 0) {
            HomeHeaderView(isLoading: store.isLoading) {
                store.send(.view(.allCreatorsButtonTapped))
            }

            BestSellersSection(
                creators: store.creators,
                isLoading: store.isLoading
            )

            FeaturedItemsSection(
                nfts: store.nfts,
                isLoading: store.isLoading
            ) { nft in
                store.send(.view(.nftTapped(nft)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Subviews

private struct HomeHeaderView: View {
    let isLoading: Bool
    let onAllCreatorsTapped: () -> Void

    var body: some View {
        HStack {
            Text("Best sellers", bundle: .module)
                .font(Font(FontName.dmSansBold, size: 32))
                .foregroundStyle(Color.neutral2)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onAllCreatorsTapped) {
                Image(systemName: "arrow.right")
                    .foregroundStyle(.gray)
            }
            .disabled(isLoading)
            .accessibilityLabel(String(localized: "View all best sellers", bundle: .module))
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
        .redacted(reason: isLoading ? .placeholder : [])
    }
}

private struct BestSellersSection: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let creators: IdentifiedArrayOf<Creator>
    let isLoading: Bool

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 16) {
                Group {
                    if !isLoading {
                        ForEach(creators) { creator in
                            SellerItemView(creator: creator)
                        }
                    } else {
                        ForEach(0..<5, id: \.self) { _ in
                            SellerItemSkeletonView()
                        }
                    }
                }
                .transition(.opacity)
            }
            .padding(.horizontal, 20)
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: isLoading)
        .frame(height: 100)
        .padding(.bottom, 12)
    }
}

private struct FeaturedItemsSection: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let nfts: IdentifiedArrayOf<NFTItem>
    let isLoading: Bool
    let onNFTTapped: (NFTItem) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 0) {
                Group {
                    if !isLoading {
                        ForEach(nfts) { nft in
                            if nft.hasPlayablePreview {
                                Button { onNFTTapped(nft) } label: {
                                    FeaturedItem(nft: nft)
                                }
                                .buttonStyle(.plain)
                            } else {
                                FeaturedItem(nft: nft)
                            }
                        }
                    } else {
                        ForEach(0..<3, id: \.self) { _ in
                            FeaturedItemSkeletonView()
                        }
                    }
                }
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity)
                .containerRelativeFrame(.horizontal)
                .transition(.opacity)
            }
            .frame(maxWidth: .infinity)
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: isLoading)
    }
}

private struct HomeErrorView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(.orange)
                .font(.title2)
            
            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            
            Button(String(localized: "Retry", bundle: .module), action: onRetry)
                .buttonStyle(.bordered)
                .controlSize(.large)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .clipShape(.rect(cornerRadius: 12))
    }
}

private struct SellerItemSkeletonView: View {
    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(Color.gray.opacity(0.2))
                .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 8) {
                Rectangle()
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 80, height: 12)

                Rectangle()
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 50, height: 12)
            }
        }
    }
}

private struct FeaturedItemSkeletonView: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 24)
            .fill(Color.gray.opacity(0.2))
    }
}

// MARK: - FeaturedItem
private struct FeaturedItem: View {
    let nft: NFTItem
    
    var body: some View {
        ZStack {
            if let url = URL(string: nft.image) {
                RemoteImageView(url: url)
                    .clipShape(.rect(cornerRadius: 24))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityLabel("NFT image: \(nft.name)")
            } else {
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.gray.opacity(0.2))
                    .overlay {
                        Image(systemName: "photo")
                            .foregroundStyle(.gray)
                            .font(.largeTitle)
                    }
            }
            
            VStack(spacing: 0) {
                itemInfoView
                Spacer()
                if nft.hasPlayablePreview { playButton }
                Spacer()
            }
        }
    }

    private var itemInfoView: some View {
        RoundedRectangle(cornerRadius: 16)
            .foregroundStyle(.white)
            .frame(height: 85)
            .overlay {
                VStack {
                    HStack {
                        Text(nft.name)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Text(nft.cryptoPrice)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.gray)
                    }

                    HStack {
                        if let url = URL(string: nft.creatorImage) {
                            RemoteImageView(url: url)
                                .aspectRatio(contentMode: .fill)
                                .clipShape(Circle())
                                .frame(width: 20, height: 20)
                        }

                        Text(nft.creator)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.gray)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Text(nft.price)
                            .font(.system(size: 12))
                            .foregroundStyle(.gray)
                    }
                }
                .padding(.horizontal, 15)
            }
            .padding(20)
    }

    private var playButton: some View {
        Circle()
            .foregroundStyle(.white)
            .frame(height: 48)
            .shadow(radius: 4)
            .overlay {
                Image(systemName: "play.fill")
                    .foregroundStyle(.gray)
                    .font(.title2)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(String(localized: "Play NFT Preview", bundle: .module))
            .accessibilityAddTraits(.isButton)
    }

}

private extension NFTItem {
    var hasPlayablePreview: Bool {
        guard let url = URL(string: videoURL) else { return false }
        return url.isFileURL || (["https", "http"].contains(url.scheme?.lowercased() ?? "") && url.host != nil)
    }
}
