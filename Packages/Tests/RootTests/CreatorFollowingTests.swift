import ComposableArchitecture
import Root
import SharedModels
import Testing

@MainActor
struct CreatorFollowingTests {
    @Test func togglingEitherScreenUpdatesTheOtherForTheSameCreatorID() async {
        let creator = Creator(image: "avatar", name: "Creator", price: "1 ETH", id: "creator-1")
        let note = SharedModels.Notification(
            senderName: "Older display name", senderImageURLString: "old-avatar", date: "",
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
        await store.send(.internal(.home(.view(.allCreatorsButtonTapped)))) {
            $0.home.allCreatorsState = .init(creators: [creator])
        }
        await store.send(.internal(.notifications(.view(.followButtonTapped(creator.id))))) {
            $0.notifications.$followOverrides.withLock { $0[creator.id] = false }
        }
        #expect(store.state.home.allCreatorsState?.isFollowing(creator) == false)
        await store.send(\.internal.home.internal.allCreatorsAction.presented.view, .followButtonTapped(creator)) {
            $0.notifications.$followOverrides.withLock { $0[creator.id] = true }
        }
        #expect(store.state.notifications.isFollowing(note))
    }
}
