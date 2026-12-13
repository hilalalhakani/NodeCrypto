import APIClient
import AuthenticationClient
import ComposableArchitecture
import SharedModels
import SharedViews
import StyleGuide
import SwiftUI

@Reducer
public struct Profile: Sendable {
    @Dependency(\.apiClient) private var apiClient
    @Dependency(\.openURL) private var openURL

    private enum CancelID { case cover, load }

    public init() {}

    public enum Section: String, CaseIterable, Sendable {
        case onSale = "On sale"
        case created = "Created"
        case aboutMe = "About me"
        case liked = "Liked"
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        @Presents public var alert: AlertState<Never>?
        @Presents public var editProfile: EditProfileFeature.State?
        @Shared(.user) public var user: User?
        public var aboutMeItems: IdentifiedArrayOf<AboutMeItem> = []
        public var coverPicker = ImagesPicker.State()
        public var createdNfts: IdentifiedArrayOf<NFT> = []
        public var isLoading = true
        public var likedNfts: IdentifiedArrayOf<NFT> = []
        public var loadFailed = false
        public var nfts: IdentifiedArrayOf<NFT> = []
        public var refreshID = 0
        public var selectedSection: Section = .onSale

        public init() {}

        public init(nfts: [NFT], aboutMeItems: [AboutMeItem], isLoading: Bool, selectedSection: Section) {
            self.isLoading = isLoading
            self.nfts = .init(nfts, uniquingIDsWith: { first, _ in first })
            self.aboutMeItems = .init(aboutMeItems, uniquingIDsWith: { first, _ in first })
            self.selectedSection = selectedSection
        }

        func saveUser(_ updated: User?) -> Bool {
            let previous = user
            $user.withLock { $0 = updated }
            guard $user.saveError != nil else { return true }
            $user.withLock { $0 = previous }
            return false
        }
    }

    public struct Content: Sendable {
        var saved: [NFT]?
        var liked: [NFT]?
        var created: [NFT]?
        var about: [AboutMeItem]?
    }

    public enum Action: ViewAction, Sendable {
        case alert(PresentationAction<Never>)
        case contentLoaded(Content)
        case coverPicker(ImagesPicker.Action)
        case coverSaved(userID: String, Result<String, any Error>)
        case delegate(Delegate)
        case editButtonTapped
        case editProfile(PresentationAction<EditProfileFeature.Action>)
        case listingCreated
        case view(View)

        @CasePathable
        public enum View: Sendable {
            case menuButtonPressed
            case removeCoverButtonTapped
            case retryButtonTapped
            case sectionSelected(Section)
            case signOutButtonTapped
            case socialButtonTapped(SocialAccount)
            case task
        }

        @CasePathable
        public enum Delegate: Sendable {
            case closeMenu
            case menuButtonPressed
            case signedOut
        }
    }

