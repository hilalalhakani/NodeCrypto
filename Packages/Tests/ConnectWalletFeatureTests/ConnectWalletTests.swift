import ComposableArchitecture
import ConnectWalletFeature
import SharedModels
import TCAHelpers
import Testing

@MainActor
struct ConnectWalletTests {
    @Test(arguments: [WalletType.coinbase, .rainbow, .metamask])
    func selectAndOpen(_ wallet: WalletType) async {
        let events = LockIsolated<[AnalyticsData]>([])
        let store = TestStore(initialState: ConnectWalletFeature.State()) {
            ConnectWalletFeature()
        } withDependencies: {
            $0.analyticsClient.sendAnalytics = { event in events.withValue { $0.append(event) } }
        }
        await store.send(\.view.onButtonSelect, wallet) { $0.selectedWallet = wallet }
        #expect(store.state.showPopup)
        await store.send(\.view.openButtonPressed) {
            $0.selectedWallet = nil
            $0.connectWallet = .init(wallet: wallet)
        }
        await store.send(\.view.openButtonPressed)
        await store.send(\.view.popConnectingWalletView) { $0.connectWallet = nil }
        await store.finish()
        #expect(events.value == [.event(name: "walletSelected", properties: ["wallet": wallet.rawValue])])
    }

    @Test
    func cancellingSelectionCannotOpenStaleWallet() async {
        let store = TestStore(initialState: ConnectWalletFeature.State()) { ConnectWalletFeature() }
        await store.send(\.view.onButtonSelect, .rainbow) { $0.selectedWallet = .rainbow }
        await store.send(\.view.cancelButtonPressed) { $0.selectedWallet = nil }
        await store.send(\.view.openButtonPressed)
    }
}
