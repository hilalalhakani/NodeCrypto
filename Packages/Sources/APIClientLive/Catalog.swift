import Foundation
import SharedModels

enum Catalog {
    private static func id(_ index: UInt8) -> UUID {
        UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, index))
    }

    static let creators = [
        Creator(image: "app://art/Collection3", name: "KidEight", price: "2.5 ETH", id: "kid-eight"),
        Creator(image: "app://art/Collection4", name: "Rotation", price: "1 ETH", isFollowing: false, id: "rotation"),
        Creator(image: "app://art/Collection5", name: "Artist Alpha", price: "0.5 ETH", id: "artist-alpha")
    ]

    static let items = [
        NFTItem(image: "app://art/Collection1", name: "Cosmic Voyager", creator: creators[0].name,
                creatorImage: creators[0].image, price: "2.5", cryptoPrice: "2.5 ETH",
                videoURL: Bundle.module.url(forResource: "CollectionPreview", withExtension: "mp4")?.absoluteString ?? ""),
        NFTItem(image: "app://art/Collection4", name: "Robot Collection", creator: creators[1].name,
                creatorImage: creators[1].image, price: "1", cryptoPrice: "1 ETH", videoURL: ""),
        NFTItem(image: "app://art/Collection5", name: "Digital Sunset", creator: creators[2].name,
                creatorImage: creators[2].image, price: "0.5", cryptoPrice: "0.5 ETH", videoURL: "")
    ]

    static let saved = items.map { item in
        NFT(isNew: true, isVideo: !item.videoURL.isEmpty, imageURL: item.image, videoURL: item.videoURL,
            title: item.name, price: item.cryptoPrice)
    }

    static let notifications: [SharedModels.Notification] = [
        .init(senderName: creators[0].name, senderImageURLString: creators[0].image,
              date: "9 Jul 2021, 11:34 PM", id: id(1), senderID: creators[0].id,
              initiallyFollowing: creators[0].isFollowing),
        .init(senderName: creators[1].name, senderImageURLString: creators[1].image,
              date: "19 Jul 2020, 11:34 PM", id: id(2), senderID: creators[1].id,
              initiallyFollowing: creators[1].isFollowing)
    ]

    static func aboutMe(itemCount: Int, collectionCount: Int) -> [AboutMeItem] {
        let fields = [
            ("Items", String(itemCount), "doc"),
            ("Collection", String(collectionCount), "square.grid.2x2"),
            ("Followers", "24", "person"),
            ("Following", String(Creator.followingCount(in: creators)), "person.2")
        ]
        return fields.enumerated().map { index, field in
            AboutMeItem(title: field.0, count: field.1, iconName: field.2,
                        id: id(UInt8(index + 1)))
        }
    }
}
