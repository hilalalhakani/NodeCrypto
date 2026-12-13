#if os(iOS)
import ConnectWalletFeature
import SharedModels
import Testing

extension DatabaseSnapshots {
    @Suite
    @MainActor
    struct ConnectWalletSnapshotsTests {
        @Test func chooseWallet() {
            assertScreenSnapshot(ConnectWalletView(store: .snapshot(.init())))
        }

        @Test func confirmConnection() {
            var state = ConnectWalletFeature.State()
            state.destination = .confirmation(.coinbase)

            assertScreenSnapshot(ConnectWalletView(store: .snapshot(state)))
        }

        @Test(arguments: WalletType.allCases)
        func connectingWallet(_ wallet: WalletType) {
            assertScreenSnapshot(
                ConnectingWalletView(store: .snapshot(.init(wallet: wallet))),
                named: wallet.rawValue
            )
        }
    }
}
#endif
