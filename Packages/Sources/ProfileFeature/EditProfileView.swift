import APIClient
import ComposableArchitecture
import Foundation
import SharedModels
import SharedViews
import StyleGuide
import SwiftUI
import TCAHelpers

@Reducer
public struct EditProfileFeature: Sendable {
    @Dependency(\.apiClient.imageUploader) var imageUploader

    public init() {}

    @ObservableState
    public struct State: Equatable, Sendable {
        public var user: User
        public var isProfileSubmitted = false
        public var userImageData: Data?
        public var userImage: Image?
        public var imagePicker = ImagesPicker.State()
        public var isDisabled = false
        @Presents public var alert: AlertState<Action.Alert>?

        public init(user: User) {
            self.user = user
        }

        mutating func finishSaving() {
            user.fullName = user.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
            user.email = user.email.trimmingCharacters(in: .whitespacesAndNewlines)
            user.profileDescription = user.profileDescription.trimmingCharacters(in: .whitespacesAndNewlines)
            isProfileSubmitted = true
        }
    }

    public enum Action: TCAFeatureAction, Sendable {
        case view(View)
        case `internal`(Internal)
        case delegate(Delegate)

        @CasePathable
        public enum View: Sendable, Equatable {
            case submitButtonTapped
            case removeImageButtonTapped
        }

        @CasePathable
        public enum Internal: Sendable {
            case imageUploadResponse(Result<String, Error>)
            case didUpdateName(String)
            case didUpdateBio(String)
            case didUpdateEmail(String)
            case didUpdateTwitter(String)
            case didUpdateInstagram(String)
            case imagePicker(ImagesPicker.Action)
            case alert(PresentationAction<Alert>)
        }

        @CasePathable
        public enum Delegate: Sendable, Equatable {
            case saved(User)
        }

        @CasePathable
        public enum Alert: Equatable, Sendable {
            case confirmRemoveImage
            case dismissAlert
        }
    }

    public var body: some ReducerOf<Self> {
        Scope(state: \.imagePicker, action: \.internal.imagePicker) { ImagesPicker() }

        Reduce { state, action in
            switch action {
            case .view(.submitButtonTapped):
                guard !state.isDisabled, !state.imagePicker.isLoading else { return .none }
                guard let data = state.userImageData else {
                    state.finishSaving()
                    return .send(.delegate(.saved(state.user)))
                }
                state.isDisabled = true
                state.isProfileSubmitted = false
                return .run { [imageUploader] send in
                    let result = await Result { try await imageUploader.uploadImage(data) }
                    try Task.checkCancellation()
                    await send(.internal(.imageUploadResponse(result)))
                }

            case let .internal(.imageUploadResponse(.success(url))):
                state.isDisabled = false
                state.user.profileImage = url
                state.userImage = nil
                state.userImageData = nil
                state.finishSaving()
                return .send(.delegate(.saved(state.user)))

            case let .internal(.imageUploadResponse(.failure(error))):
                state.isDisabled = false
                state.alert = AlertState {
                    TextState("Couldn’t save image", bundle: .module)
                } actions: {
                    ButtonState(action: .dismissAlert) { TextState("OK") }
                } message: {
                    TextState(verbatim: error.localizedDescription)
                }
                return .none

            case .view(.removeImageButtonTapped):
                guard !state.imagePicker.isLoading else { return .none }
                state.alert = AlertState {
                    TextState("Remove Profile Image", bundle: .module)
                } actions: {
                    ButtonState(role: .destructive, action: .confirmRemoveImage) {
                        TextState("Remove", bundle: .module)
                    }
                    ButtonState(role: .cancel, action: .dismissAlert) {
                        TextState("Cancel", bundle: .module)
                    }
                } message: {
                    TextState("Are you sure you want to remove your profile image?", bundle: .module)
                }
                return .none

            case .internal(.alert(.presented(.confirmRemoveImage))):
                state.userImage = nil
                state.userImageData = nil
                state.imagePicker = .init()
                state.user.profileImage = ""
                state.isProfileSubmitted = false
                return .none

            case let .internal(.didUpdateName(value)):
                state.user.fullName = value
            case let .internal(.didUpdateBio(value)):
                state.user.profileDescription = value
            case let .internal(.didUpdateEmail(value)):
                state.user.email = value
            case let .internal(.didUpdateTwitter(value)):
                state.user.twitterHandle = value.isEmpty ? nil : value
            case let .internal(.didUpdateInstagram(value)):
                state.user.instagramHandle = value.isEmpty ? nil : value
            case let .internal(.imagePicker(.delegate(.loadSingleImage(image, data)))):
                state.userImage = data == nil ? nil : image
                state.userImageData = image == nil ? nil : data
            case .internal(.imagePicker), .internal(.alert), .delegate:
                return .none
            }
            state.isProfileSubmitted = false
            return .none
        }
        .ifLet(\.$alert, action: \.internal.alert)
    }
}

public struct EditProfileView: View {
    @Bindable var store: StoreOf<EditProfileFeature>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var focusedField: FocusedField?

    enum FocusedField {
        case name, bio, email, twitter, instagram
    }

