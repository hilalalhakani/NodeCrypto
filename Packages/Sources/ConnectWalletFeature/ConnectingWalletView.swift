import APIClient
import AuthenticationClient
import ComposableArchitecture
import SharedModels
import StyleGuide
import SwiftUI
import TCAHelpers

@Reducer
public struct ConnectingWalletViewReducer: Sendable {
    @Dependency(\.apiClient.connectWallet.connectWallet) var connectWallet
    private enum CancelID { case connection }

    public init() {}

    @ObservableState
    public struct State: Equatable, Sendable {
        let wallet: WalletType
        @Shared(.user) public var user
        @Presents public var alert: AlertState<InternalAction.Alert>?

        public init(wallet: WalletType) {
            self.wallet = wallet
        }
    }

    @CasePathable
    public enum Action: TCAFeatureAction, Sendable {
        case view(ViewAction)
        case `internal`(InternalAction)
        case delegate(DelegateAction)
    }

    @CasePathable
    public enum InternalAction: Sendable {
        case onConnectWallet(Result<User, Error>)
        case alert(PresentationAction<Alert>)

        public enum Alert: Sendable {
            case dismissAlert
        }
    }

    @CasePathable
    public enum DelegateAction: Sendable {
        case backButtonPressed
        case alertDismissed
    }

    @CasePathable
    public enum ViewAction: Sendable {
        case onAppear
        case backButtonPressed
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.onAppear):
                return .run { [wallet = state.wallet] send in
                    let user = try await connectWallet(wallet)
                    try Task.checkCancellation()
                    await send(.internal(.onConnectWallet(.success(user))))
                } catch: { error, send in
                    await send(.internal(.onConnectWallet(.failure(error))))
                }
                .cancellable(id: CancelID.connection, cancelInFlight: true)

            case .view(.backButtonPressed):
                return .concatenate(
                    .cancel(id: CancelID.connection),
                    .send(.delegate(.backButtonPressed))
                )

            case let .internal(.onConnectWallet(.success(user))):
                state.$user.withLock { $0 = user }
                return .none

            case .internal(.onConnectWallet(.failure)):
                state.alert = .couldNotOpenWallet
                return .none

            case .internal(.alert(.presented(.dismissAlert))), .internal(.alert(.dismiss)):
                return .send(.delegate(.alertDismissed))

            case .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.internal.alert)
    }
}

// MARK: - ConnectingWalletView
public struct ConnectingWalletView: View {

  // MARK: - Properties
  @Bindable var store: StoreOf<ConnectingWalletViewReducer>

  // MARK: - Initialization
  public init(store: StoreOf<ConnectingWalletViewReducer>) {
    self.store = store
  }

  // MARK: - Body
  public var body: some View {
      ZStack {
        Image("ConnectWalletBackground", bundle: .module)
          .resizable()
          .scaledToFill()
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .ignoresSafeArea()

        VStack(spacing: 32) {
          Image(store.wallet.rawValue, bundle: .module)
            .resizable()
            .frame(width: 80, height: 80)

          HStack(spacing: 8) {
            ProgressView()
              .tint(Color.neutral2)

            Text("Opening \(store.wallet.rawValue)", bundle: .module)
              .font(Font.init(FontName.poppinsRegular, size: 14))
              .foregroundStyle(Color.neutral2)
          }
        }
      }
      .toolbar {
        #if os(iOS)
          ToolbarItem(placement: .navigationBarLeading) {
            CancelButton(action: {
              store.send(.view(.backButtonPressed))
            })
          }
        #elseif os(macOS)
          ToolbarItem(placement: .cancellationAction) {
            CancelButton(action: {
              store.send(.view(.backButtonPressed))
            })
          }
        #endif
      }
      .alert($store.scope(state: \.alert, action: \.internal.alert))
      .task {
          await store.send(.view(.onAppear)).finish()
      }
  }
}

// MARK: - Subviews
struct CancelButton: View {
  let action: () -> Void

  var body: some View {
    Button(action: { action() }) {
      Text("Cancel", bundle: .module)
        .font(.init(.dmSansBold, size: 14))
    }
    .foregroundStyle(Color.neutral2)
    .buttonStyle(.borderedProminent)
    .tint(Color.neutral6)
    .clipShape(Capsule())
  }
}

// MARK: - Preview
#Preview {
  ConnectingWalletView(
    store: .init(
      initialState: .init(wallet: .metamask), reducer: { ConnectingWalletViewReducer() })
  )
}

extension AlertState where Action == ConnectingWalletViewReducer.InternalAction.Alert {
    public static let couldNotOpenWallet = Self {
        TextState("Unable to open the local wallet", bundle: .module)
    } actions: {
        ButtonState(role: .cancel, action: .dismissAlert) {
            TextState("Cancel", bundle: .module)
        }
    }
}
