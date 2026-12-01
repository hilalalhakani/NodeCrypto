import Foundation

public struct ListingDraft: Codable, Equatable, Sendable {
    public var name: String
    public var description: String
    public var price: String
    public var currency: String
    public var royalties: String
    public var isFixedPrice: Bool
    public var isUnlockOncePurchased: Bool
    public var isPutOnSale: Bool
    public var collectionID: String

    public init(
        name: String, description: String, price: String, currency: String,
        royalties: String, isFixedPrice: Bool, isUnlockOncePurchased: Bool,
        isPutOnSale: Bool, collectionID: String
    ) {
        self.name = name
        self.description = description
        self.price = price
        self.currency = currency
        self.royalties = royalties
        self.isFixedPrice = isFixedPrice
        self.isUnlockOncePurchased = isUnlockOncePurchased
        self.isPutOnSale = isPutOnSale
        self.collectionID = collectionID
    }
}
