//
//  NotificationsView.swift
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
public struct NotificationFeature: Sendable {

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
        @Presents var alert: AlertState<Never>?
        @Shared(.creatorFollowOverrides) public var followOverrides
        public var itemsState: ItemsState
        public var notifications: IdentifiedArrayOf<SharedModels.Notification>

        public func isFollowing(_ notification: SharedModels.Notification) -> Bool {
            followOverrides[notification.creatorID] ?? notification.initiallyFollowing ?? false
        }

        public init(itemsState: ItemsState = .loading, notifications: [SharedModels.Notification] = []) {
            self.itemsState = itemsState
            self.notifications = .init(notifications, uniquingIDsWith: { first, _ in first })
        }
    }

    public enum Action: ViewAction, Sendable {
        case alert(PresentationAction<Never>)
        case delegate(Delegate)
        case notificationsResponse(Result<[SharedModels.Notification], any Error>)
        case view(View)

        @CasePathable
        public enum View: Sendable {
            case followButtonTapped(SharedModels.Notification.ID)
            case homeButtonTapped
            case retryButtonTapped
            case task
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

            case let .view(.followButtonTapped(id)):
                guard state.alert == nil, let notification = state.notifications[id: id] else { return .none }
                let creatorID = notification.creatorID
                let previous = state.$followOverrides.withLock { overrides in
                    let isFollowing = overrides[creatorID] ?? notification.initiallyFollowing ?? false
                    return overrides.updateValue(!isFollowing, forKey: creatorID)
                }
                if state.$followOverrides.saveError != nil {
                    state.$followOverrides.withLock { $0[creatorID] = previous }
                    state.alert = .followSaveFailed
                }
                return .none

            case .view(.task) where state.itemsState != .loading:
                return .none

            case .view(.task), .view(.retryButtonTapped):
                state.itemsState = .loading
                return .run { [profileAPI] send in
                    await send(.notificationsResponse(Result { try await profileAPI.getNotifications() }))
                }
                .cancellable(id: CancelID.load, cancelInFlight: true)

            case .alert, .delegate:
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

@ViewAction(for: NotificationFeature.self)
public struct NotificationsView: View {

    // MARK: - Properties
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable public var store: StoreOf<NotificationFeature>

    // MARK: - Initialization
    public init(store: StoreOf<NotificationFeature>) {
        self.store = store
    }

    // MARK: - Body
    public var body: some View {
        VStack(alignment: .leading) {
            Text("Notifications", bundle: .module)
                .foregroundStyle(Color.neutral2)
                .font(Font(.poppinsBold, size: 24))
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
        .alert($store.scope(\.$alert, action: \.alert))
        .task { await send(.task).finish() }
    }

    // MARK: - View Components
    private var emptyView: some View {
        VStack {
            Image("EmptyNotifications", bundle: .module)
            Text("No recents", bundle: .module)
                .foregroundStyle(Color.neutral2)
                .font(Font(.dmSansBold, size: 40))
            Button { send(.homeButtonTapped) } label: {
                Text("Get Home", bundle: .module)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(Color.neutral8)
            .font(Font(.dmSansBold, size: 16))
            .tint(Color.neutral1)
            .clipShape(.capsule)
        }
    }

    private var notificationsList: some View {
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
                                    .font(Font(.poppinsBold, size: 14))
                                    .lineLimit(1)
                                Text("followed you", bundle: .module)
                                    .foregroundStyle(Color.neutral4)
                                    .font(Font(.poppinsBold, size: 14))
                                    .layoutPriority(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Text(notification.date)
                                .foregroundStyle(Color.neutral4)
                                .font(Font(.poppinsRegular, size: 12))
                        }
                        Button {
                            send(.followButtonTapped(notification.id), animation: reduceMotion ? nil : .default)
                        } label: {
                            Text(store.state.isFollowing(notification) ? "Unfollow" : "Follow", bundle: .module)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 16)
                        }
                        .foregroundStyle(Color.neutral2)
                        .font(Font(.dmSansBold, size: 12))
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
@available(iOS 18, macOS 15, *)
#Preview(traits: .dependencies { try $0.bootstrapDatabase() }) {
    NotificationsView(
        store: .init(initialState: .init(), reducer: { NotificationFeature() })
    )
}