    public var body: some ReducerOf<Self> {
        CombineReducers {
            Scope(\.coverPicker, action: \.coverPicker) { ImagesPicker() }

            Reduce { state, action in
                switch action {
                case .view(.task), .view(.retryButtonTapped):
                    state.isLoading = state.nfts.isEmpty
                    state.loadFailed = false
                    return .run { [profile = apiClient.profile] send in
                        async let saved = try? profile.getSavedNFT()
                        async let liked = try? profile.getLikedNFT()
                        async let created = try? profile.getCreatedNFT()
                        async let about = try? profile.getUserInfo()
                        let content = await Content(saved: saved, liked: liked, created: created, about: about)
                        try Task.checkCancellation()
                        await send(.contentLoaded(content))
                    }
                    .cancellable(id: CancelID.load, cancelInFlight: true)

                case let .contentLoaded(content):
                    state.isLoading = false
                    state.loadFailed = content.saved == nil || content.liked == nil
                        || content.created == nil || content.about == nil
                    if let items = content.saved { state.nfts = .init(items, uniquingIDsWith: { first, _ in first }) }
                    if let items = content.liked { state.likedNfts = .init(items, uniquingIDsWith: { first, _ in first }) }
                    if let items = content.created { state.createdNfts = .init(items, uniquingIDsWith: { first, _ in first }) }
                    if let items = content.about { state.aboutMeItems = .init(items, uniquingIDsWith: { first, _ in first }) }
                    return .none

                case let .view(.sectionSelected(section)):
                    state.selectedSection = section
                    return .none

                case .view(.signOutButtonTapped):
                    guard state.saveUser(nil) else {
                        state.alert = .signOutFailed
                        return .send(.delegate(.closeMenu))
                    }
                    return .merge(
                        .cancel(id: CancelID.cover),
                        .cancel(id: CancelID.load),
                        .send(.delegate(.signedOut))
                    )

                case let .view(.socialButtonTapped(account)):
                    guard let url = Self.socialURL(account, user: state.user) else { return .none }
                    return .run { _ in await openURL(url) }

                case .view(.menuButtonPressed):
                    return .send(.delegate(.menuButtonPressed))

                case .editButtonTapped:
                    guard let user = state.user, state.editProfile == nil else { return .none }
                    state.editProfile = .init(user: user)
                    return .none

                case .listingCreated:
                    state.selectedSection = .created
                    state.refreshID += 1
                    return .none

                case let .editProfile(.presented(.delegate(.saveRequested(user)))):
                    guard var current = state.user, current.id == user.id else {
                        state.editProfile = nil
                        return .none
                    }
                    current.fullName = user.fullName
                    current.email = user.email
                    current.profileDescription = user.profileDescription
                    current.profileImage = user.profileImage
                    current.twitterHandle = user.twitterHandle
                    current.instagramHandle = user.instagramHandle
                    if state.saveUser(current) {
                        state.editProfile?.isProfileSubmitted = true
                    } else {
                        state.editProfile?.isProfileSubmitted = false
                        state.editProfile?.alert = .profileSaveFailed
                    }
                    return .none

                case let .coverPicker(.delegate(.singlePhotoLoaded(_, data))):
                    guard let data, !data.isEmpty, let userID = state.user?.id else { return .none }
                    return .merge(
                        .send(.delegate(.closeMenu)),
                        .run { [uploader = apiClient.imageUploader] send in
                            let result = await Result { try await uploader.uploadImage(data) }
                            try Task.checkCancellation()
                            await send(.coverSaved(userID: userID, result))
                        }
                        .cancellable(id: CancelID.cover, cancelInFlight: true)
                    )

                case let .coverSaved(userID, .success(url)):
                    guard var user = state.user, user.id == userID else { return .none }
                    user.coverImage = url
                    if !state.saveUser(user) { state.alert = .profileSaveFailed }
                    return .none

                case let .coverSaved(userID, .failure(error)):
                    guard state.user?.id == userID else { return .none }
                    state.alert = AlertState {
                        TextState("Couldn’t save cover", bundle: .module)
                    } message: {
                        TextState(verbatim: error.localizedDescription)
                    }
                    return .none

                case .view(.removeCoverButtonTapped):
                    guard !state.coverPicker.isLoading, var user = state.user else { return .none }
                    user.coverImage = nil
                    if !state.saveUser(user) { state.alert = .profileSaveFailed }
                    return .merge(.cancel(id: CancelID.cover), .send(.delegate(.closeMenu)))

                case .editProfile, .coverPicker, .alert, .delegate:
                    return .none
                }
            }
        }
        .ifLet(\.$editProfile, action: \.editProfile) { EditProfileFeature() }
        .ifLet(\.$alert, action: \.alert)
    }

    static func socialURL(_ account: SocialAccount, user: User?) -> URL? {
        let base: String
        let handle: String?
        switch account {
        case .twitter: (base, handle) = ("https://x.com", user?.twitterHandle)
        case .instagram: (base, handle) = ("https://www.instagram.com", user?.instagramHandle)
        case .facebook: (base, handle) = ("https://www.facebook.com", nil)
        }
        guard let url = URL(string: base) else { return nil }
        guard let handle, !handle.isEmpty else { return url }
        let name = handle.trimmingCharacters(in: CharacterSet(charactersIn: "@"))
        guard !name.isEmpty, name != ".", name != "..",
              name.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "_" || $0 == "." }) else { return url }
        return url.appendingPathComponent(name)
    }
}

extension AlertState {
    static var profileSaveFailed: Self {
        Self { TextState("Couldn’t save profile. Try again.", bundle: .module) }
    }
}

extension AlertState where Action == Never {
    static var signOutFailed: Self {
        Self { TextState("Couldn’t sign out. Try again.", bundle: .module) }
    }
}

