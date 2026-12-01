#if os(iOS)
import ConnectWalletFeature
import SwiftUI
import Testing

@MainActor
struct ConnectWalletSnapshotsTests {
    @Test func testConnectingWalletView() {
        assertScreenSnapshot(ConnectingWalletView(store: .snapshot(.init(wallet: .rainbow))))
    }

    @Test func testConnectWalletView_withAlert() {
        var state = ConnectWalletFeature.State()
        state.selectedWallet = .coinbase
        assertScreenSnapshot(ConnectWalletView(store: .snapshot(state)))
    }

    @Test func testConnectWalletView_empty() {
        assertScreenSnapshot(ConnectWalletView(store: .snapshot(.init())))
    }
}
#endif
