import AuthenticationClient
import ComposableArchitecture
import ConnectWalletFeature
import OnboardingFeature
import Root
import SharedModels
import SwiftUI

@Reducer
public enum AppFeature {
    case launch(Launch)
    case onboarding(OnboardingFeature)
    case connectWallet(ConnectWalletFeature)
    case root(RootFeature)

    public static var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .launch(.task):
                guard case let .launch(launch) = state else { return .none }
                state = launch.user == nil ? .onboarding(.init()) : .root(.init())

            case .onboarding(.delegate(.onGetStartedButtonPressed)):
                state = .connectWallet(.init())

            case .connectWallet(.delegate(.connected)):
                state = .root(.init())

            case .root(.delegate(.signedOut)):
                state = .onboarding(.init())

            case .onboarding, .connectWallet, .root:
                break
            }
            return .none
        }
        .ifCaseLet(\.launch, action: \.launch) { Launch() }
        .ifCaseLet(\.onboarding, action: \.onboarding) { OnboardingFeature() }
        .ifCaseLet(\.connectWallet, action: \.connectWallet) { ConnectWalletFeature() }
        .ifCaseLet(\.root, action: \.root) { RootFeature() }
    }

    @Reducer
    public struct Launch {
        @ObservableState
        public struct State: Equatable, Sendable {
            @SharedReader(.user) var user: User?
            public init() {}
        }

        public enum Action { case task }
    }
}

extension AppFeature.State: Equatable, Sendable {}

public struct AppView: View {
    let store: StoreOf<AppFeature>

    public init(store: StoreOf<AppFeature>) {
        self.store = store
    }

    public var body: some View {
        switch store.case {
        case let .launch(store):
            LaunchImageView()
                .task { await store.send(.task).finish() }
        case let .onboarding(store):
            OnboardingView(store: store)
        case let .connectWallet(store):
            ConnectWalletView(store: store)
        case let .root(store):
            RootView(store: store)
        }
    }
}
