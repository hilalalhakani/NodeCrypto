import Foundation
import SharedModels

extension APIClient {
    public struct Home: Sendable {
        public var getCreators: @Sendable () async throws -> [Creator]
        public var getNFTS: @Sendable () async throws -> [NFTItem] 

        public init(
            _ getCreators: @escaping @Sendable () async throws -> [Creator] = { [] },
            _ getNFTS: @escaping @Sendable () async throws -> [NFTItem] =  { [] }
        ) {
            self.getCreators = getCreators
            self.getNFTS = getNFTS
        }
    }
}
