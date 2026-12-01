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

        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        } withDependencies: {
            $0 = DependencyValues()
            $0.keychainManager = keychain
        }

        let observation = await store.send(.view(.onAppear))
        await store.receive(\.internal.sessionChanged, isSignedIn) {
            $0.destination = isSignedIn ? .rootView(.init()) : .onboarding(.init())
        }
        await observation.cancel()
        await store.finish()
    }

    @Test func onboardingOpensWalletAndSignOutReturnsToOnboarding() async {
        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        }

        await store.send(.internal(.sessionChanged(isSignedIn: false))) {
            $0.destination = .onboarding(.init())
        }
        await store.send(\.internal.destination.onboarding.delegate.onGetStartedButtonPressed) {
            $0.destination = .connectWallet(.init())
        }
        await store.send(.internal(.sessionChanged(isSignedIn: false)))
        await store.send(.internal(.sessionChanged(isSignedIn: true))) {
            $0.destination = .rootView(.init())
        }
        await store.send(.internal(.sessionChanged(isSignedIn: true)))
        await store.send(.internal(.sessionChanged(isSignedIn: false))) {
            $0.destination = .onboarding(.init())
        }
    }
}
