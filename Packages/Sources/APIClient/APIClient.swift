import Dependencies
import SharedModels

public struct APIClient: Sendable {
    public var connectWallet: ConnectWallet
    public var profile: Profile
    public var home: Home
    public var imageUploader: ImageUploader
    public var create: Create

    public init(
        connectWallet: ConnectWallet,
        profile: Profile,
        home: Home,
        imageUploader: ImageUploader,
        create: Create = .init()
    ) {
        self.connectWallet = connectWallet
        self.profile = profile
        self.home = home
        self.imageUploader = imageUploader
        self.create = create
    }
}

extension APIClient: TestDependencyKey {
    public static var testValue: Self {
        Self(connectWallet: .init(), profile: .init(), home: .init(), imageUploader: .init())
    }

    public static var previewValue: Self {
        Self(
            connectWallet: .init(connectWallet: { _ in throw ConnectWallet.Error.accountNotFound }),
            profile: .init(
                getSavedNFT: { [.mockImage] },
                getUserInfo: { [.mockItems] },
                getCreatedNFT: { [.mockImage] },
                getLikedNFT: { [.mockImage] },
                getNotifications: { [.mock1, .mock2] }
            ),
            home: .init(getCreators: { [.mock1, .mock2] }, getNFTs: { [.mock1] }),
            imageUploader: .init(uploadImage: { _ in "app://art/Collection3" }),
            create: .init(createListing: { _, _ in })
        )
    }
}

public extension DependencyValues {
    var apiClient: APIClient {
        get { self[APIClient.self] }
        set { self[APIClient.self] = newValue }
    }
}
