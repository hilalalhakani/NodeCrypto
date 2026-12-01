import AuthenticationClient
import Combine
import ComposableArchitecture
import ConnectWalletFeature
import OnboardingFeature
import Root
import SharedModels
import SwiftUI

@Reducer
public struct AppFeature {
    @Shared(.user) private var user
    private enum CancelID { case observeUser }

    public init() {}

    @ObservableState
    public struct State: Equatable, Sendable {
        @Presents public var destination: Destination.State? = .launchImage
        public init() {}
    }

    public enum Action {
        case view(ViewAction)
        case `internal`(InternalAction)
    }

    @CasePathable
    public enum ViewAction {
        case onAppear
    }

    @CasePathable
    public enum InternalAction {
        case destination(PresentationAction<Destination.Action>)
        case sessionChanged(isSignedIn: Bool)
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.onAppear):
                return .run { [user = $user] send in
                    for await isSignedIn in user.publisher.map({ $0 != nil }).removeDuplicates().values {
                        await send(.internal(.sessionChanged(isSignedIn: isSignedIn)))
                    }
                }
                .cancellable(id: CancelID.observeUser, cancelInFlight: true)

            case .internal(.destination(.presented(.onboarding(.delegate(.onGetStartedButtonPressed))))):
                state.destination = .connectWallet(.init())
                return .none

            case let .internal(.sessionChanged(isSignedIn)):
                // Reappearing or editing a profile must preserve the current navigation stack.
                if isSignedIn {
                    if case .rootView? = state.destination { return .none }
                    state.destination = .rootView(.init())
                } else {
                    switch state.destination {
                    case .onboarding?, .connectWallet?: break
                    default: state.destination = .onboarding(.init())
                    }
                }
                return .none

            case .internal(.destination):
                return .none
            }
        }
        .ifLet(\.$destination, action: \.internal.destination)
    }

    @Reducer
    public enum Destination {
        case connectWallet(ConnectWalletFeature)
        case launchImage
        case onboarding(OnboardingFeature)
        case rootView(RootFeature)
    }
}

extension AppFeature.Destination.State: Sendable, Equatable {}

public struct AppView: View {
    let store: StoreOf<AppFeature>

    public init(store: StoreOf<AppFeature>) {
        self.store = store
    }

    public var body: some View {
        Group {
            if let destination = store.scope(state: \.destination, action: \.internal.destination.presented) {
                switch destination.case {
                case let .onboarding(store): OnboardingView(store: store)
                case let .connectWallet(store): ConnectWalletView(store: store)
                case let .rootView(store): RootView(store: store)
                case .launchImage: LaunchImageView()
                }
            }
        }
        .task { await store.send(.view(.onAppear)).finish() }
    }
}
