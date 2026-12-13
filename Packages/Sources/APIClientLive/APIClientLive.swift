import APIClient
import Dependencies
import Foundation
import SharedModels

extension APIClient: DependencyKey {
    public static var liveValue: Self { local(directory: LocalMedia.directory) }

    package static func local(directory: URL) -> Self {
        let library = LocalLibrary(directory: directory)
        return Self(
            connectWallet: .init(connectWallet: { wallet in
                guard wallet != .rainbow else { throw ConnectWallet.Error.accountNotFound }
                return try await library.rememberedProfile() ?? .localAccount
            }),
            profile: .init(
                getSavedNFT: { try await library.profileItems(onSaleOnly: true) },
                getUserInfo: { try await library.aboutMe() },
                getCreatedNFT: { try await library.profileItems(onSaleOnly: false) },
                getLikedNFT: { Catalog.saved.filter(\.isLiked) },
                getNotifications: { Catalog.notifications }
            ),
            home: .init(
                getCreators: { Catalog.creators },
                getNFTs: { try await library.itemsForSale() }
            ),
            imageUploader: .init(uploadImage: { try await library.storeImage($0) }),
            create: .init(createListing: { try await library.createListing($0, images: $1) })
        )
    }
}
