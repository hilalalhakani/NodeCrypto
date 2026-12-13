#if os(iOS)
import ComposableArchitecture
import NotificationsFeature
import SharedModels
import Testing

extension DatabaseSnapshots {
    @Suite
    @MainActor
    struct NotificationsSnapshotsTests {
        @Test func loadingNotifications() {
            assertScreenSnapshot(NotificationsView(store: .snapshot(.init())))
        }

        @Test func emptyNotifications() {
            assertScreenSnapshot(NotificationsView(store: .snapshot(.init(itemsState: .empty, notifications: []))))
        }

        @Test(arguments: ScreenLanguage.allCases)
        func loadedNotifications(_ language: ScreenLanguage) {
            let followedCreator = SharedModels.Notification.mock2
            let state = NotificationFeature.State(itemsState: .loaded, notifications: [.mock1, followedCreator])
            state.$followOverrides = Shared(value: [followedCreator.creatorID: true])

            assertScreenSnapshot(
                NotificationsView(store: .snapshot(state)),
                language: language
            )
        }

        @Test func notificationsLoadFailure() {
            assertScreenSnapshot(NotificationsView(store: .snapshot(.init(itemsState: .failed, notifications: []))))
        }
    }
}
#endif
