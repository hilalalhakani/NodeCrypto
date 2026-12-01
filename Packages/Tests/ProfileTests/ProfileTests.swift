import ComposableArchitecture
import Foundation
import SharedModels
import Testing
@testable import ProfileFeature

@MainActor
struct ProfileFeatureReducerTests {
    @Test func loadsAllSectionsAndIgnoresDuplicateIDs() async {
        let nft = NFT.mockImage
        let about = AboutMeItem.mockItems
        let store = TestStore(initialState: ProfileFeatureReducer.State()) {
            ProfileFeatureReducer()
        } withDependencies: {
            $0.apiClient.profile.getSavedNFT = { [nft, nft] }
            $0.apiClient.profile.getUserInfo = { [about, about] }
            $0.apiClient.profile.getLikedNFT = { [nft] }
            $0.apiClient.profile.getCreatedNFT = { [nft] }
        }
        await store.send(.view(.onAppear))
        await store.receive(\.internal.contentLoaded) {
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
        let store = TestStore(initialState: ProfileFeatureReducer.State(
            nfts: [old], aboutMeItems: [], isLoading: false, selectedTitle: "On sale"
        )) {
            ProfileFeatureReducer()
        } withDependencies: {
            $0.apiClient.profile.getSavedNFT = { throw URLError(.timedOut) }
            $0.apiClient.profile.getLikedNFT = { [new] }
        }
        await store.send(.view(.onAppear))
        await store.receive(\.internal.contentLoaded) {
            $0.likedNfts = [new]
            $0.loadFailed = true
        }
        store.dependencies.apiClient.profile.getSavedNFT = { [new] }
        await store.send(.view(.onAppear)) { $0.loadFailed = false }
        await store.receive(\.internal.contentLoaded) { $0.nfts = [new] }
    }

    @Test func selectsOnlyKnownSections() async {
        let store = TestStore(initialState: ProfileFeatureReducer.State()) { ProfileFeatureReducer() }
        await store.send(.internal(.onSelectedTitleChange("about Me"))) { $0.selectedTitle = "About me" }
        await store.send(.internal(.onSelectedTitleChange("Unknown")))
    }

    @Test func staleCoverResultNeverChangesAnotherUser() async {
        let initial = ProfileFeatureReducer.State()
        initial.$user = Shared(value: .mock1)
        let store = TestStore(initialState: initial) { ProfileFeatureReducer() }
        await store.send(.internal(.coverSaved(userID: "another-user", .success("stale-image"))))
        await store.send(.internal(.coverSaved(userID: User.mock1.id, .success("current-image")))) {
            $0.$user.withLock { $0?.coverImage = "current-image" }
        }
        await store.send(.view(.removeCover)) {
            $0.$user.withLock { $0?.coverImage = nil }
        }
        await store.receive(\.delegate.closeMenu)
    }

    @Test func savingAnEditedProfilePreservesConcurrentCoverChanges() async {
        var initial = ProfileFeatureReducer.State()
        var existing = User.mock1
        existing.coverImage = "updated-cover"
        initial.$user = Shared(value: existing)
        initial.editProfile = .init(user: .mock1)
        let store = TestStore(initialState: initial) { ProfileFeatureReducer() }
        var edited = User.mock1
        edited.fullName = "Edited name"
        await store.send(.internal(.editProfile(.presented(.delegate(.saved(edited)))))) {
            $0.$user.withLock { $0?.fullName = "Edited name" }
        }
        #expect(store.state.user?.coverImage == "updated-cover")
    }

    @Test func socialLinksUseServiceHostsAndNeverTreatHandlesAsURLs() {
        var user = User.mock1
        user.twitterHandle = "@example"
        user.instagramHandle = "../wrong"
        #expect(ProfileFeatureReducer.socialURL(.twitter, user: user)?.absoluteString == "https://x.com/example")
        #expect(ProfileFeatureReducer.socialURL(.instagram, user: user)?.host == "www.instagram.com")
        #expect(ProfileFeatureReducer.socialURL(.instagram, user: user)?.path.isEmpty == true)
        #expect(ProfileFeatureReducer.socialURL(.facebook, user: nil)?.host == "www.facebook.com")
    }
}
