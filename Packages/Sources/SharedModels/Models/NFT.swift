//
//  File.swift
//  
//
//  Created by Hilal Hakkani on 09/04/2024.
//

import Foundation

public struct NFT: Codable, Equatable, Hashable, Sendable {
    public var isNew: Bool
    public var isVideo: Bool
    public var imageURL: String
    public var videoURL: String
    public var isLiked: Bool

    public var title: String?
    public var price: String?

    enum CodingKeys: String, CodingKey {
        case isNew
        case isVideo
        case imageURL = "image"
        case videoURL
        case isLiked, title, price
    }

    public init(
        isNew: Bool, isVideo: Bool, imageURL: String, videoURL: String,
        isLiked: Bool = true, title: String? = nil, price: String? = nil
    ) {
        self.title = title
        self.price = price
        self.isNew = isNew
        self.isVideo = isVideo
        self.imageURL = imageURL
        self.videoURL = videoURL
        self.isLiked = isLiked
    }

}

extension NFT: Identifiable {
    public var id: String { imageURL }
}
