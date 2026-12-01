@_exported import Dependencies
@_exported import SharedModels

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
    public static let testValue = Self(
        connectWallet: .init(), profile: .init(), home: .init(), imageUploader: .init()
    )
}

public extension DependencyValues {
    var apiClient: APIClient {
        get { self[APIClient.self] }
        set { self[APIClient.self] = newValue }
    }
}
