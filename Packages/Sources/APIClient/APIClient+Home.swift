import DependenciesMacros
import SharedModels

extension APIClient {
    @DependencyClient
    public struct Home: Sendable {
        public var getCreators: @Sendable () async throws -> [Creator]
        public var getNFTs: @Sendable () async throws -> [NFTItem]
    }
}
