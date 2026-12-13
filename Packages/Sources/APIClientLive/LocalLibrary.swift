import Dependencies
import Foundation
import ImageIO
import SharedModels
import SQLiteData

actor LocalLibrary {
    @Dependency(\.defaultDatabase) private var database
    @Dependency(\.uuid) private var uuid

    private let directory: URL

    init(directory: URL) {
        self.directory = directory
    }

    func rememberedProfile() async throws -> User? {
        try await database.read { db in
            try UserSession.fetchOne(db)?.profile
        }
    }

    func itemsForSale() async throws -> [NFTItem] {
        try await database.read { db in
            let creatorImage = try UserSession.fetchOne(db)?.profile.profileImage ?? User.localAccount.profileImage
            return try Listing.where(\.isPutOnSale)
                .order { $0.id.desc() }
                .join(ListingImage.all) { $0.id.eq($1.listingID) && $1.position.eq(0) }
                .select { ($0.name, $0.price, $0.currency, $1.id) }
                .fetchAll(db)
                .map { name, price, currency, image in
                    NFTItem(
                        image: image, name: name, creator: "You", creatorImage: creatorImage,
                        price: price, cryptoPrice: "\(price) \(currency)", videoURL: ""
                    )
                } + Catalog.items
        }
    }

    func profileItems(onSaleOnly: Bool) async throws -> [NFT] {
        try await database.read { db in
            var listings = Listing.all
            if onSaleOnly { listings = listings.where(\.isPutOnSale) }
            return try listings.order { $0.id.desc() }
                .join(ListingImage.all) { $0.id.eq($1.listingID) }
                .order { $1.position }
                .select { ($0.name, $0.isPutOnSale, $0.price, $0.currency, $1.id) }
                .fetchAll(db)
                .map { name, forSale, price, currency, image in
                    NFT(
                        isNew: true, isVideo: false, imageURL: image, videoURL: "", isLiked: false,
                        title: name, price: forSale ? "\(price) \(currency)" : nil
                    )
                } + (onSaleOnly ? Catalog.saved : Array(Catalog.saved.prefix(1)))
        }
    }

    func aboutMe() async throws -> [AboutMeItem] {
        let (images, collections) = try await database.read { db in
            let collections = try Listing.where { $0.collectionID.neq("1") }
                .select { $0.collectionID.count(distinct: true) }
                .fetchOne(db) ?? 0
            return try (ListingImage.fetchCount(db), collections)
        }
        return Catalog.aboutMe(itemCount: 1 + images, collectionCount: 1 + collections)
    }

    func storeImage(_ data: Data) throws -> String {
        try Task.checkCancellation()
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete else {
            throw CocoaError(.fileReadCorruptFile)
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let id = uuid()
        try data.write(to: directory.appending(path: id.uuidString + ".image"), options: .withoutOverwriting)
        return LocalMedia.reference(for: id)
    }

    func createListing(_ draft: ListingDraft, images: [Data]) async throws {
        var references: [String] = []
        do {
            for image in images {
                references.append(try storeImage(image))
            }
            try Task.checkCancellation()
            try await database.write { [references] db in
                try Task.checkCancellation()
                try Listing.save(draft, images: references, in: db)
            }
        } catch {
            for reference in references {
                if let url = URL(string: reference), let file = LocalMedia.fileURL(for: url, in: directory) {
                    try? FileManager.default.removeItem(at: file)
                }
            }
            throw error
        }
    }
}
