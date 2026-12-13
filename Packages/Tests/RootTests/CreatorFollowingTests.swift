import ComposableArchitecture
import DependenciesTestSupport
import Foundation
import Root
import SharedModels
import Testing

@Suite(.dependencies { try $0.bootstrapDatabase() })
@MainActor
struct CreatorFollowingTests {
    @Test func togglingEitherScreenUpdatesTheOtherForTheSameCreatorID() async {
        let creator = Creator(image: "avatar", name: "Creator", price: "1 ETH", id: "creator-1")
        let note = SharedModels.Notification(
            senderName: "Older display name", senderImageURLString: "old-avatar", date: "", id: UUID(-1),
            senderID: creator.id, initiallyFollowing: true
        )
        let store = TestStore(initialState: {
            var state = RootFeature.State()
            state.home = .init(creators: [creator], isLoading: false)
            state.notifications = .init(itemsState: .loaded, notifications: [note])
            return state
        }()) {
            RootFeature()
        }

        #expect(store.state.notifications.isFollowing(note))
        await store.send(.home(.view(.allCreatorsButtonTapped))) {
            $0.home.destination = .allCreators(.init(creators: [creator]))
        }
        await store.send(.notifications(.view(.followButtonTapped(note.id)))) {
            $0.notifications.$followOverrides.withLock { $0[creator.id] = false }
        }
        #expect(store.state.home.destination?.allCreators?.isFollowing(creator) == false)
        await store.send(\.home.destination.allCreators.followButtonTapped, creator.id) {
            $0.notifications.$followOverrides.withLock { $0[creator.id] = true }
        }
        #expect(store.state.notifications.isFollowing(note))
    }
}
