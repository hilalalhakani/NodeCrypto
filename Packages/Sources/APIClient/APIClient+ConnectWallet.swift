import DependenciesMacros
import SharedModels

extension APIClient {
    @DependencyClient
    public struct ConnectWallet: Sendable {
        public var connectWallet: @Sendable (_ wallet: WalletType) async throws -> User

        public enum Error: Swift.Error, Equatable {
            case accountNotFound
        }
    }
}
