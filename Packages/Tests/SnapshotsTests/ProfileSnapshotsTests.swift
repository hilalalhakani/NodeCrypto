#if os(iOS)
import ComposableArchitecture
import ProfileFeature
import Root
import SharedModels
import SwiftUI
import Testing

extension DatabaseSnapshots {
    @Suite
    @MainActor
    struct ProfileSnapshotsTests {
        @Test func loadingProfile() {
            let profile = Profile.State()
            profile.$user = Shared(value: .mock1)
            assertScreenSnapshot(NavigationStack { ProfileView(store: .snapshot(profile)) })
        }

        @Test(arguments: ScreenLanguage.allCases)
        func onSale(_ language: ScreenLanguage) {
            let state = loadedProfile(section: .onSale)

            assertScreenSnapshot(
                NavigationStack { ProfileView(store: .snapshot(state)) },
                language: language
            )
        }

        @Test func aboutMe() {
            let state = loadedProfile(section: .aboutMe)

            assertScreenSnapshot(NavigationStack { ProfileView(store: .snapshot(state)) })
        }

        @Test func noCreatedItems() {
            let state = loadedProfile(section: .created)

            assertScreenSnapshot(NavigationStack { ProfileView(store: .snapshot(state)) })
        }

        @Test func profileActionsMenu() {
            let state = RootFeature.State(menu: .profile, selectedTab: .profile)
            state.profile.$user = Shared(value: .mock1)

            assertScreenSnapshot(RootView(store: .snapshot(state)))
        }

        private func loadedProfile(section: Profile.Section) -> Profile.State {
            let state = Profile.State(
                nfts: [.mockImage, .mockVideo],
                aboutMeItems: [.mockItems, .mockCollection, .mockFollowers],
                isLoading: false,
                selectedSection: section
            )
            state.$user = Shared(value: .mock1)
            return state
        }
    }
}
#endif
