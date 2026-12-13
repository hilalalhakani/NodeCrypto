import APIClient
import ComposableArchitecture
import CustomDump
import DependenciesTestSupport
import Foundation
@testable import ProfileFeature
import SharedModels
import SQLiteData
import Testing

@Suite(.dependencies { try $0.bootstrapDatabase() })
@MainActor
struct ProfileFeatureTests {
    @Test func loadsAllSectionsAndIgnoresDuplicateIDs() async {
        let nft = NFT.mockImage
        let about = AboutMeItem.mockItems
        let store = TestStore(initialState: Profile.State()) {
            Profile()
        } withDependencies: {
            $0.apiClient.profile.getSavedNFT = { [nft, nft] }
            $0.apiClient.profile.getUserInfo = { [about, about] }
            $0.apiClient.profile.getLikedNFT = { [nft] }
            $0.apiClient.profile.getCreatedNFT = { [nft] }
        }
        await store.send(\.view.task)
        await store.receive(\.contentLoaded) {
            $0.nfts = [nft]
            $0.aboutMeItems = [about]
            $0.likedNfts = [nft]
            $0.createdNfts = [nft]
            $0.isLoading = false
        }
    }

    @Test func partialFailurePreservesPreviouslyLoadedSectionAndCanRetry() async {
        let old = NFT.mockImage
        let new = NFT.mockVideo
        let store = TestStore(initialState: Profile.State(
            nfts: [old], aboutMeItems: [], isLoading: false, selectedSection: .onSale
        )) {
            Profile()
        } withDependencies: {
            $0.apiClient.profile.getSavedNFT = { throw URLError(.timedOut) }
            $0.apiClient.profile.getLikedNFT = { [new] }
            $0.apiClient.profile.getCreatedNFT = { [] }
            $0.apiClient.profile.getUserInfo = { [] }
        }
        await store.send(\.view.task)
        await store.receive(\.contentLoaded) {
            $0.likedNfts = [new]
            $0.loadFailed = true
        }
        store.dependencies.apiClient.profile.getSavedNFT = { [new] }
        await store.send(\.view.retryButtonTapped) { $0.loadFailed = false }
        await store.receive(\.contentLoaded) { $0.nfts = [new] }
    }

    @Test(arguments: Profile.Section.allCases)
    func selectsEachSection(_ section: Profile.Section) async {
        var state = Profile.State()
        state.selectedSection = section == .onSale ? .liked : .onSale
        let store = TestStore(initialState: state) { Profile() }

        await store.send(\.view.sectionSelected, section) { $0.selectedSection = section }
    }

    @Test func staleCoverResultNeverChangesAnotherUser() async {
        let initial = Profile.State()
        initial.$user = Shared(value: .mock1)
        let store = TestStore(initialState: initial) { Profile() }
        await store.send(.coverSaved(userID: "another-user", .success("stale-image")))
        await store.send(.coverSaved(userID: User.mock1.id, .success("current-image"))) {
            $0.$user.withLock { $0?.coverImage = "current-image" }
        }
        await store.send(\.view.removeCoverButtonTapped) {
            $0.$user.withLock { $0?.coverImage = nil }
        }
        await store.receive(\.delegate.closeMenu)
    }

    @Test func savingAnEditedProfilePreservesConcurrentCoverChanges() async {
        var initial = Profile.State()
        var existing = User.mock1
        existing.coverImage = "updated-cover"
        initial.$user = Shared(value: existing)
        initial.editProfile = .init(user: .mock1)
        let store = TestStore(initialState: initial) { Profile() }
        var edited = User.mock1
        edited.fullName = "Edited name"
        await store.send(\.editProfile.delegate.saveRequested, edited) {
            $0.$user.withLock { $0?.fullName = "Edited name" }
            $0.editProfile?.isProfileSubmitted = true
        }
        expectNoDifference(store.state.user?.coverImage, "updated-cover")
    }

    @Test func reportsSavedOnlyAfterTheProfileCanBeReloaded() async throws {
        let initial = Profile.State()
        initial.$user.withLock { $0 = .mock1 }
        let store = TestStore(initialState: initial) { Profile() }
        await store.send(\.editButtonTapped) { $0.editProfile = .init(user: .mock1) }
        await store.send(.editProfile(.presented(.view(.binding(.set(\.user.fullName, "Ada")))))) {
            $0.editProfile?.user.fullName = "Ada"
        }
        let draft = try #require(store.state.editProfile?.user)
        await store.send(\.editProfile.delegate.saveRequested, draft) {
            $0.$user.withLock { $0?.fullName = "Ada" }
            $0.editProfile?.isProfileSubmitted = true
        }
        try await store.state.$user.load()
        expectNoDifference(store.state.user?.fullName, "Ada")

        await store.send(\.editProfile.view.binding.twitterHandle, "ada") {
            $0.editProfile?.user.twitterHandle = "ada"
            $0.editProfile?.isProfileSubmitted = false
        }
    }

    @Test func failedProfileWritePreservesTheDraftAndSignOutKeepsTheSession() async throws {
        @Dependency(\.defaultDatabase) var database
        var initial = Profile.State()
        initial.$user.withLock { $0 = .mock1 }
        var draft = User.mock1
        draft.fullName = "Edited"
        initial.editProfile = .init(user: draft)
        let store = TestStore(initialState: initial) { Profile() }

        try await database.write { db in
            try #sql("""
                CREATE TRIGGER rejectProfileUpdate BEFORE UPDATE ON \(UserSession.self)
                BEGIN SELECT RAISE(ABORT, 'Unable to save'); END
                """).execute(db)
        }
        await store.send(\.editProfile.delegate.saveRequested, draft) {
            $0.$user.withLock { $0 = .mock1 }
            $0.editProfile?.alert = .profileSaveFailed
        }
        expectNoDifference(store.state.editProfile?.user, draft)
        expectNoDifference(store.state.user, .mock1)
        await store.send(\.editProfile.dismiss) { $0.editProfile = nil }
        await store.send(\.view.signOutButtonTapped) {
            $0.$user.withLock { $0 = .mock1 }
            $0.alert = .signOutFailed
        }
        await store.receive(\.delegate.closeMenu)
        try await store.state.$user.load()
        expectNoDifference(store.state.user, .mock1)
    }

    @Test func socialLinksUseServiceHostsAndNeverTreatHandlesAsURLs() {
        var user = User.mock1
        user.twitterHandle = "@example"
        user.instagramHandle = "../wrong"
        expectNoDifference(Profile.socialURL(.twitter, user: user)?.absoluteString, "https://x.com/example")
        expectNoDifference(Profile.socialURL(.instagram, user: user)?.host, "www.instagram.com")
        #expect(Profile.socialURL(.instagram, user: user)?.path.isEmpty == true)
        expectNoDifference(Profile.socialURL(.facebook, user: nil)?.host, "www.facebook.com")
    }
}
