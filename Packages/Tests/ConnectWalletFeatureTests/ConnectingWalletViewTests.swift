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

        await store.send(\.view.task)
        await store.receive(\.connectionResponse.success) {
            $0.$user.withLock { $0 = .mock1 }
        }
        await store.receive(\.delegate.connected)
    }

    @Test
    func failedConnectionShowsDismissibleAlert() async {
        struct FailedConnection: Error {}
        let dismissCount = LockIsolated(0)
        let store = TestStore(initialState: ConnectingWalletViewReducer.State(wallet: .coinbase)) {
            ConnectingWalletViewReducer()
        } withDependencies: {
            $0.apiClient.connectWallet.connectWallet = { _ in throw FailedConnection() }
            $0.dismiss = DismissEffect { dismissCount.withValue { $0 += 1 } }
        }

        await store.send(\.view.task)
        await store.receive(\.connectionResponse.failure) { $0.alert = .couldNotOpenWallet }
        await store.send(.alert(.presented(.dismissAlert))) { $0.alert = nil }
        await store.finish()
        #expect(dismissCount.value == 1)
    }

    @Test
    func leavingCancelsPendingConnection() async {
        let clock = TestClock()
        let dismissCount = LockIsolated(0)
        let store = TestStore(initialState: ConnectingWalletViewReducer.State(wallet: .metamask)) {
            ConnectingWalletViewReducer()
        } withDependencies: {
            $0.dismiss = DismissEffect { dismissCount.withValue { $0 += 1 } }
            $0.apiClient.connectWallet.connectWallet = { _ in
                try await clock.sleep(for: .seconds(10))
                return .mock1
            }
        }

        await store.send(\.view.task)
        await store.send(\.view.backButtonPressed)
        await clock.advance(by: .seconds(10))
        await store.finish()
        #expect(dismissCount.value == 1)
    }
}
