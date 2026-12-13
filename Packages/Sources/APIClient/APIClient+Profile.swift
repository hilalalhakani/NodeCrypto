import DependenciesMacros
import SharedModels

extension APIClient {
    @DependencyClient
    public struct Profile: Sendable {
        public var getSavedNFT: @Sendable () async throws -> [NFT]
        public var getUserInfo: @Sendable () async throws -> [AboutMeItem]
        public var getCreatedNFT: @Sendable () async throws -> [NFT]
        public var getLikedNFT: @Sendable () async throws -> [NFT]
        public var getNotifications: @Sendable () async throws -> [SharedModels.Notification]
    }
}
