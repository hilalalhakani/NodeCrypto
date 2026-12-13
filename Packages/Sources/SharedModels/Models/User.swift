//
//  File.swift
//
//
//  Created by HH on 09/12/2023.
//

import Foundation
import SQLiteData

@Selection
public struct User: Identifiable, Hashable, Sendable, Codable, Equatable {
    public var id: String
    public var email: String
    public var fullName: String
    public var mobileNumber: String
    public var profileImage: String
    public var walletAddress: String
    public var twitterHandle: String?
    public var instagramHandle: String?
    public var coverImage: String?
    public var profileDescription: String

    public init(
        id: String,
        email: String,
        fullName: String,
        mobileNumber: String,
        profileImage: String,
        walletAddress: String,
        profileDescription: String,
        twitterHandle: String? = nil,
        instagramHandle: String? = nil,
        coverImage: String? = nil
    ) {
        self.id = id
        self.email = email
        self.fullName = fullName
        self.mobileNumber = mobileNumber
        self.profileImage = profileImage
        self.walletAddress = walletAddress
        self.twitterHandle = twitterHandle
        self.instagramHandle = instagramHandle
        self.coverImage = coverImage
        self.profileDescription = profileDescription
    }
}

extension User {
    public static var mock1: User { localAccount }

    /// The sample profile available on this device. Wallet selection opens this demo profile.
    public static var localAccount: User {
        User(
            id: "00000000-0000-0000-0000-000000000001",
            email: "john@example.com",
            fullName: "John Doe",
            mobileNumber: "+1 202-555-0100",
            profileImage: "app://art/Collection3",
            walletAddress: "0x12324daadsd",
            profileDescription: "Hello world, I'm John from Japan. I create beautiful stuff"
        )
    }
}
