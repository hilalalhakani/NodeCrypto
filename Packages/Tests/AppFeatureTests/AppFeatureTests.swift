import APIClient
import AppFeature
import ComposableArchitecture
import Foundation
import Keychain
import SharedModels
import Testing

@MainActor
struct AppFeatureTests {
    @Test(arguments: [false, true])
    func launchReadsPersistedSession(isSignedIn: Bool) async throws {
        let keychain = KeychainManager.test()
        if isSignedIn { try keychain.set(JSONEncoder().encode(User.localAccount), .user) }

        let store = TestStore(initialState: AppFeature.State.launch(.init())) {
            AppFeature.body
        } withDependencies: {
            $0 = DependencyValues()
            $0.keychainManager = keychain
        }

        await store.send(\.launch.task) {
            $0 = isSignedIn ? .root(.init()) : .onboarding(.init())
        }
    }

    @Test
    func onboardingConnectsWalletAndSignOutReturnsToOnboarding() async {
        let clock = TestClock()
        let store = TestStore(initialState: AppFeature.State.onboarding(.init(currentStep: .step4))) {
            AppFeature.body
        } withDependencies: {
            $0 = DependencyValues()
            $0.keychainManager = .test()
            $0.apiClient.connectWallet.connectWallet = { _ in
                try await clock.sleep(for: .seconds(1))
                return .localAccount
            }
        }

        await store.send(\.onboarding.view.onGetStartedButtonPressed)
        await store.receive(\.onboarding.delegate.onGetStartedButtonPressed) {
            $0 = .connectWallet(.init())
        }
        await store.send(\.connectWallet.view.onButtonSelect, .coinbase) {
            $0.modify(\.connectWallet) { $0.selectedWallet = .coinbase }
        }
        await store.send(\.connectWallet.view.openButtonPressed) {
            $0.modify(\.connectWallet) {
                $0.selectedWallet = nil
                $0.connectWallet = .init(wallet: .coinbase)
            }
        }
        await store.receive(\.connectWallet.connectWallet.presented.connect)
        await clock.advance(by: .seconds(1))
        await store.receive(\.connectWallet.connectWallet.presented.connectionResponse.success) {
            $0.modify(\.connectWallet) { $0.connectWallet?.$user.withLock { $0 = .localAccount } }
        }
        await store.receive(\.connectWallet.connectWallet.presented.delegate.connected)
        await store.receive(\.connectWallet.delegate.connected) {
            $0 = .root(.init())
        }
        #expect(store.state.root?.profile.user == .localAccount)

        await store.send(\.root.profile.view.logout) {
            $0.modify(\.root) { $0.profile.$user.withLock { $0 = nil } }
        }
        await store.receive(\.root.profile.delegate.signedOut)
        await store.receive(\.root.delegate.signedOut) {
            $0 = .onboarding(.init())
        }
    }
}
