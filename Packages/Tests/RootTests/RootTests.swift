import ComposableArchitecture
import Testing
import Root
import Foundation

@MainActor
struct RootTests {
    @Test
    func test_tabSelected() async {
        let store = TestStore(initialState: RootFeature.State()) {
            RootFeature()
        }

        await store.send(.view(.tabSelected(.search))) {
            $0.selectedTab = .search
        }

        await store.send(.view(.tabSelected(.notifications))) {
            $0.selectedTab = .notifications
        }
    }

    @Test
    func test_addTabOpensMenuWithoutChangingTab() async {
        let store = TestStore(initialState: RootFeature.State()) {
            RootFeature()
        }

        await store.send(.view(.tabSelected(.add))) {
            $0.showsWobbleMenu = true
        }
    }

    @Test
    func test_addButtonPressed_togglesWobbleMenu() async {
        let store = TestStore(initialState: RootFeature.State()) {
            RootFeature()
        }

        await store.send(.view(.addButtonPressed)) {
            $0.showsWobbleMenu = true
        }

        await store.send(.view(.addButtonPressed)) {
            $0.showsWobbleMenu = false
        }
    }

    @Test
    func test_createSingleButtonTapped() async {
        let store = TestStore(initialState: RootFeature.State(showsWobbleMenu: true)) {
            RootFeature()
        }

        await store.send(.view(.createSingleButtonTapped)) {
            $0.create = .init(pickerMode: .single)
            $0.showsWobbleMenu = false
        }
    }

    @Test
    func test_createMultipleButtonTapped() async {
        let store = TestStore(initialState: RootFeature.State(showsWobbleMenu: true)) {
            RootFeature()
        }

        await store.send(.view(.createMultipleButtonTapped)) {
            $0.create = .init(pickerMode: .multiple)
            $0.showsWobbleMenu = false
        }
    }

    @Test
    func test_hideWobbleMenu() async {
        let store = TestStore(initialState: RootFeature.State(showsWobbleMenu: true)) {
            RootFeature()
        }

        await store.send(.view(.hideWobbleMenu)) {
            $0.showsWobbleMenu = false
        }
    }

    @Test
    func test_profile_delegate_menuButtonPressed_showsProfileActionsList() async {
        let store = TestStore(initialState: RootFeature.State()) {
            RootFeature()
        }

        await store.send(.profile(.delegate(.menuButtonPressed))) {
            $0.showsProfileActionsList = true
        }
    }

    @Test func changingTabsDismissesOpenMenus() async {
        let store = TestStore(initialState: RootFeature.State(showsProfileActionsList: true, showsWobbleMenu: true)) {
            RootFeature()
        }
        await store.send(.view(.tabSelected(.profile))) {
            $0.selectedTab = .profile
            $0.showsWobbleMenu = false
            $0.showsProfileActionsList = false
        }
    }

    @Test func goHomeFromNotifications() async {
        let store = TestStore(initialState: RootFeature.State(selectedTab: .notifications)) { RootFeature() }
        await store.send(.notifications(.delegate(.goHome))) { $0.selectedTab = .home }
    }

    @Test func completedListingOpensCreatedSectionAndSchedulesReload() async {
        var state = RootFeature.State()
        state.create = .init(pickerMode: .single)
        let store = TestStore(initialState: state) { RootFeature() }
        await store.send(.create(.presented(.delegate(.listingCreated)))) {
            $0.create = nil
            $0.selectedTab = .profile
        }
        await store.receive(\.profile.listingCreated) {
            $0.profile.selectedTitle = "Created"
            $0.profile.refreshID = 1
        }
    }

    @Test func repeatedCreateEventsPreserveTheOpenDraft() async {
        var state = RootFeature.State()
        state.create = .init(pickerMode: .multiple)
        let store = TestStore(initialState: state) { RootFeature() }
        await store.send(.view(.createSingleButtonTapped))
        await store.send(.view(.createMultipleButtonTapped))
    }

    @Test func dismissingCreateKeepsPreviousTab() async {
        var state = RootFeature.State(selectedTab: .search)
        state.create = .init(pickerMode: .multiple)
        let store = TestStore(initialState: state) { RootFeature() }
        await store.send(.create(.dismiss)) { $0.create = nil }
        #expect(store.state.selectedTab == .search)
    }

    @Test func editingRequiresAUserAndPoppingRestoresAddButton() async {
        let state = RootFeature.State(showsProfileActionsList: true, selectedTab: .profile)
        state.profile.$user = Shared(value: nil)
        let store = TestStore(initialState: state) { RootFeature() }
        await store.send(.view(.editButtonPressed)) { $0.showsProfileActionsList = false }
        await store.receive(\.profile.editButtonTapped)
        #expect(store.state.showsAddButton)

        let signedIn = RootFeature.State(showsProfileActionsList: true, selectedTab: .profile)
        signedIn.profile.$user = Shared(value: .mock1)
        let signedInStore = TestStore(initialState: signedIn) { RootFeature() }
        await signedInStore.send(.view(.editButtonPressed)) {
            $0.showsProfileActionsList = false
        }
        await signedInStore.receive(\.profile.editButtonTapped) {
            $0.profile.editProfile = .init(user: .mock1)
        }
        #expect(!signedInStore.state.showsAddButton)
        await signedInStore.send(.profile(.editProfile(.dismiss))) {
            $0.profile.editProfile = nil
        }
        #expect(signedInStore.state.showsAddButton)
    }
}
