import APIClient
import AppFeature
import ComposableArchitecture
import DependenciesTestSupport
import Foundation
import SQLiteData
import CustomDump
import SharedModels
import Testing

@Suite(.dependencies { try $0.bootstrapDatabase() })
@MainActor
struct AppFeatureTests {
    @Test(arguments: [false, true])
    func launchReadsPersistedSession(isSignedIn: Bool) async throws {
        @Dependency(\.defaultDatabase) var database
        try await database.write { db in
            try UserSession.insert {
                UserSession(profile: .localAccount, isSignedIn: isSignedIn)
            }.execute(db)
        }
        let store = TestStore(initialState: AppFeature.State.launch(.init())) {
            AppFeature.body
        }

        await store.send(\.launch.task) {
            $0 = isSignedIn ? .root(.init()) : .onboarding(.init())
        }
    }

    @Test
    func onboardingConnectsWalletAndSignOutReturnsToOnboarding() async {
        let (responses, respond) = AsyncStream<User>.makeStream()
        let store = TestStore(initialState: AppFeature.State.onboarding(.init(currentStep: .step4))) {
            AppFeature.body
        } withDependencies: {
            $0.apiClient.connectWallet.connectWallet = { _ in
                guard let user = await responses.first(where: { _ in true }) else {
                    throw CancellationError()
                }
                return user
            }
        }

        await store.send(\.onboarding.view.getStartedButtonTapped)
        await store.receive(\.onboarding.delegate.finished) {
            $0 = .connectWallet(.init())
        }
        await store.send(\.connectWallet.view.walletSelected, .coinbase) {
            $0.modify(\.connectWallet) { $0.destination = .confirmation(.coinbase) }
        }
        await store.send(\.connectWallet.view.openButtonTapped) {
            $0.modify(\.connectWallet) {
                $0.destination = .connecting(.init(wallet: .coinbase))
            }
        }
        await store.receive(\.connectWallet.destination.presented.connecting.connect)
        respond.yield(.localAccount)
        respond.finish()
        await store.receive(\.connectWallet.destination.presented.connecting.connectionResponse.success) {
            $0.modify(\.connectWallet) { $0.destination?.connecting?.$user.withLock { $0 = .localAccount } }
        }
        await store.receive(\.connectWallet.destination.presented.connecting.delegate.connected)
        await store.receive(\.connectWallet.delegate.connected) {
            $0 = .root(.init())
        }
        expectNoDifference(store.state.root?.profile.user, .localAccount)

        await store.send(\.root.profile.view.signOutButtonTapped) {
            $0.modify(\.root) { $0.profile.$user.withLock { $0 = nil } }
        }
        await store.receive(\.root.profile.delegate.signedOut)
        await store.receive(\.root.delegate.signedOut) {
            $0 = .onboarding(.init())
        }
    }
}
