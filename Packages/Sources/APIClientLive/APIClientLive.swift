import APIClient
import AuthenticationClient
import Foundation

public extension APIClient {
    static let local = local(directory: LocalMedia.directory)

    static func local(directory: URL) -> Self {
        let library = LocalLibrary(directory: directory)
        return Self(
            connectWallet: .init { wallet in
                guard wallet != .rainbow else { throw ConnectWallet.Error.accountNotFound }
                return try LocalUserSession().rememberedProfile() ?? .localAccount
            },
            profile: .init(
                getSavedNFT: { try await library.profileItems(onSaleOnly: true) },
                getUserInfo: { try await library.aboutMe() },
                getCreatedNFT: { try await library.profileItems(onSaleOnly: false) },
                getLikedNFT: { Catalog.saved.filter(\.isLiked) },
                getNotifications: { Catalog.notifications }
            ),
            home: .init({ Catalog.creators }, { try await library.itemsForSale() }),
            imageUploader: .init { try await library.storeImage($0) },
            create: .init(createListing: { try await library.createListing($0, images: $1) })
        )
    }
}