// MARK: - ProfileView
@ViewAction(for: Profile.self)
public struct ProfileView: View {
    // MARK: - Properties
    @Bindable public var store: StoreOf<Profile>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var user: User? { store.user }
    let gridLayout: [GridItem] = [
        GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)
    ]

    // MARK: - Initialization
    public init(store: StoreOf<Profile>) {
        self.store = store
    }

    // MARK: - Body
    public var body: some View {
        ZStack {
            if let cover = user?.coverImage, let url = URL(string: cover) {
                SharedViews.RemoteImageView(url: url)
                    .ignoresSafeArea()
            } else {
                Image("profileBackground", bundle: .module)
                    .resizable()
                    .ignoresSafeArea()
            }

            VStack(spacing: 5) {
                profileImageView
                profileDetailsView
                socialButtonsView
                Spacer().frame(height: 24)
                if store.loadFailed {
                    Button {
                        send(.retryButtonTapped)
                    } label: {
                        Text("Couldn’t load all items. Retry", bundle: .module)
                    }
                }
                selectedView
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

            ExpandingMenuButton(
                selection: $store.selectedSection.sending(\.view.sectionSelected),
                options: Profile.Section.allCases,
                bundle: .module
            ) { LocalizedStringKey($0.rawValue) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: store.refreshID) {
            await send(.task).finish()
        }
        .alert($store.scope(state: \.alert, action: \.alert))
        .toolbar { toolbarContent }
        .navigationDestination(item: $store.scope(state: \.editProfile, action: \.editProfile)) { store in
            EditProfileView(store: store)
                #if os(iOS)
                .toolbar(.hidden, for: .tabBar)
                #endif
        }
    }

    // MARK: - View Components
    @ViewBuilder
    private var profileImageView: some View {
        Group {
            if let profileImage = user?.profileImage, !profileImage.isEmpty, let url = URL(string: profileImage) {
                SharedViews.RemoteImageView(url: url)
            } else {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 100, height: 100)
        .clipShape(.circle)
    }

    @ViewBuilder
    private var profileDetailsView: some View {
        if let user {
            VStack(spacing: 12) {
                Text(user.fullName)
                    .foregroundStyle(Color.neutral2)
                    .font(Font(.poppinsBold, size: 24))

                HStack(spacing: 12) {
                    Text(user.email)
                        .foregroundStyle(Color.primary1)
                        .font(Font(.poppinsRegular, size: 14))

                    walletAddressView
                }

                Text(user.profileDescription)
                    .font(Font(.poppinsRegular, size: 12))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.neutral4)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
            }
        }
    }

    @ViewBuilder
    private var walletAddressView: some View {
        if let walletAddress = user?.walletAddress {
            Text(walletAddress)
                .font(Font(.poppinsRegular, size: 14))
                .padding(5)
                .frame(width: 100)
                .lineLimit(1)
                .truncationMode(.middle)
                .background(
                    Rectangle()
                        .foregroundStyle(Color.neutral6)
                        .clipShape(Capsule())
                )
        }
    }

    @ViewBuilder
    private var socialButtonsView: some View {
        HStack(spacing: 24) {
            SocialButton(
                action: { send(.socialButtonTapped(.twitter)) },
                imageResource: ImageResource(name: "twitter", bundle: .module),
                label: "Twitter"
            )
            SocialButton(
                action: { send(.socialButtonTapped(.instagram)) },
                imageResource: ImageResource(name: "instagram", bundle: .module),
                label: "Instagram"
            )
            SocialButton(
                action: { send(.socialButtonTapped(.facebook)) },
                imageResource: ImageResource(name: "facebook", bundle: .module),
                label: "Facebook"
            )
        }
    }

    @ViewBuilder
    private var selectedView: some View {
        Group {
            switch store.selectedSection {
            case .onSale:
                onSaleView
            case .aboutMe:
                aboutMeView
            case .created:
                nftList(store.createdNfts)
            case .liked:
                nftList(store.likedNfts)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: store.selectedSection)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: store.isLoading)
    }

    @ViewBuilder
    private func nftList(_ items: IdentifiedArrayOf<NFT>) -> some View {
        ScrollView {
            LazyVStack(spacing: 20) {
                ForEach(items) { nft in NFTItemView(nft: nft) }
            }
        }
        .transition(.opacity)
    }

    @ViewBuilder
    private var aboutMeView: some View {
        let aboutMeColors: [Color] = [.primary4, .primary2, .primary1, .secondary1]

        ScrollView {
            LazyVGrid(columns: gridLayout) {
                ForEach(Array(store.aboutMeItems.enumerated()), id: \.element.id) {
                    index,
                    aboutMeItem in
                    AboutMeItemView(
                        color: aboutMeColors[index % aboutMeColors.count],
                        iconName: aboutMeItem.iconName,
                        title: aboutMeItem.title,
                        count: aboutMeItem.count
                    )
                }
            }
        }
        .transition(.opacity)
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                send(.menuButtonPressed, animation: reduceMotion ? nil : .easeIn(duration: 0.3))
            } label: {
                Label {
                    Text("Profile actions", bundle: .module)
                } icon: {
                    Image(systemName: "ellipsis")
                }
            }
            .labelStyle(.iconOnly)
            .foregroundStyle(Color.neutral8)
            .frame(width: 44, height: 44)
        }
    }

    @ViewBuilder
    var onSaleView: some View {
        ScrollView {
            LazyVGrid(columns: gridLayout) {
                if !store.isLoading {
                    ForEach(store.nfts) { nft in
                        if let url = URL(string: nft.imageURL) {
                            SharedViews.RemoteImageView(url: url)
                                .frame(height: 168)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .circular))
                                .transition(.opacity)
                                .overlay(alignment: .topLeading) {
                                    if nft.isNew {
                                        Text("New", bundle: .module)
                                            .padding(8)
                                            .foregroundStyle(Color.neutral8)
                                            .font(Font(.dmSansBold, size: 14))
                                            .background(
                                                Color.primary4
                                            )
                                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .circular))
                                            .padding(8)
                                    }
                                }
                                .overlay(alignment: .center) {
                                    if nft.isVideo {
                                        Image("circle-button", bundle: .module)
                                    }
                                }
                        }
                    }
                }
                else {
                    ForEach(0...30, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 16, style: .circular)
                            .frame(height: 168)
                            .foregroundStyle(.black.opacity(0.1))
                            .transition(.opacity)
                    }
                }
            }
        }
        .transition(.opacity)
    }
}

// MARK: - Preview
@available(iOS 18, macOS 15, *)
#Preview(traits: .dependencies { try $0.bootstrapDatabase() }) {
    NavigationStack {
        ProfileView(store: .init(initialState: .init(), reducer: { Profile() }))
    }
}
