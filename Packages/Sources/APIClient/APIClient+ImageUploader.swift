import DependenciesMacros
import Foundation

extension APIClient {
    @DependencyClient
    public struct ImageUploader: Sendable {
        public var uploadImage: @Sendable (_ data: Data) async throws -> String
    }
}
