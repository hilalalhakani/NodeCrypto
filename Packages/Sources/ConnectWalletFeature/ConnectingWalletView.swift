import APIClient
import AuthenticationClient
import ComposableArchitecture
import SharedModels
import StyleGuide
import SwiftUI

@Reducer
public struct ConnectingWallet: Sendable {
    @Dependency(\.apiClient.connectWallet.connectWallet) var connectWallet
    @Dependency(\.dismiss) var dismiss
    private enum CancelID { case connection }

    public init() {}

    @ObservableState
    public struct State: Equatable, Sendable {
        @Presents public var alert: AlertState<Action.Alert>?
        @Shared(.user) public var user
        let wallet: WalletType

        public init(wallet: WalletType) {
            self.wallet = wallet
        }
    }

    public enum Action: ViewAction, Sendable {
        case alert(PresentationAction<Alert>)
        case connect
        case connectionResponse(Result<User, any Error>)
        case delegate(Delegate)
        case view(View)

        public enum Alert: Sendable {
            case dismissAlert
        }

        @CasePathable
        public enum View: Sendable {
            case cancelButtonTapped
        }

        @CasePathable
        public enum Delegate: Sendable {
            case connected
        }
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .connect:
                return .run { [wallet = state.wallet] send in
                    await send(.connectionResponse(Result { try await connectWallet(wallet) }))
                }
                .cancellable(id: CancelID.connection, cancelInFlight: true)

            case .view(.cancelButtonTapped):
                return .concatenate(
                    .cancel(id: CancelID.connection),
                    .run { _ in await dismiss() }
                )

            case let .connectionResponse(.success(user)):
                let previous = state.user
                state.$user.withLock { $0 = user }
                guard state.$user.saveError == nil else {
                    state.$user.withLock { $0 = previous }
                    state.alert = .couldNotOpenWallet
                    return .none
                }
                return .send(.delegate(.connected))

            case .connectionResponse(.failure):
                state.alert = .couldNotOpenWallet
                return .none

            case .alert(.presented(.dismissAlert)), .alert(.dismiss):
                return .run { _ in await dismiss() }

            case .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }
}

@ViewAction(for: ConnectingWallet.self)
public struct ConnectingWalletView: View {
    @Bindable public var store: StoreOf<ConnectingWallet>

    public init(store: StoreOf<ConnectingWallet>) {
        self.store = store
    }

    public var body: some View {
        ZStack {
            Image("ConnectWalletBackground", bundle: .module)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
                .accessibilityHidden(true)

            VStack(spacing: 32) {
                Image(store.wallet.rawValue, bundle: .module)
                    .resizable()
                    .frame(width: 80, height: 80)
                    .accessibilityHidden(true)

                HStack(spacing: 8) {
                    ProgressView()
                        .tint(Color.neutral2)
                        .accessibilityHidden(true)

                    Text("Opening \(store.wallet.rawValue)", bundle: .module)
                        .font(Font(.poppinsRegular, size: 14))
                        .foregroundStyle(Color.neutral2)
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    send(.cancelButtonTapped)
                } label: {
                    Text("Cancel", bundle: .module)
                        .font(Font(.dmSansBold, size: 14))
                }
                .foregroundStyle(Color.neutral2)
                .buttonStyle(.borderedProminent)
                .tint(Color.neutral6)
                .clipShape(Capsule())
            }
        }
        .alert($store.scope(\.alert, action: \.alert))
    }
}

@available(iOS 18, macOS 15, *)
#Preview(traits: .dependencies { try $0.bootstrapDatabase() }) {
    ConnectingWalletView(store: Store(initialState: .init(wallet: .metamask)) { ConnectingWallet() })
}

extension AlertState where Action == ConnectingWallet.Action.Alert {
    public static let couldNotOpenWallet = Self {
        TextState("Unable to open the local wallet", bundle: .module)
    } actions: {
        ButtonState(role: .cancel, action: .dismissAlert) {
            TextState("Cancel", bundle: .module)
        }
    }
}
