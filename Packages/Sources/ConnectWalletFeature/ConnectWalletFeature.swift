import AnalyticsClient
import ComposableArchitecture
import SharedModels
import SharedViews
import StyleGuide
import SwiftUI

@Reducer
public struct ConnectWalletFeature: Sendable {
    @Dependency(\.analyticsClient.sendAnalytics) var sendAnalytics

    public init() {}

    @ObservableState
    public struct State: Equatable, Sendable {
        @Presents public var destination: Destination.State?
        var isConfirmingWallet: Bool { destination?.confirmation != nil }

        public init() {}
    }

    @Reducer
    public enum Destination {
        @ReducerCaseIgnored case confirmation(WalletType)
        case connecting(ConnectingWallet)
    }

    public enum Action: ViewAction, Sendable {
        case delegate(Delegate)
        case destination(PresentationAction<Destination.Action>)
        case view(View)

        @CasePathable
        public enum View: Sendable {
            case cancelButtonTapped
            case openButtonTapped
            case walletSelected(WalletType)
        }

        @CasePathable
        public enum Delegate: Sendable {
            case connected
        }
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .view(.walletSelected(wallet)):
                guard state.destination == nil else { return .none }
                state.destination = .confirmation(wallet)
                return .run { _ in
                    sendAnalytics(.event(name: "walletSelected", properties: ["wallet": wallet.rawValue]))
                }

            case .view(.cancelButtonTapped):
                guard state.isConfirmingWallet else { return .none }
                state.destination = nil
                return .none

            case .view(.openButtonTapped):
                guard let wallet = state.destination?.confirmation else { return .none }
                state.destination = .connecting(.init(wallet: wallet))
                return .send(.destination(.presented(.connecting(.connect))))

            case .destination(.presented(.connecting(.delegate(.connected)))):
                return .send(.delegate(.connected))

            case .destination, .delegate:
                return .none
            }
        }
        .ifLet(\.$destination, action: \.destination)
    }
}

extension ConnectWalletFeature.Destination.State: Equatable, Sendable {}
extension ConnectWalletFeature.Destination.Action: Sendable {}

@ViewAction(for: ConnectWalletFeature.self)
public struct ConnectWalletView: View {
    @Bindable public var store: StoreOf<ConnectWalletFeature>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(store: StoreOf<ConnectWalletFeature>) {
        self.store = store
    }

    public var body: some View {
        ZStack {
            NavigationStack {
                ZStack {
                    BackgroundLinearGradient(colors: [.connectWalletGradient1, .connectWalletGradient2])
                        .ignoresSafeArea()

                    VStack {
                        Image("Background", bundle: .module)
                            .resizable()
                            .scaledToFit()
                            .accessibilityHidden(true)

                        Text("Connect Wallet", bundle: .module)
                            .multilineTextAlignment(.center)
                            .font(Font(.poppinsBold, size: 24))
                            .foregroundStyle(Color.neutral2)
                            .accessibilityAddTraits(.isHeader)

                        Spacer()

                        WalletList { send(.walletSelected($0)) }
                            .frame(idealHeight: 350, maxHeight: 350)
                            .padding(.horizontal, 20)
                            .layoutPriority(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)
                }
                .navigationDestination(
                    item: $store.scope(\.$destination, action: \.destination).connecting
                ) { store in
                    ConnectingWalletView(store: store)
                        .navigationBarBackButtonHidden(true)
                }
            }
            .accessibilityHidden(store.isConfirmingWallet)
            .allowsHitTesting(!store.isConfirmingWallet)

            if store.isConfirmingWallet {
                WalletConfirmation(
                    confirm: { send(.openButtonTapped) },
                    cancel: { send(.cancelButtonTapped) }
                )
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut, value: store.isConfirmingWallet)
    }
}

@available(iOS 18, macOS 15, *)
#Preview(traits: .dependencies { try $0.bootstrapDatabase() }) {
    ConnectWalletView(store: Store(initialState: .init()) { ConnectWalletFeature() })
}
