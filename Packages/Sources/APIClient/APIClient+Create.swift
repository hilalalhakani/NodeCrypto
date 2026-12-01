import Foundation
import DependenciesMacros
import SharedModels

extension APIClient {
    @DependencyClient
    public struct Create: Sendable {
        public var createListing: @Sendable (_ draft: ListingDraft, _ images: [Data]) async throws -> Void
    }
}
