import APIClient
import Foundation
import ImageIO

private enum LocalListingError: LocalizedError {
    case incomplete

    var errorDescription: String? { "Choose at least one image, a name, and a collection." }
}

/// Serializes changes to the app's on-device listings and media.
actor LocalLibrary {
    private struct Listing: Codable {
        var draft: ListingDraft
        var images: [String]
    }

    private let directory: URL
    private var index: URL { directory.appending(path: "listings.json") }

    init(directory: URL) {
        self.directory = directory
    }

    private func listings() throws -> [Listing] {
        do {
            return try JSONDecoder().decode([Listing].self, from: Data(contentsOf: index))
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return []
        }
    }

    func itemsForSale() throws -> [NFTItem] {
        try listings().compactMap { listing in
            let draft = listing.draft
            guard draft.isPutOnSale, let image = listing.images.first else { return nil }
            return NFTItem(
                image: image, name: draft.name, creator: "You", creatorImage: User.localAccount.profileImage,
                price: draft.price, cryptoPrice: "\(draft.price) \(draft.currency)", videoURL: ""
            )
        } + Catalog.items
    }

    func profileItems(onSaleOnly: Bool) throws -> [NFT] {
        let visible = try listings().filter { !onSaleOnly || $0.draft.isPutOnSale }
        return visible.flatMap { listing in
            listing.images.map { image in
                NFT(isNew: true, isVideo: false, imageURL: image, videoURL: "", isLiked: false,
                    title: listing.draft.name,
                    price: listing.draft.isPutOnSale ? "\(listing.draft.price) \(listing.draft.currency)" : nil)
            }
        } + (onSaleOnly ? Catalog.saved : Array(Catalog.saved.prefix(1)))
    }

    func aboutMe() throws -> [AboutMeItem] {
        let listings = try listings()
        return Catalog.aboutMe(
            itemCount: 1 + listings.reduce(0) { $0 + $1.images.count },
            collectionCount: Set(listings.map(\.draft.collectionID)).union(["1"]).count
        )
    }

    func storeImage(_ data: Data) throws -> String {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) > 0 else { throw CocoaError(.fileReadCorruptFile) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let id = UUID()
        try data.write(to: directory.appending(path: id.uuidString + ".image"), options: .atomic)
        return LocalMedia.reference(for: id)
    }

    func createListing(_ draft: ListingDraft, images: [Data]) throws {
        guard !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !draft.collectionID.isEmpty, !images.isEmpty else { throw LocalListingError.incomplete }

        var listings = try listings()
        var references: [String] = []
        do {
            for image in images {
                try Task.checkCancellation()
                references.append(try storeImage(image))
            }
            listings.insert(Listing(draft: draft, images: references), at: 0)
            try Task.checkCancellation()
            try JSONEncoder().encode(listings).write(to: index, options: .atomic)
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
