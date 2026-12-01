import SharedModels
import SharedViews
import StyleGuide
import SwiftUI

public struct NFTItemView: View {
    let nft: NFT

    public var body: some View {
        HStack(spacing: 20) {
            Group {
                if let url = URL(string: nft.imageURL) {
                    RemoteImageView(url: url)
                } else {
                    Color.neutral6
                }
            }
            .frame(width: 144, height: 112)
            .clipShape(RoundedRectangle(cornerRadius: 16))

            VStack(alignment: .leading, spacing: 12) {
                if let title = nft.title {
                    Text(verbatim: title)
                } else {
                    Text("Collectible", bundle: .module)
                }

                if let price = nft.price {
                    Text(verbatim: price)
                        .font(.custom(FontName.poppinsBold.rawValue, size: 12))
                        .foregroundStyle(Color.neutral4)
                }

                if nft.isLiked {
                    Image("heart", bundle: .module)
                        .accessibilityLabel(Text("Liked", bundle: .module))
                }
            }
            .font(.custom(FontName.poppinsBold.rawValue, size: 18))
            .lineLimit(2)
            .foregroundStyle(Color.neutral2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 112)
    }
}
