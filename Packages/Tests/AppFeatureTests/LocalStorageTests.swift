import APIClient
import APIClientLive
import AuthenticationClient
import ComposableArchitecture
import CustomDump
import DependenciesTestSupport
import Foundation
import SharedModels
import SQLiteData
import Testing

@Suite(.dependencies {
    $0.uuid = .incrementing
    try $0.bootstrapDatabase()
})
struct LocalStorageTests {
    @Dependency(\.defaultDatabase) private var database

    private let draft = ListingDraft(
        name: "Dawn", description: "Beirut", price: "0.5", currency: "ETH",
        royalties: "8", isFixedPrice: true, isUnlockOncePurchased: true,
        isPutOnSale: true, collectionID: "3"
    )

    private var pixel: Data {
        get throws {
            try #require(Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j9ZkAAAAASUVORK5CYII="))
        }
    }

    @Test
    func multiplePhotosRespectListingOrderAndSaleVisibility() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let api = APIClient.local(directory: directory)
        let image = try pixel
        try await api.create.createListing(draft, [image, image])
        var privateDraft = draft
        privateDraft.name = "Dusk"
        privateDraft.isPutOnSale = false
        try await api.create.createListing(privateDraft, [image])

        let reopened = APIClient.local(directory: directory)
        let catalog = try await reopened.home.getNFTs()
        let first = LocalMedia.reference(for: UUID(0))
        expectNoDifference(catalog.first?.image, first)
        expectNoDifference(catalog.first?.cryptoPrice, "0.5 ETH")
        #expect(!catalog.contains { $0.name == "Dusk" })
        let created = try await reopened.profile.getCreatedNFT()
        expectNoDifference(created.prefix(3).map(\.imageURL), [
            LocalMedia.reference(for: UUID(2)), first, LocalMedia.reference(for: UUID(1))
        ])
        #expect(created.first?.price == nil)
        let onSale = try await reopened.profile.getSavedNFT()
        expectNoDifference(onSale.prefix(2).map(\.imageURL), [first, LocalMedia.reference(for: UUID(1))])
        let counts = try await reopened.profile.getUserInfo()
        expectNoDifference(counts.prefix(2).map(\.count), ["4", "2"])
        let saved = try await database.read { db in try Listing.order(by: \.id).fetchOne(db) }
        expectNoDifference(saved?.description, "Beirut")
        expectNoDifference(saved?.royalties, "8")
        #expect(saved?.isUnlockOncePurchased == true)
        let url = try #require(URL(string: first))
        let file = try #require(LocalMedia.fileURL(for: url, in: directory))
        expectNoDifference(try Data(contentsOf: file), image)
        #expect(!FileManager.default.fileExists(atPath: directory.appending(path: "listings.json").path))
    }

    @Test(arguments: [true, false])
    func failedSaveLeavesNoRowsOrPartialFiles(rejectDatabaseWrite: Bool) async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let api = APIClient.local(directory: directory)
        let image = try pixel
        if rejectDatabaseWrite {
            try await database.write { db in
                try #sql("""
                    CREATE TRIGGER rejectImage BEFORE INSERT ON \(ListingImage.self)
                    BEGIN SELECT RAISE(ABORT, 'Image rejected'); END
                    """).execute(db)
            }
        }
        await #expect(throws: (any Error).self) {
            try await api.create.createListing(draft, [image, rejectDatabaseWrite ? image : Data()])
        }
        let count = try await database.read { db in try Listing.fetchCount(db) }
        expectNoDifference(count, 0)
        expectNoDifference(try FileManager.default.contentsOfDirectory(atPath: directory.path), [])
    }

    @Test
    func signedOutProfileCanReconnectWithoutRestoringAnActiveSession() async throws {
        @Shared(.user) var user
        var profile = User.localAccount
        profile.fullName = "Taylor"
        $user.withLock { $0 = profile }
        $user.withLock { $0 = nil }
        try await $user.load()
        #expect(user == nil)
        let api = APIClient.local(directory: .temporaryDirectory)
        let remembered = try await api.connectWallet.connectWallet(.metamask)
        expectNoDifference(remembered, profile)
        #expect(user == nil)
    }

    @Test
    func legacyImportRunsOnceAndSurvivesReopening() throws {
        struct Entry: Encodable {
            let draft: ListingDraft
            let images: [String]
        }
        struct Record: Encodable {
            let profile: User
            let isSignedIn: Bool
        }
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let session = try JSONEncoder().encode(Record(profile: .mock1, isSignedIn: false))
        let source = LegacyStorage(documents: directory, media: directory) { session }
        let path = directory.appending(path: "test.db").path
        let entries = [Entry(draft: draft, images: ["new", "second"]), Entry(draft: draft, images: ["old"])]
        try JSONEncoder().encode(entries).write(to: directory.appending(path: "listings.json"))
        try Data(#"[{"id":"abc","title":"Gallery"}]"#.utf8).write(to: directory.appending(path: "nodecrypto-collections.json"))
        try Data(#"{"artist":true}"#.utf8).write(to: directory.appending(path: "nodecrypto-following.json"))
        try withDependencies {
            try $0.bootstrapDatabase(database: DatabaseQueue(path: path), legacy: source)
        } operation: {
            @Shared(.creatorFollowOverrides) var follows
            expectNoDifference(follows, ["artist": true])
            $follows.withLock { $0["artist"] = false }
        }

        try withDependencies {
            try $0.bootstrapDatabase(database: DatabaseQueue(path: path), legacy: source)
        } operation: {
            @Dependency(\.defaultDatabase) var reopened
            @SharedReader(.creatorFollowOverrides) var follows
            @SharedReader(.user) var user
            expectNoDifference(follows, ["artist": false])
            #expect(user == nil)
            try reopened.read { db in
                expectNoDifference(try UserSession.fetchOne(db)?.profile, .mock1)
                expectNoDifference(try CollectionItem.fetchAll(db), [CollectionItem(id: "abc", title: "Gallery")])
                let images = try ListingImage.order { ($0.listingID.desc(), $0.position) }.select(\.id).fetchAll(db)
                expectNoDifference(images, ["new", "second", "old"])
            }
        }
    }

    @Test(arguments: [Data(), Data("co.pointfree.Sharing.FileStorage.stub".utf8)])
    func fileStoragePlaceholdersAndLegacySignedInUser(_ placeholder: Data) throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        for name in ["nodecrypto-following.json", "nodecrypto-collections.json"] {
            try placeholder.write(to: directory.appending(path: name))
        }
        let source = LegacyStorage(documents: directory, media: directory) {
            try JSONEncoder().encode(User.mock1)
        }
        try withDependencies {
            try $0.bootstrapDatabase(database: DatabaseQueue(), legacy: source)
        } operation: {
            @SharedReader(.user) var user
            @SharedReader(.creatorFollowOverrides) var follows
            expectNoDifference(user, .mock1)
            expectNoDifference(follows, [:])
        }
    }

    @Test
    func malformedLegacyDataRollsBackAndCanBeRetried() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = LegacyStorage(documents: directory, media: directory) { nil }
        let db = try DatabaseQueue()
        let file = directory.appending(path: "listings.json")
        try Data(#"[{"id":"abc","title":"Gallery"}]"#.utf8).write(to: directory.appending(path: "nodecrypto-collections.json"))
        try Data("invalid".utf8).write(to: file)
        var values = DependencyValues()
        #expect(throws: DecodingError.self) { try values.bootstrapDatabase(database: db, legacy: source) }
        expectNoDifference(try db.read { try CollectionItem.fetchCount($0) }, 0)
        try Data("[]".utf8).write(to: file)
        try values.bootstrapDatabase(database: db, legacy: source)
        expectNoDifference(try db.read { try CollectionItem.fetchCount($0) }, 1)
    }

    private func temporaryDirectory() throws -> URL {
        try FileManager.default.url(
            for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: .temporaryDirectory, create: true
        )
    }
}
