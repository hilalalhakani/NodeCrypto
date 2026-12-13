//
//  AllCreatorsView.swift
//
//  Created by Hilal Hakkani on 03/12/2024.
//

import APIClient
import SwiftUI
import SharedModels
import ComposableArchitecture
import StyleGuide
import SharedViews

@Reducer
public struct AllCreators: Sendable {
    @Dependency(\.apiClient.home) var api
    private enum CancelID { case load }

    // MARK: - Initialization
    public init() {}

    // MARK: - State
    @ObservableState
    public struct State: Equatable, Sendable {
        @Presents var alert: AlertState<Never>?
        var creators: IdentifiedArrayOf<Creator>
        @Shared(.creatorFollowOverrides) public var followOverrides
        var isLoading = false
        var loadFailed = false

        public func isFollowing(_ creator: Creator) -> Bool {
            followOverrides[creator.id] ?? creator.isFollowing
        }

        public init(creators: [Creator]) {
            self.creators = .init(creators, uniquingIDsWith: { first, _ in first })
        }
    }

    public enum Action: Sendable {
        case alert(PresentationAction<Never>)
        case creatorsResponse(Result<[Creator], any Error>)
        case followButtonTapped(Creator.ID)
        case retryButtonTapped
        case task
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .alert:
                return .none

            case .task, .retryButtonTapped:
                guard state.creators.isEmpty else { return .none }
                state.isLoading = true
                state.loadFailed = false
                return .run { [api] send in
                    await send(.creatorsResponse(Result { try await api.getCreators() }))
                }
                .cancellable(id: CancelID.load, cancelInFlight: true)

            case let .followButtonTapped(id):
                guard state.alert == nil, let current = state.creators[id: id] else { return .none }
                let previous = state.$followOverrides.withLock { overrides in
                    overrides.updateValue(!(overrides[id] ?? current.isFollowing), forKey: id)
                }
                if state.$followOverrides.saveError != nil {
                    state.$followOverrides.withLock { $0[id] = previous }
                    state.alert = .followSaveFailed
                }
                return .none

            case let .creatorsResponse(.success(items)):
                state.creators = .init(items, uniquingIDsWith: { first, _ in first })
                state.isLoading = false
                return .none

            case .creatorsResponse(.failure):
                state.isLoading = false
                state.loadFailed = true
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}

extension AlertState where Action == Never {
    static var followSaveFailed: Self {
        Self { TextState("Couldn’t save follow status. Try again.", bundle: .module) }
    }
}

// MARK: - AllCreatorsView
public struct AllCreatorsView: View {
    // MARK: - Properties
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable var store: StoreOf<AllCreators>

    // MARK: - Initialization
    public init(store: StoreOf<AllCreators>) {
        self.store = store
    }

    // MARK: - Body
    public var body: some View {
        ScrollView {
            LazyVStack(spacing: 20) {
                ForEach(Array(store.creators.enumerated()), id: \.element.id) { index, creator in
                    CreatorCardView(
                        creator: creator,
                        isFollowing: store.state.isFollowing(creator),
                        index: index,
                        onFollowTapped: {
                            store.send(.followButtonTapped(creator.id), animation: reduceMotion ? nil : .default)
                        }
                    )
                }
            }
            .padding(.horizontal, 16)
        }
        .overlay {
            if store.isLoading {
                ProgressView()
            } else if store.loadFailed {
                VStack {
                    Text("Failed to load items", bundle: .module)
                    Button { store.send(.retryButtonTapped) } label: { Text("Retry", bundle: .module) }
                }
            } else if store.creators.isEmpty {
                Text("No creators yet", bundle: .module)
            }
        }
        .alert($store.scope(\.$alert, action: \.alert))
        .navigationTitle(Text("Best sellers", bundle: .module))
        .task {
            await store.send(.task).finish()
        }
    }
}

// MARK: - View Components
private struct CreatorCardView: View {
    let creator: Creator
    let isFollowing: Bool
    let index: Int
    var onFollowTapped: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let url = URL(string: creator.image) {
                    SharedViews.RemoteImageView(url: url)
                        .clipShape(Circle())
                        .overlay(alignment: .topTrailing) {
                            if index < 3 {
                                Circle()
                                    .fill(Color.neutral2)
                                    .frame(width: 20, height: 20)
                                    .overlay {
                                        Text("\(index + 1)")
                                            .font(Font(.dmSansBold, size: 12))
                                            .foregroundStyle(Color.neutral8)
                                    }
                                    .offset(x: 4, y: -4)
                            }
                        }
                } else {
                    Circle()
                        .foregroundStyle(.gray)
                }
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 4) {
                Text(creator.name)
                    .font(Font(.poppinsBold, size: 14))
                    .foregroundStyle(Color.neutral2)
                    .lineLimit(1)

                Text(creator.price)
                    .font(Font(.poppinsRegular, size: 12))
                    .foregroundStyle(Color.neutral4)
            }

            Spacer()

            Button(action: onFollowTapped) {
                Text(isFollowing ? "Unfollow" : "Follow", bundle: .module)
            }
            .buttonStyle(.borderedProminent)
            .clipShape(.capsule)
            .frame(height: 32)
            .foregroundStyle(Color.neutral2)
            .font(Font(.dmSansBold, size: 12))
            .tint(isFollowing ? Color.neutral6 : Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: 90, style: .circular)
                    .inset(by: 1)
                    .stroke(Color.neutral6)
            )
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
    }
}
