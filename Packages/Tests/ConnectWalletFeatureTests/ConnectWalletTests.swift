import APIClient
import ComposableArchitecture
import ConnectWalletFeature
import SharedModels
import AnalyticsClient
import Testing

@MainActor
struct ConnectWalletTests {
    @Test(arguments: [WalletType.coinbase, .rainbow, .metamask])
    func selectAndOpen(_ wallet: WalletType) async {
        let events = LockIsolated<[AnalyticsData]>([])
        let requests = LockIsolated<[WalletType]>([])
        let clock = TestClock()
        let store = TestStore(initialState: ConnectWalletFeature.State()) {
            ConnectWalletFeature()
        } withDependencies: {
            $0.analyticsClient.sendAnalytics = { event in events.withValue { $0.append(event) } }
            $0.apiClient.connectWallet.connectWallet = { wallet in
                requests.withValue { $0.append(wallet) }
                try await clock.sleep(for: .seconds(10))
                return .mock1
            }
        }
        await store.send(\.view.onButtonSelect, wallet) { $0.selectedWallet = wallet }
        #expect(store.state.showPopup)
        await store.send(\.view.openButtonPressed) {
            $0.selectedWallet = nil
            $0.connectWallet = .init(wallet: wallet)
        }
        await store.receive(\.connectWallet.presented.connect)
        await clock.advance(by: .milliseconds(1))
        await store.send(\.view.openButtonPressed)
        await store.send(.connectWallet(.dismiss)) { $0.connectWallet = nil }
        await clock.advance(by: .seconds(10))
        await store.finish()
        #expect(requests.value == [wallet])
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
