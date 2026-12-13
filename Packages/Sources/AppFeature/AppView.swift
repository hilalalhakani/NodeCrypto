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

            case .onboarding(.delegate(.finished)):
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

        public enum Action: Sendable { case task }
    }
}

extension AppFeature.State: Equatable, Sendable {}
extension AppFeature.Action: Sendable {}

public struct AppView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let store: StoreOf<AppFeature>

    public init(store: StoreOf<AppFeature>) {
        self.store = store
    }

    public var body: some View {
        let screen = store.state.case
        ZStack {
            screenContent
                .id(screen)
                .transition(.opacity)
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: screen)
    }

    @ViewBuilder
    private var screenContent: some View {
        switch store.case {
        case let .launch(store):
            Image("SplashScreen")
                .resizable()
                .ignoresSafeArea()
                .accessibilityHidden(true)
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

public struct StorageUnavailableView: View {
    public init() {}

    public var body: some View {
        ContentUnavailableView {
            Label {
                Text("Couldn’t open your library", bundle: .module)
            } icon: {
                Image(systemName: "externaldrive.badge.exclamationmark")
            }
        } description: {
            Text("Your saved data is still on this device. Reopen the app to try again.", bundle: .module)
        }
    }
}
