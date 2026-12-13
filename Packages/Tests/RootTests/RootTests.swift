import ComposableArchitecture
import DependenciesTestSupport
import HomeFeature
import Testing
import CustomDump
import SharedModels
import Root

@Suite(.dependencies { try $0.bootstrapDatabase() })
@MainActor
struct RootTests {
    @Test
    func selectingAnotherTabUpdatesSelection() async {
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
    func addTabOpensMenuWithoutChangingTab() async {
        let store = TestStore(initialState: RootFeature.State()) {
            RootFeature()
        }

        await store.send(.view(.tabSelected(.add))) {
            $0.menu = .create
        }
    }

    @Test
    func addButtonTogglesCreateMenuWithHapticFeedback() async {
        let feedback = LockIsolated<[HapticFeedbackStyle]>([])
        let store = TestStore(initialState: RootFeature.State()) {
            RootFeature()
        } withDependencies: {
            $0.haptics.impactOccurred = { style in feedback.withValue { $0.append(style) } }
        }

        await store.send(.view(.addButtonPressed)) {
            $0.menu = .create
        }

        await store.send(.view(.addButtonPressed)) {
            $0.menu = nil
        }
        await store.finish()
        expectNoDifference(feedback.value, [.medium, .medium])
    }

    @Test
    func singleButtonPresentsSinglePhotoPicker() async {
        let store = TestStore(initialState: RootFeature.State(menu: .create)) {
            RootFeature()
        }

        await store.send(.view(.createSingleButtonTapped)) {
            $0.create = .init(pickerMode: .single)
            $0.menu = nil
        }
    }

    @Test
    func multipleButtonPresentsMultiplePhotoPicker() async {
        let store = TestStore(initialState: RootFeature.State(menu: .create)) {
            RootFeature()
        }

        await store.send(.view(.createMultipleButtonTapped)) {
            $0.create = .init(pickerMode: .multiple)
            $0.menu = nil
        }
    }

    @Test
    func hidingCreateMenuClearsMenu() async {
        let store = TestStore(initialState: RootFeature.State(menu: .create)) {
            RootFeature()
        }

        await store.send(.view(.createMenuBackgroundTapped)) {
            $0.menu = nil
        }
    }

    @Test
    func profileMenuReplacesCreateMenu() async {
        let store = TestStore(initialState: RootFeature.State(menu: .create)) {
            RootFeature()
        }

        await store.send(\.profile.delegate.menuButtonPressed) {
            $0.menu = .profile
        }
        await store.send(\.view.createMenuBackgroundTapped)
        await store.send(\.view.addButtonPressed) {
            $0.menu = .create
        }
        await store.send(\.profile.delegate.closeMenu)
    }

    @Test(arguments: [RootFeature.Menu.create, .profile])
    func changingTabsDismissesOpenMenus(_ menu: RootFeature.Menu) async {
        let store = TestStore(initialState: RootFeature.State(menu: menu)) {
            RootFeature()
        }
        await store.send(.view(.tabSelected(.profile))) {
            $0.selectedTab = .profile
            $0.menu = nil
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
            $0.profile.selectedSection = .created
            $0.profile.refreshID = 1
        }
    }

    @Test func lateMenuTapsCannotOpenADraftAfterDismissal() async {
        let store = TestStore(initialState: RootFeature.State(menu: .create)) { RootFeature() }
        await store.send(\.view.createMenuBackgroundTapped) { $0.menu = nil }
        await store.send(\.view.createSingleButtonTapped)
        await store.send(\.view.createMultipleButtonTapped)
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
        expectNoDifference(store.state.selectedTab, .search)
    }

    @Test func editingRequiresAUserAndPoppingRestoresAddButton() async {
        let state = RootFeature.State(menu: .profile, selectedTab: .profile)
        state.profile.$user = Shared(value: nil)
        let store = TestStore(initialState: state) { RootFeature() }
        await store.send(.view(.editButtonPressed)) { $0.menu = nil }
        await store.receive(\.profile.editButtonTapped)
        #expect(store.state.showsAddButton)

        let signedIn = RootFeature.State(menu: .profile, selectedTab: .profile)
        signedIn.profile.$user = Shared(value: .mock1)
        let signedInStore = TestStore(initialState: signedIn) { RootFeature() }
        await signedInStore.send(.view(.editButtonPressed)) {
            $0.menu = nil
        }
        await signedInStore.receive(\.profile.editButtonTapped) {
            $0.profile.editProfile = .init(user: .mock1)
        }
        #expect(!signedInStore.state.showsAddButton)
        await signedInStore.send(\.view.tabSelected, .add)
        await signedInStore.send(.profile(.editProfile(.dismiss))) {
            $0.profile.editProfile = nil
        }
        #expect(signedInStore.state.showsAddButton)
    }
}
