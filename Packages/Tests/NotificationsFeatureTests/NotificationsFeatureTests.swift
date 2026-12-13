import APIClient
import ComposableArchitecture
import DependenciesTestSupport
import Testing
import Foundation
import SharedModels
@testable import NotificationsFeature
import SQLiteData

@Suite(.dependencies { try $0.bootstrapDatabase() })
@MainActor
struct NotificationsFeatureTests {
    @Test
    func taskDeduplicatesNotificationsAndReusesLoadedItems() async {
        let notifications: [SharedModels.Notification] = [.mock1, .mock2]

        let store = TestStore(initialState: NotificationFeature.State()) {
            NotificationFeature()
        } withDependencies: {
            $0.apiClient.profile.getNotifications = { notifications + [.mock1] }
        }

        await store.send(.view(.task))
        await store.receive(\.notificationsResponse.success) {
            $0.itemsState = .loaded
            $0.notifications = .init(uniqueElements: notifications)
        }
        await store.send(\.view.task)
    }

    @Test
    func emptyResponseShowsTheEmptyState() async {
        let store = TestStore(initialState: NotificationFeature.State()) {
            NotificationFeature()
        } withDependencies: {
            $0.apiClient.profile.getNotifications = { [] }
        }

        await store.send(.view(.task))
        await store.receive(\.notificationsResponse.success) {
            $0.itemsState = .empty
        }
    }

    @Test
    func failedRequestCanRetry() async {
        let store = TestStore(initialState: NotificationFeature.State()) {
            NotificationFeature()
        } withDependencies: {
            $0.apiClient.profile.getNotifications = { throw URLError(.badServerResponse) }
        }

        await store.send(.view(.task))
        await store.receive(\.notificationsResponse.failure) {
            $0.itemsState = .failed
        }
        store.dependencies.apiClient.profile.getNotifications = { [] }
        await store.send(.view(.retryButtonTapped)) { $0.itemsState = .loading }
        await store.receive(\.notificationsResponse.success) { $0.itemsState = .empty }
    }

    @Test func followToggleRequiresAnExistingSender() async {
        let note = SharedModels.Notification.mock1
        let store = TestStore(initialState: NotificationFeature.State(itemsState: .loaded, notifications: [note])) {
            NotificationFeature()
        }
        await store.send(\.view.followButtonTapped, UUID(0))
        await store.send(\.view.followButtonTapped, note.id) {
            $0.$followOverrides.withLock { $0[note.creatorID] = true }
        }
        await store.send(\.view.followButtonTapped, note.id) {
            $0.$followOverrides.withLock { $0[note.creatorID] = false }
        }
        await store.send(.view(.homeButtonTapped))
        await store.receive(\.delegate.goHome)
    }

    @Test func failedFollowRestoresTheOriginalStatusWithoutAddingAnOverride() async throws {
        @Dependency(\.defaultDatabase) var database
        let note = SharedModels.Notification.mock1
        let store = TestStore(initialState: NotificationFeature.State(itemsState: .loaded, notifications: [note])) {
            NotificationFeature()
        }

        try await database.write { db in
            try #sql("""
                CREATE TRIGGER rejectFollow BEFORE INSERT ON \(CreatorFollow.self)
                BEGIN SELECT RAISE(ABORT, 'Unable to save'); END
                """).execute(db)
        }
        await store.send(\.view.followButtonTapped, note.id) {
            $0.$followOverrides.withLock { $0[note.creatorID] = nil }
            $0.alert = .followSaveFailed
        }
        try await store.state.$followOverrides.load()
        #expect(!store.state.isFollowing(note))
        expectNoDifference(store.state.followOverrides, [:])
        await store.send(.alert(.dismiss)) { $0.alert = nil }
    }
}
