import ComposableArchitecture
import Foundation
import ProfileFeature
import SharedModels
import SwiftUI
import Testing

@MainActor
struct EditProfileFeatureTests {
    @Test func savesTextAndSocialHandlesWithoutUploading() async {
        let store = TestStore(initialState: EditProfileFeature.State(user: .mock1)) { EditProfileFeature() }

        await store.send(.view(.binding(.set(\.user.fullName, "Ada ")))) { $0.user.fullName = "Ada " }
        await store.send(.view(.binding(.set(\.user.fullName, "Ada Lovelace ")))) { $0.user.fullName = "Ada Lovelace " }
        await store.send(.view(.binding(.set(\.user.profileDescription, " Notes ")))) { $0.user.profileDescription = " Notes " }
        await store.send(.view(.binding(.set(\.user.email, " contact@example.com ")))) { $0.user.email = " contact@example.com " }
        await store.send(.view(.binding(.set(\.twitterHandle, "ada")))) { $0.user.twitterHandle = "ada" }
        await store.send(.view(.binding(.set(\.instagramHandle, "artist")))) { $0.user.instagramHandle = "artist" }
        await store.send(.view(.binding(.set(\.twitterHandle, "")))) { $0.user.twitterHandle = nil }

        await store.send(.view(.submitButtonTapped)) {
            $0.user.fullName = "Ada Lovelace"
            $0.user.email = "contact@example.com"
            $0.user.profileDescription = "Notes"
            $0.isProfileSubmitted = true
        }
        await store.receive(\.delegate.saved, store.state.user)
        await store.send(.view(.binding(.set(\.user.fullName, "Ada")))) {
            $0.user.fullName = "Ada"
            $0.isProfileSubmitted = false
        }
    }

    @Test func uploadFailurePreservesDraftAndRetryCommitsOnce() async {
        let data = Data([1, 2])
        let image = Image(systemName: "photo")
        let savedImage = "nodecrypto-avatar:///image"
        let store = TestStore(initialState: EditProfileFeature.State(user: .mock1)) {
            EditProfileFeature()
        } withDependencies: {
            $0.apiClient.imageUploader.uploadImage = { _ in throw SaveError.failed }
        }

        await store.send(.imagePicker(.delegate(.loadSingleImage(image, data)))) {
            $0.userImageData = data
            $0.userImage = image
        }

        await store.send(.view(.submitButtonTapped)) { $0.isDisabled = true }
        await store.receive(\.imageUploadResponse.failure) {
            $0.isDisabled = false
            $0.alert = AlertState {
                TextState("Couldn’t save image")
            } actions: {
                ButtonState(action: .dismissAlert) { TextState("OK") }
            } message: {
                TextState(verbatim: SaveError.failed.localizedDescription)
            }
        }
        #expect(!store.state.isProfileSubmitted)
        #expect(store.state.userImageData == data)
        await store.send(.alert(.dismiss)) { $0.alert = nil }

        store.dependencies.apiClient.imageUploader.uploadImage = { bytes in
            #expect(bytes == data)
            return savedImage
        }
        await store.send(.view(.submitButtonTapped)) { $0.isDisabled = true }
        await store.receive(\.imageUploadResponse.success, savedImage) {
            $0.user.profileImage = savedImage
            $0.userImageData = nil
            $0.userImage = nil
            $0.isDisabled = false
            $0.isProfileSubmitted = true
        }
        await store.receive(\.delegate.saved, store.state.user)
    }

    @Test func repeatedSubmitWhileSavingIsIgnored() async {
        var state = EditProfileFeature.State(user: .mock1)
        state.isDisabled = true
        state.userImageData = Data([1])
        let store = TestStore(initialState: state) { EditProfileFeature() }
        await store.send(.view(.submitButtonTapped))
    }

    @Test func waitsForImageSelectionAndRestoresSavedAvatarOnDeselection() async {
        var state = EditProfileFeature.State(user: .mock1)
        state.imagePicker.isLoading = true
        state.userImage = Image(systemName: "photo")
        state.userImageData = Data([7])
        let store = TestStore(initialState: state) { EditProfileFeature() }
        await store.send(.view(.submitButtonTapped))
        await store.send(.view(.removeImageButtonTapped))
        await store.send(.imagePicker(.selectedSinglePhoto(nil))) {
            $0.imagePicker.isLoading = false
        }
        await store.receive(\.imagePicker.delegate) {
            $0.userImage = nil
            $0.userImageData = nil
        }
        #expect(store.state.user.profileImage == User.mock1.profileImage)
    }

    @Test func removingImageOnlyAffectsDraftUntilSave() async {
        let store = TestStore(initialState: EditProfileFeature.State(user: .mock1)) { EditProfileFeature() }
        let alert = AlertState<EditProfileFeature.Action.Alert> {
            TextState("Remove Profile Image")
        } actions: {
            ButtonState(role: .destructive, action: .confirmRemoveImage) { TextState("Remove") }
            ButtonState(role: .cancel, action: .dismissAlert) { TextState("Cancel") }
        } message: {
            TextState("Are you sure you want to remove your profile image?")
        }
        await store.send(.view(.removeImageButtonTapped)) { $0.alert = alert }
        await store.send(.alert(.presented(.dismissAlert))) { $0.alert = nil }
        await store.send(.view(.removeImageButtonTapped)) { $0.alert = alert }
        await store.send(.alert(.presented(.confirmRemoveImage))) {
            $0.alert = nil
            $0.user.profileImage = ""
        }
        #expect(!store.state.isProfileSubmitted)
    }

    enum SaveError: LocalizedError {
        case failed
        var errorDescription: String? { "Disk full" }
    }
}
