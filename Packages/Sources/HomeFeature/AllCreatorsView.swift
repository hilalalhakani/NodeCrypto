//
//  AllCreatorsView.swift
//
//  Created by Hilal Hakkani on 03/12/2024.
//

import APIClient
import SwiftUI
import SharedModels
import ComposableArchitecture
import TCAHelpers
import StyleGuide
import SharedViews

@Reducer
public struct AllCreatorsReducer: Sendable {
    @Dependency(\.apiClient.home) var api

    // MARK: - Initialization
    public init() {}

    // MARK: - State
    @ObservableState
    public struct State: Equatable, Sendable {
        @Shared(.creatorFollowOverrides) public var followOverrides: [String: Bool] = [:]
        var creators: [Creator] = []

        public func isFollowing(_ creator: Creator) -> Bool {
            followOverrides[creator.id] ?? creator.isFollowing
        }

        var isLoading = false
        var loadFailed = false

        public init(creators: [Creator]) {
            self.creators = creators
        }
    }

    // MARK: - Action
    public enum Action: TCAFeatureAction, Sendable {
        case view(ViewAction)
        case `internal`(InternalAction)
        case delegate(DelegateAction)

        public enum ViewAction: Sendable {
            case onAppear
            case followButtonTapped(Creator)
        }

        public enum InternalAction: Sendable {
            case creatorsResponse(Result<[Creator], any Error>)
        }

        public enum DelegateAction: Sendable {}
    }

    // MARK: - Reducer
    public var body: some ReducerOf<Self> {

        NestedAction(\.view) { state, action in
            switch action {
            case .onAppear:
                guard state.creators.isEmpty else { return .none }
                state.isLoading = true
                state.loadFailed = false
                return .run { [api] send in
                    let creators = try await api.getCreators()
                    await send(.internal(.creatorsResponse(.success(creators))))
                } catch: { error, send in
                    await send(.internal(.creatorsResponse(.failure(error))))
                }

            case let .followButtonTapped(creator):
                guard let current = state.creators.first(where: { $0.id == creator.id }) else { return .none }
                state.$followOverrides.withLock { overrides in
                    overrides[current.id] = !(overrides[current.id] ?? current.isFollowing)
                }
                return .none
            }
        }

        NestedAction(\.internal) { state, action in
            switch action {
            case let .creatorsResponse(.success(items)):
                state.creators = IdentifiedArrayOf<Creator>(items, uniquingIDsWith: { first, _ in first }).elements
                state.isLoading = false
                return .none
            case .creatorsResponse(.failure):
                state.isLoading = false
                state.loadFailed = true
                return .none
            }
        }

    }
}

// MARK: - AllCreatorsView
public struct AllCreatorsView: View {
    // MARK: - Properties
    let store: StoreOf<AllCreatorsReducer>

    // MARK: - Initialization
    public init(store: StoreOf<AllCreatorsReducer>) {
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
                            store.send(.view(.followButtonTapped(creator)))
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
                    Button { store.send(.view(.onAppear)) } label: { Text("Retry", bundle: .module) }
                }
            } else if store.creators.isEmpty {
                Text("No creators yet", bundle: .module)
            }
        }
        .navigationTitle(Text("Best sellers", bundle: .module))
        .task {
            await store.send(.view(.onAppear)).finish()
        }
    }
}

// MARK: - View Components
struct CreatorCardView: View {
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
                                            .font(.custom(FontName.dmSansBold.rawValue, size: 12))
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
                    .font(.custom(FontName.poppinsBold.rawValue, size: 14))
                    .foregroundStyle(Color.neutral2)
                    .lineLimit(1)

                Text(creator.price)
                    .font(.custom(FontName.poppinsRegular.rawValue, size: 12))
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
            .font(.custom(FontName.dmSansBold.rawValue, size: 12))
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
