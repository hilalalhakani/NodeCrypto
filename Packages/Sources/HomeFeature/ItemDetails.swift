//
//  ItemDetails.swift
//  Main
//
//  Created by Hilal Hakkani on 03/12/2024.
//

import SwiftUI
import StyleGuide
import SharedViews
import SharedModels

struct ItemDetails: View {
    let nft: NFTItem

    var body: some View {
        VStack(alignment: .leading) {
            Text(nft.name)
                .font(.init(FontName.poppinsBold, size: 25))
                .foregroundColor(.gray)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack {
                if let url = URL(string: nft.creatorImage) {
                    RemoteImageView(url: url)
                        .frame(width: 20, height: 20)
                        .clipShape(Circle())
                }

                Text(nft.creator)
                    .font(.init(FontName.poppinsBold, size: 12))
                    .foregroundColor(Color.neutral3)
                    .lineLimit(1)

            }
            .frame(maxWidth: .infinity, alignment: .leading)

        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .frame(height: 144)
        .background {
            Color.white
        }
        .clipShape(.rect(cornerRadius: 16))
    }
}
