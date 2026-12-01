import Foundation
import SharedModels

extension APIClient {
    public struct ImageUploader: Sendable {
        public var uploadImage: @Sendable (Data) async throws -> String
        public init(
            _ uploadImage: @escaping @Sendable (Data) async throws -> String = { _ in "" }
        ) {
            self.uploadImage = uploadImage
        }
    }
}
