import APIClient
import APIClientLive
import AuthenticationClient
import ComposableArchitecture
import Keychain
import Foundation
import Testing

struct LocalLibraryTests {
    let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
    let pixel = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j9ZkAAAAASUVORK5CYII=")!
    let draft = ListingDraft(
        name: "My artwork", description: "A new listing", price: "1", currency: "ETH", royalties: "10",
        isFixedPrice: true, isUnlockOncePurchased: false, isPutOnSale: true, collectionID: "my-collection"
    )

    @Test func catalogAndWalletWorkWithoutNetwork() async throws {
        let client = APIClient.local(directory: directory)
        #expect(try await client.connectWallet.connectWallet(.metamask) == .localAccount)
        #expect(try await client.connectWallet.connectWallet(.coinbase) == .localAccount)
        await #expect(throws: APIClient.ConnectWallet.Error.accountNotFound) {
            try await client.connectWallet.connectWallet(.rainbow)
        }
        let creators = try await client.home.getCreators()
        let items = try await client.home.getNFTS()
        #expect(!creators.isEmpty)
        #expect(items.allSatisfy { $0.image.hasPrefix("app://art/") })
        let urls = items.compactMap { URL(string: $0.videoURL) }.filter(\.isFileURL)
        let video = try #require(urls.first)
        #expect(FileManager.default.fileExists(atPath: video.path))
        let alerts = try await client.profile.getNotifications()
        #expect(!alerts.isEmpty)
        #expect(try await client.profile.getNotifications() == alerts)
    }

    @Test func listingAndMediaSurviveClientRecreation() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let writer = APIClient.local(directory: directory)
        let initialCreated = try await writer.profile.getCreatedNFT().count
        try await writer.create.createListing(draft, [pixel, pixel])
        let reader = APIClient.local(directory: directory)
        let created = try await reader.profile.getCreatedNFT()
        #expect(created.count == initialCreated + 2)
        let published = try await reader.profile.getSavedNFT()
        #expect(published.prefix(2).map(\.imageURL) == created.prefix(2).map(\.imageURL))
        let items = try await reader.home.getNFTS()
        let listing = try #require(items.first)
        #expect(listing.name == draft.name)
        #expect(listing.cryptoPrice == "1 ETH")
        #expect(listing.image == created[0].imageURL)
        for item in created.prefix(2) {
            let reference = try #require(URL(string: item.imageURL))
            let file = try #require(LocalMedia.fileURL(for: reference, in: directory))
            #expect(try Data(contentsOf: file) == pixel)
        }
        var privateDraft = draft
        privateDraft.isPutOnSale = false
        try await reader.create.createListing(privateDraft, [pixel])
        #expect(try await reader.home.getNFTS() == items)
        #expect(try await reader.profile.getSavedNFT() == published)
        #expect(try await reader.profile.getCreatedNFT().count == created.count + 1)
    }

    @Test func concurrentCreationsKeepBothListings() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let client = APIClient.local(directory: directory)
        var secondDraft = draft
        secondDraft.name = "Second artwork"
        let other = secondDraft
        async let first: Void = client.create.createListing(draft, [pixel])
        async let second: Void = client.create.createListing(other, [pixel])
        _ = try await (first, second)
        let names = try await client.home.getNFTS().prefix(2).map(\.name)
        #expect(Set(names) == Set([draft.name, other.name]))
    }

    @Test func invalidMediaRollsBackPartialListing() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let client = APIClient.local(directory: directory)
        let before = try await client.home.getNFTS()
        await #expect(throws: (any Error).self) {
            try await client.create.createListing(draft, [pixel, Data()])
        }
        #expect(try await client.home.getNFTS() == before)
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).isEmpty)
        await #expect(throws: (any Error).self) {
            try await client.create.createListing(draft, [])
        }
    }

    @Test func imageReferencesStayInsideTheirDirectory() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let client = APIClient.local(directory: directory)
        let image = try await client.imageUploader.uploadImage(pixel)
        let reference = try #require(URL(string: image))
        let file = try #require(LocalMedia.fileURL(for: reference, in: directory))
        #expect(try Data(contentsOf: file) == pixel)
        #expect(LocalMedia.fileURL(for: URL(filePath: "/tmp/other-image"), in: directory) == nil)
        #expect(LocalMedia.fileURL(for: URL(string: "nodecrypto-media://images/../elsewhere")!, in: directory) == nil)
    }

    @Test func damagedIndexIsNeverOverwritten() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let index = directory.appending(path: "listings.json")
        let corrupt = Data("invalid".utf8)
        try corrupt.write(to: index)
        let client = APIClient.local(directory: directory)
        await #expect(throws: (any Error).self) {
            try await client.create.createListing(draft, [pixel])
        }
        #expect(try Data(contentsOf: index) == corrupt)
    }

    @Test func followingCountsUseTheSameIdentitiesAsNotifications() async throws {
        try await withDependencies {
            $0 = DependencyValues()
            $0.defaultFileStorage = .inMemory
        } operation: {
            @Shared(.creatorFollowOverrides) var overrides: [String: Bool] = [:]
            let client = APIClient.local(directory: directory)
            let notifications = try await client.profile.getNotifications()
            let sender = try #require(notifications.first(where: { $0.initiallyFollowing == false })?.creatorID)
            let initial = try await client.profile.getUserInfo().first { $0.title == "Following" }
            #expect(initial?.count == "2")
            $overrides.withLock { $0[sender] = true }
            let updated = try await client.profile.getUserInfo().first { $0.title == "Following" }
            #expect(updated?.count == "3")
        }
    }

    @Test func signedOutProfileCanReconnectWithEditsIntact() async throws {
        let keychain = KeychainManager.test()
        try keychain.set(JSONEncoder().encode(User.localAccount), .user)
        try await withDependencies {
            $0 = DependencyValues()
            $0.keychainManager = keychain
        } operation: {
            @Shared(.user) var user
            var edited = try #require(user)
            edited.fullName = "Updated name"
            edited.twitterHandle = "myhandle"
            $user.withLock { $0 = edited }
            $user.withLock { $0 = nil }
            #expect(user == nil)
            withDependencies {
                $0 = DependencyValues()
                $0.keychainManager = keychain
            } operation: {
                @Shared(.user) var restoredSession
                #expect(restoredSession == nil)
            }

            let reconnect = try await APIClient.local(directory: directory).connectWallet.connectWallet(.metamask)
            #expect(reconnect == edited)
            $user.withLock { $0 = reconnect }
            #expect(user == edited)
        }
    }

    @Test func legacyProfilesDecodeWithoutSocialAccountsOrCover() throws {
        let old = Data(#"{"id":"1","email":"","fullName":"Name","mobileNumber":"","profileImage":"","walletAddress":"","profileDescription":""}"#.utf8)
        let user = try JSONDecoder().decode(User.self, from: old)
        #expect(user.fullName == "Name")
        #expect(user.twitterHandle == nil && user.instagramHandle == nil && user.coverImage == nil)
    }
}
