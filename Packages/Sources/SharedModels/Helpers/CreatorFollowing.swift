import ComposableArchitecture
import Foundation

public extension SharedKey where Self == FileStorageKey<[String: Bool]> {
    static var creatorFollowOverrides: Self {
        .fileStorage(.documentsDirectory.appending(path: "nodecrypto-following.json"))
    }
}

public extension Creator {
    static func followingCount(in creators: [Self]) -> Int {
        @SharedReader(.creatorFollowOverrides) var overrides: [String: Bool] = [:]
        return creators.filter { overrides[$0.id] ?? $0.isFollowing }.count
    }
}
