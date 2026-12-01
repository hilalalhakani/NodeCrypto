import Foundation
import SharedModels

extension APIClient {
    public struct ConnectWallet: Sendable {
        public var connectWallet: @Sendable (WalletType) async throws -> User

        public enum Error: Swift.Error, Equatable {
            case accountNotFound
        }

        public init(_ connectWallet: @escaping @Sendable (WalletType) async throws -> User = { _ in
            throw Error.accountNotFound
        }) {
            self.connectWallet = connectWallet
        }
    }
}
