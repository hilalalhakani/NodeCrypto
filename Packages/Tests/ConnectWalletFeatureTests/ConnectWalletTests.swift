import APIClient
import AnalyticsClient
import AuthenticationClient
import ComposableArchitecture
import ConnectWalletFeature
import CustomDump
import DependenciesTestSupport
import SharedModels
import SQLiteData
import Testing

@Suite(.dependencies { try $0.bootstrapDatabase() })
@MainActor
struct ConnectWalletTests {
    @Test(arguments: WalletType.allCases)
    func selectAndOpen(_ wallet: WalletType) async {
        let events = LockIsolated<[AnalyticsData]>([])
        let requests = LockIsolated<[WalletType]>([])
        let store = TestStore(initialState: ConnectWalletFeature.State()) {
            ConnectWalletFeature()
        } withDependencies: {
            $0.analyticsClient.sendAnalytics = { event in events.withValue { $0.append(event) } }
            $0.apiClient.connectWallet.connectWallet = { wallet in
                requests.withValue { $0.append(wallet) }
                return try await Task.never()
            }
        }
        await store.send(\.view.walletSelected, wallet) { $0.destination = .confirmation(wallet) }
        await store.send(\.view.openButtonTapped) {
            $0.destination = .connecting(.init(wallet: wallet))
        }
        await store.receive(\.destination.presented.connecting.connect)
        await store.send(\.view.openButtonTapped)
        await store.send(\.view.cancelButtonTapped)
        await store.send(\.view.walletSelected, wallet)
        await store.send(\.destination.dismiss) { $0.destination = nil }
        await store.finish()
        expectNoDifference(requests.value, [wallet])
        expectNoDifference(events.value, [.event(name: "walletSelected", properties: ["wallet": wallet.rawValue])])
    }

    @Test
    func cancellingSelectionCannotOpenStaleWallet() async {
        let store = TestStore(initialState: ConnectWalletFeature.State()) { ConnectWalletFeature() }
        await store.send(\.view.walletSelected, .rainbow) { $0.destination = .confirmation(.rainbow) }
        await store.send(\.view.walletSelected, .coinbase)
        await store.send(\.view.cancelButtonTapped) { $0.destination = nil }
        await store.send(\.view.openButtonTapped)
    }

    @Test
    func opensSelectedWallet() async throws {
        @Dependency(\.defaultDatabase) var database
        let store = TestStore(initialState: ConnectingWallet.State(wallet: .coinbase)) {
            ConnectingWallet()
        } withDependencies: {
            $0.apiClient.connectWallet.connectWallet = { wallet in
                expectNoDifference(wallet, .coinbase)
                return .mock1
            }
        }

        await store.send(\.connect)
        await store.receive(\.connectionResponse.success) {
            $0.$user.withLock { $0 = .mock1 }
        }
        await store.receive(\.delegate.connected)

        let session = try await database.read { db in try UserSession.fetchOne(db) }
        let saved = try #require(session)
        expectNoDifference(saved.profile, .mock1)
        #expect(saved.isSignedIn)
    }

    @Test
    func failedSessionSaveDoesNotSignIn() async throws {
        @Dependency(\.defaultDatabase) var database
        try await database.write { db in
            try #sql("""
                CREATE TRIGGER rejectSignIn BEFORE INSERT ON \(UserSession.self)
                BEGIN SELECT RAISE(ABORT, 'Unable to save'); END
                """).execute(db)
        }
        let store = TestStore(initialState: ConnectingWallet.State(wallet: .metamask)) {
            ConnectingWallet()
        } withDependencies: {
            $0.apiClient.connectWallet.connectWallet = { _ in .mock1 }
        }

        await store.send(\.connect)
        await store.receive(\.connectionResponse.success) {
            $0.$user.withLock { $0 = nil }
            $0.alert = .couldNotOpenWallet
        }
        expectNoDifference(store.state.user, nil)
    }

    @Test(arguments: [true, false])
    func failedConnectionShowsDismissibleAlert(tapCancel: Bool) async {
        struct FailedConnection: Error {}
        let dismissCount = LockIsolated(0)
        let store = TestStore(initialState: ConnectingWallet.State(wallet: .coinbase)) {
            ConnectingWallet()
        } withDependencies: {
            $0.apiClient.connectWallet.connectWallet = { _ in throw FailedConnection() }
            $0.dismiss = DismissEffect { dismissCount.withValue { $0 += 1 } }
        }

        await store.send(\.connect)
        await store.receive(\.connectionResponse.failure) { $0.alert = .couldNotOpenWallet }
        await store.send(.alert(tapCancel ? .presented(.dismissAlert) : .dismiss)) { $0.alert = nil }
        await store.finish()
        expectNoDifference(dismissCount.value, 1)
    }

    @Test
    func leavingCancelsPendingConnection() async {
        let dismissCount = LockIsolated(0)
        let store = TestStore(initialState: ConnectingWallet.State(wallet: .metamask)) {
            ConnectingWallet()
        } withDependencies: {
            $0.dismiss = DismissEffect { dismissCount.withValue { $0 += 1 } }
            $0.apiClient.connectWallet.connectWallet = { _ in try await Task.never() }
        }

        await store.send(\.connect)
        await store.send(\.view.cancelButtonTapped)
        await store.finish()
        expectNoDifference(dismissCount.value, 1)
    }
}
