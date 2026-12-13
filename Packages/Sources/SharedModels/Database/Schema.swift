import Dependencies
import Foundation
import SQLiteData

@Table
public struct CollectionItem: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public var title: String
    public var imageName: String?
    public var position: Int

    public init(id: String, title: String, imageName: String? = nil, position: Int = 0) {
        self.id = id
        self.title = title
        self.imageName = imageName
        self.position = position
    }
}

@Table
package struct Listing: Identifiable, Sendable {
    package let id: Int64
    package var collectionID: String
    package var currency: String
    package var description: String
    package var isFixedPrice: Bool
    package var isPutOnSale: Bool
    package var isUnlockOncePurchased: Bool
    package var name: String
    package var price: String
    package var royalties: String
}

@Table
package struct ListingImage: Identifiable, Sendable {
    package let id: String
    package var listingID: Listing.ID
    package var position: Int
}

extension Listing {
    enum SaveError: Error { case incomplete, missingID }

    package static func save(_ draft: ListingDraft, images: [String], in db: Database) throws {
        guard !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !draft.collectionID.isEmpty, !images.isEmpty else { throw SaveError.incomplete }
        let listingID = try Listing.insert {
            Listing.Draft(
                collectionID: draft.collectionID,
                currency: draft.currency,
                description: draft.description,
                isFixedPrice: draft.isFixedPrice,
                isPutOnSale: draft.isPutOnSale,
                isUnlockOncePurchased: draft.isUnlockOncePurchased,
                name: draft.name,
                price: draft.price,
                royalties: draft.royalties
            )
        }
        .returning(\.id)
        .fetchOne(db)
        guard let listingID else { throw SaveError.missingID }
        let rows = images.enumerated().map {
            ListingImage(id: $0.element, listingID: listingID, position: $0.offset)
        }
        try ListingImage.insert { rows }.execute(db)
    }
}

@Table
package struct CreatorFollow: Identifiable, Sendable {
    package let id: String
    package var isFollowing: Bool
}

@Table
package struct UserSession: Identifiable, Sendable {
    package let id: Int
    @Column(as: User.JSONRepresentation.self)
    package var profile: User
    package var isSignedIn: Bool

    package init(profile: User, isSignedIn: Bool) {
        id = 1
        self.profile = profile
        self.isSignedIn = isSignedIn
    }
}

extension DependencyValues {
    public mutating func bootstrapDatabase() throws {
        try bootstrapDatabase(
            database: SQLiteData.defaultDatabase(),
            legacy: context == .live ? .live : nil
        )
    }

    package mutating func bootstrapDatabase(database: any DatabaseWriter, legacy: LegacyStorage?) throws {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("Create marketplace tables") { db in
            try #sql("""
                CREATE TABLE "collectionItems" (
                    "id" TEXT PRIMARY KEY NOT NULL,
                    "title" TEXT NOT NULL,
                    "imageName" TEXT,
                    "position" INTEGER NOT NULL UNIQUE
                ) STRICT
                """).execute(db)
            try #sql("""
                CREATE TABLE "listings" (
                    "id" INTEGER PRIMARY KEY,
                    "collectionID" TEXT NOT NULL,
                    "currency" TEXT NOT NULL,
                    "description" TEXT NOT NULL,
                    "isFixedPrice" INTEGER NOT NULL,
                    "isPutOnSale" INTEGER NOT NULL,
                    "isUnlockOncePurchased" INTEGER NOT NULL,
                    "name" TEXT NOT NULL,
                    "price" TEXT NOT NULL,
                    "royalties" TEXT NOT NULL
                ) STRICT
                """).execute(db)
            try #sql("""
                CREATE TABLE "listingImages" (
                    "id" TEXT PRIMARY KEY NOT NULL,
                    "listingID" INTEGER NOT NULL REFERENCES "listings"("id") ON DELETE CASCADE,
                    "position" INTEGER NOT NULL,
                    UNIQUE ("listingID", "position")
                ) STRICT
                """).execute(db)
            try #sql("""
                CREATE TABLE "creatorFollows" (
                    "id" TEXT PRIMARY KEY NOT NULL,
                    "isFollowing" INTEGER NOT NULL
                ) STRICT
                """).execute(db)
            try #sql("""
                CREATE TABLE "userSessions" (
                    "id" INTEGER PRIMARY KEY CHECK ("id" = 1),
                    "profile" TEXT NOT NULL,
                    "isSignedIn" INTEGER NOT NULL
                ) STRICT
                """).execute(db)
        }
        migrator.registerMigration("Import local marketplace data") { db in
            try legacy?.migrate(into: db)
        }
        try migrator.migrate(database)
        defaultDatabase = database
    }
}