    public init(store: StoreOf<EditProfileFeature>) {
        self.store = store
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            profileHeader

            BottomSheetBackground(cornerRadius: 24) {
                VStack(alignment: .leading, spacing: 32) {
                    HStack(alignment: .top) {
                        userImage
                        userImageWarningLabelAndButton
                    }
                    fields
                }
                .padding(20)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle(Text("Edit Profile", bundle: .module))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar { toolbarContent }
        .alert(
            $store.scope(
                state: \.alert,
                action: \.internal.alert
            )
        )
        .disabled(store.isDisabled)
        .overlay {
            if store.isDisabled {
                ProgressView()
            }
        }
    }

    @ViewBuilder
    private var fields: some View {
        ProfileTextField(
            title: "DISPLAY NAME",
            text: $store.user.fullName.sending(\.internal.didUpdateName)
        )
        .focused($focusedField, equals: .name)
        .id(FocusedField.name)
#if os(iOS)
        .textInputAutocapitalization(.words)
#endif

        ProfileTextField(
            title: "BIO",
            text: $store.user.profileDescription.sending(\.internal.didUpdateBio),
            textFieldHeight: 72
        )
        .focused($focusedField, equals: .bio)
        .id(FocusedField.bio)
#if os(iOS)
        .textInputAutocapitalization(.sentences)
#endif

        ProfileTextField(
            title: "EMAIL",
            text: $store.user.email.sending(\.internal.didUpdateEmail)
        )
        .focused($focusedField, equals: .email)
        .id(FocusedField.email)
#if os(iOS)
        .keyboardType(.emailAddress)
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
#endif

        ProfileTextField(
            title: "INSTAGRAM",
            text: Binding(
                get: { store.user.instagramHandle ?? "" },
                set: { store.send(.internal(.didUpdateInstagram($0))) }
            ),
            overlayImageName: "instagram"
        )
        .focused($focusedField, equals: .instagram)
        .id(FocusedField.instagram)

        ProfileTextField(
            title: "Twitter",
            text: Binding(
                get: { store.user.twitterHandle ?? "" },
                set: { store.send(.internal(.didUpdateTwitter($0))) }
            ),
            overlayImageName: "twitter"
        )
        .focused($focusedField, equals: .twitter)
        .id(FocusedField.twitter)
    }

    @ViewBuilder var userImageWarningLabelAndButton: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("We recommend an image of at least 800x800px.", bundle: .module)
                .foregroundStyle(Color.neutral4)
                .font(.custom(FontName.poppinsRegular.rawValue, size: 14))
            Button(
                action: { store.send(.view(.removeImageButtonTapped)) },
                label: {
                    Text("Remove", bundle: .module)
                        .foregroundStyle(Color.neutral2)
                        .font(.custom(FontName.dmSansBold.rawValue, size: 14))
                        .padding(.vertical, 8)
                        .padding(.horizontal, 16)
                        .overlay {
                            Capsule()
                                .stroke(Color.neutral5, lineWidth: 2)
                        }
                }
            )
            .clipShape(.capsule(style: .circular))
            .disabled(store.imagePicker.isLoading || (store.user.profileImage.isEmpty && store.userImageData == nil))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder var profileHeader: some View {
        HStack(spacing: 14) {
            Image(systemName: "checkmark")
                .foregroundStyle(Color.primary4)
                .frame(width: 10, height: 10)

            Text("Saved", bundle: .module)
                .foregroundStyle(Color.neutral3)
                .font(.custom(FontName.poppinsRegular.rawValue, size: 12))
        }
        .opacity(store.isProfileSubmitted ? 1 : 0)
        .animation(reduceMotion ? nil : .easeIn, value: store.isProfileSubmitted)
        .padding(.horizontal, 30)
    }

    @ViewBuilder
    private var userImage: some View {
        ImagePickerView(
            store: store.scope(
                state: \.imagePicker,
                action: \.internal.imagePicker
            ),
            label: { [userImage = store.userImage, profileImageURL = store.user.profileImage] in
                Group {
                    switch userImage {
                        case .none:
                            if !profileImageURL.isEmpty, let imageURL = URL(string: profileImageURL) {
                                SharedViews.RemoteImageView(url: imageURL)
                            }
                            else {
                                Image(systemName: "person.crop.circle.fill").resizable()
                            }
                        case .some(let image):
                            image
                                .resizable()
                    }
                }
                .scaledToFill()
                .clipShape(.circle)
                .frame(width: 92, height: 92)
            }
        )
        .accessibilityLabel(Text("Change profile photo", bundle: .module))
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button(
                action: {
                    store.send(.view(.submitButtonTapped))
                },
                label: {
                    Text("Done", bundle: .module)
                        .font(.custom(FontName.poppinsBold.rawValue, size: 12))
                        .foregroundStyle(Color.neutral8)
                        .padding(12)
                        .background(
                            Color.primary1
                                .clipShape(.capsule)
                        )
                }
            )
            .disabled(store.imagePicker.isLoading || store.isDisabled)
        }

        #if os(iOS)
        ToolbarItem(placement: .keyboard) {
            HStack {
                Button {
                    focusedField = nil
                } label: {
                    Text("Done", bundle: .module)
                }
                Spacer()
            }
        }
        #endif
    }
}

#Preview {
    NavigationStack {
        EditProfileView(
            store: .init(
                initialState: .init(user: User.mock1),
                reducer: { EditProfileFeature() }
            )
        )
    }
}
