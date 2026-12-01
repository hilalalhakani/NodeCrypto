import ComposableArchitecture
import Testing
import Foundation
import SharedModels
import NotificationsFeature

@MainActor
struct NotificationsFeatureTests {
    @Test
    func test_onAppear_loadsNotifications() async {
        let notifications = [
            SharedModels.Notification(senderName: "User 1", senderImageURLString: "url1", date: "Today"),
            SharedModels.Notification(senderName: "User 2", senderImageURLString: "url2", date: "Yesterday")
        ]

        let store = TestStore(initialState: NotificationFeature.State()) {
            NotificationFeature()
        } withDependencies: {
            $0.apiClient.profile.getNotifications = { notifications }
        }

        await store.send(.view(.onAppear))
        await store.receive(\.internal.onGetNotifications.success) {
            $0.itemsState = .loaded
            $0.notifications = .init(uniqueElements: notifications)
        }
    }

    @Test
    func test_onAppear_loadsNotifications_empty() async {
        let store = TestStore(initialState: NotificationFeature.State()) {
            NotificationFeature()
        } withDependencies: {
            $0.apiClient.profile.getNotifications = { [] }
        }

        await store.send(.view(.onAppear))
        await store.receive(\.internal.onGetNotifications.success) {
            $0.itemsState = .empty
            $0.notifications = []
        }
    }

    @Test
    func test_onAppear_loadsNotifications_failure() async {
        let store = TestStore(initialState: NotificationFeature.State()) {
            NotificationFeature()
        } withDependencies: {
            $0.apiClient.profile.getNotifications = { throw URLError(.badServerResponse) }
        }

        await store.send(.view(.onAppear))
        await store.receive(\.internal.onGetNotifications.failure) {
            $0.itemsState = .failed
        }
        store.dependencies.apiClient.profile.getNotifications = { [] }
        await store.send(.view(.retryButtonTapped)) { $0.itemsState = .loading }
        await store.receive(\.internal.onGetNotifications.success) { $0.itemsState = .empty }
    }

    @Test func followToggleRequiresAnExistingSender() async {
        let note = SharedModels.Notification(senderName: "A", senderImageURLString: "", date: "")
        let store = TestStore(initialState: NotificationFeature.State(itemsState: .loaded, notifications: [note])) {
            NotificationFeature()
        }
        await store.send(.view(.followButtonTapped("missing")))
        await store.send(.view(.followButtonTapped(note.creatorID))) {
            $0.$followOverrides.withLock { $0[note.creatorID] = true }
        }
        await store.send(.view(.followButtonTapped(note.creatorID))) {
            $0.$followOverrides.withLock { $0[note.creatorID] = false }
        }
        await store.send(.view(.homeButtonTapped))
        await store.receive(\.delegate.goHome)
    }
}
