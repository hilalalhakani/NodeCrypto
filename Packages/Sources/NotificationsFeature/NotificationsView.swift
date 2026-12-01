//
//  SwiftUIView.swift
//  
//
//  Created by Hilal Hakkani on 01/09/2024.
//

import SwiftUI
import APIClient
import ComposableArchitecture
import SharedModels
import StyleGuide
import SharedViews

@Reducer
public struct NotificationFeature {

    public enum ItemsState: Equatable, Sendable {
        case empty
        case failed
        case loaded
        case loading
    }

    @Dependency(\.apiClient.profile) var profileAPI
    private enum CancelID { case load }

    // MARK: - Initialization
    public init() {}

    // MARK: - State
    @ObservableState
    public struct State: Equatable, Sendable {
        public var itemsState: ItemsState = .loading
        @Shared(.creatorFollowOverrides) public var followOverrides: [String: Bool] = [:]

        public func isFollowing(_ notification: SharedModels.Notification) -> Bool {
            followOverrides[notification.creatorID] ?? notification.initiallyFollowing ?? false
        }
        public var notifications: IdentifiedArrayOf<SharedModels.Notification> = .init()
        public init() {}

        public init(itemsState: ItemsState, notifications: [SharedModels.Notification]) {
            self.itemsState = itemsState
            self.notifications  = .init(uniqueElements: notifications)
        }

    }

    public enum Action: ViewAction, Sendable {
        case notificationsResponse(Result<[SharedModels.Notification], any Error>)
        case view(View)
        case delegate(Delegate)

        @CasePathable
        public enum View: Sendable {
            case task
            case retryButtonTapped
            case homeButtonTapped
            case followButtonTapped(String)
        }

        @CasePathable
        public enum Delegate: Sendable {
            case goHome
        }
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .notificationsResponse(.success(notifications)):
                state.itemsState = notifications.isEmpty ? .empty : .loaded
                state.notifications = .init(notifications, uniquingIDsWith: { first, _ in first })
                return .none

            case .notificationsResponse(.failure):
                state.itemsState = .failed
                return .none

            case .view(.homeButtonTapped):
                return .send(.delegate(.goHome))

            case let .view(.followButtonTapped(creatorID)):
                guard let notification = state.notifications.first(where: { $0.creatorID == creatorID }) else {
                    return .none
                }
                state.$followOverrides.withLock { overrides in
                    overrides[creatorID] = !(overrides[creatorID] ?? notification.initiallyFollowing ?? false)
                }
                return .none

            case .view(.task), .view(.retryButtonTapped):
                if case .view(.task) = action, state.itemsState != .loading { return .none }
                state.itemsState = .loading
                return .run { [profileAPI] send in
                    await send(.notificationsResponse(Result { try await profileAPI.getNotifications() }))
                }
                .cancellable(id: CancelID.load, cancelInFlight: true)

            case .delegate:
                return .none
            }
        }
    }
}

@ViewAction(for: NotificationFeature.self)
public struct NotificationsView: View {

    // MARK: - Properties
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public let store: StoreOf<NotificationFeature>

    // MARK: - Initialization
    public init(store: StoreOf<NotificationFeature>) {
        self.store = store
    }

    // MARK: - Body
    public var body: some View {
        VStack(alignment: .leading) {
            Text("Notifications", bundle: .module)
                .foregroundStyle(Color.neutral2)
                .font(.custom(FontName.poppinsBold.rawValue, size: 24))
                .padding(.horizontal, 16)
            Group {
                switch store.itemsState {
                case .loading:
                    ProgressView()
                case .loaded:
                    notificationsList
                case .empty:
                    emptyView
                case .failed:
                    VStack {
                        Text("Could not load notifications", bundle: .module)
                        Button { send(.retryButtonTapped) } label: {
                            Text("Retry", bundle: .module)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(reduceMotion ? nil : .easeInOut, value: store.itemsState)
        }
        .task { await send(.task).finish() }
    }

    // MARK: - View Components
    var emptyView: some View {
        VStack {
            Image("EmptyNotifications", bundle: .module)
            Text("No recents", bundle: .module)
                .foregroundStyle(Color.neutral2)
                .font(.custom(FontName.dmSansBold.rawValue, size: 40))
            Button { send(.homeButtonTapped) } label: {
                Text("Get Home", bundle: .module)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(Color.neutral8)
            .font(.custom(FontName.dmSansBold.rawValue, size: 16))
            .tint(Color.neutral1)
            .clipShape(.capsule)
        }
    }

    var notificationsList: some View {
        ScrollView {
            LazyVStack(spacing: 20) {
                ForEach(store.notifications) { notification in
                    HStack(spacing: 12) {
                        Circle()
                            .foregroundStyle(Color.primary1)
                            .frame(width: 8, height: 8)

                        Group {
                            if let url = URL(string: notification.senderImageURLString) {
                                RemoteImageView(url: url)
                            } else {
                                Image(systemName: "person.crop.circle")
                            }
                        }
                        .clipShape(.circle)
                        .frame(width: 42, height: 42)

                        VStack(alignment: .leading) {
                            HStack {
                                Text(notification.senderName)
                                    .foregroundStyle(Color.neutral2)
                                    .font(.custom(FontName.poppinsBold.rawValue, size: 14))
                                    .lineLimit(1)
                                Text("followed you", bundle: .module)
                                    .foregroundStyle(Color.neutral4)
                                    .font(.custom(FontName.poppinsBold.rawValue, size: 14))
                                    .layoutPriority(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Text(notification.date)
                                .foregroundStyle(Color.neutral4)
                                .font(.custom(FontName.poppinsRegular.rawValue, size: 12))
                        }
                        Button {
                            send(.followButtonTapped(notification.creatorID))
                        } label: {
                            Text(store.state.isFollowing(notification) ? "Unfollow" : "Follow", bundle: .module)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 16)
                        }
                        .foregroundStyle(Color.neutral2)
                        .font(.custom(FontName.dmSansBold.rawValue, size: 12))
                        .tint(.clear)
                        .overlay(
                            RoundedRectangle(cornerRadius: 90, style: .circular)
                                .inset(by: 1)
                                .stroke(Color.neutral6)
                        )
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Preview
#Preview {
    NotificationsView(
        store: .init(initialState: .init(), reducer: { NotificationFeature() })
    )
}
