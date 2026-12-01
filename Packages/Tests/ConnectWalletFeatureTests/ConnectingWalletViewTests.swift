import APIClient
import AuthenticationClient
import ComposableArchitecture
import ConnectWalletFeature
import SharedModels
import Testing

@MainActor
struct ConnectWalletViewTests {
    @Test
    func opensSelectedWallet() async {
        let store = TestStore(initialState: ConnectingWalletViewReducer.State(wallet: .coinbase)) {
            ConnectingWalletViewReducer()
        } withDependencies: {
            $0.apiClient.connectWallet.connectWallet = { wallet in
                #expect(wallet == .coinbase)
                return .mock1
            }
        }

        await store.send(\.view.onAppear)
        await store.receive(\.internal.onConnectWallet.success) {
            $0.$user.withLock { $0 = .mock1 }
        }
    }

    @Test
    func failedConnectionShowsDismissibleAlert() async {
        struct FailedConnection: Error {}
        let store = TestStore(initialState: ConnectingWalletViewReducer.State(wallet: .coinbase)) {
            ConnectingWalletViewReducer()
        } withDependencies: {
            $0.apiClient.connectWallet.connectWallet = { _ in throw FailedConnection() }
        }

        await store.send(\.view.onAppear)
        await store.receive(\.internal.onConnectWallet.failure) { $0.alert = .couldNotOpenWallet }
        await store.send(.internal(.alert(.presented(.dismissAlert)))) { $0.alert = nil }
        await store.receive(\.delegate.alertDismissed)
    }

    @Test
    func leavingCancelsPendingConnection() async {
        let clock = TestClock()
        let store = TestStore(initialState: ConnectingWalletViewReducer.State(wallet: .metamask)) {
            ConnectingWalletViewReducer()
        } withDependencies: {
            $0.apiClient.connectWallet.connectWallet = { _ in
                try await clock.sleep(for: .seconds(10))
                return .mock1
            }
        }

        await store.send(\.view.onAppear)
        await store.send(\.view.backButtonPressed)
        await store.receive(\.delegate.backButtonPressed)
        await clock.advance(by: .seconds(10))
        await store.finish()
    }
}
