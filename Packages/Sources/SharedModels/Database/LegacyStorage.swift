import Foundation
import Security
import SQLiteData

package struct LegacyStorage: Sendable {
    package var documents: URL
    package var media: URL
    package var readSession: @Sendable () throws -> Data?

    package init(documents: URL, media: URL, readSession: @escaping @Sendable () throws -> Data?) {
        self.documents = documents
        self.media = media
        self.readSession = readSession
    }

    static let live = Self(documents: .documentsDirectory, media: LocalMedia.directory) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "Node-Crypto",
            kSecAttrAccount as String: "user",
            kSecReturnData as String: true
        ]
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
        return data
    }

    private struct Collection: Decodable {
        let id: String
        let title: String
        let imageName: String?
    }

    private struct Entry: Decodable {
        let draft: ListingDraft
        let images: [String]
    }

    private struct Session: Decodable {
        let profile: User
        let isSignedIn: Bool
    }

    func migrate(into db: Database) throws {
        let decoder = JSONDecoder()
        func read<Value: Decodable>(_ url: URL, default fallback: Value) throws -> Value {
            do {
                let data = try Data(contentsOf: url)
                guard !data.isEmpty, data != Data("co.pointfree.Sharing.FileStorage.stub".utf8) else { return fallback }
                return try decoder.decode(Value.self, from: data)
            } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
                return fallback
            }
        }

        let collections: [Collection] = try read(documents.appending(path: "nodecrypto-collections.json"), default: [])
        for (position, collection) in collections.enumerated() {
            try CollectionItem.insert {
                CollectionItem(id: collection.id, title: collection.title, imageName: collection.imageName, position: position)
            }.execute(db)
        }
        let follows: [String: Bool] = try read(documents.appending(path: "nodecrypto-following.json"), default: [:])
        for (id, isFollowing) in follows {
            try CreatorFollow.insert { CreatorFollow(id: id, isFollowing: isFollowing) }.execute(db)
        }
        let listings: [Entry] = try read(media.appending(path: "listings.json"), default: [])
        for entry in listings.reversed() {
            try Listing.save(entry.draft, images: entry.images, in: db)
        }
        if let data = try readSession(), !data.isEmpty {
            let session: Session
            if let record = try? decoder.decode(Session.self, from: data) {
                session = record
            } else {
                session = try Session(profile: decoder.decode(User.self, from: data), isSignedIn: true)
            }
            try UserSession.insert {
                UserSession(profile: session.profile, isSignedIn: session.isSignedIn)
            }.execute(db)
        }
    }
}
