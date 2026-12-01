import APIClient
import AuthenticationClient
import ComposableArchitecture
import SharedModels
import StyleGuide
import SwiftUI

@Reducer
public struct ConnectingWalletViewReducer: Sendable {
    @Dependency(\.apiClient.connectWallet.connectWallet) var connectWallet
    @Dependency(\.dismiss) var dismiss
    private enum CancelID { case connection }

    public init() {}

    @ObservableState
    public struct State: Equatable, Sendable {
        let wallet: WalletType
        @Shared(.user) public var user
        @Presents public var alert: AlertState<Action.Alert>?

        public init(wallet: WalletType) {
            self.wallet = wallet
        }
    }

    public enum Action: ViewAction, Sendable {
        case alert(PresentationAction<Alert>)
        case connectionResponse(Result<User, any Error>)
        case view(View)
        case delegate(Delegate)

        public enum Alert: Sendable {
            case dismissAlert
        }

        @CasePathable
        public enum View: Sendable {
            case task
            case backButtonPressed
        }

        @CasePathable
        public enum Delegate: Sendable {
            case connected
        }
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.task):
                return .run { [wallet = state.wallet] send in
                    let user = try await connectWallet(wallet)
                    try Task.checkCancellation()
                    await send(.connectionResponse(.success(user)))
                } catch: { error, send in
                    await send(.connectionResponse(.failure(error)))
                }
                .cancellable(id: CancelID.connection, cancelInFlight: true)

            case .view(.backButtonPressed):
                return .concatenate(
                    .cancel(id: CancelID.connection),
                    .run { _ in await dismiss() }
                )

            case let .connectionResponse(.success(user)):
                state.$user.withLock { $0 = user }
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

@ViewAction(for: ConnectingWalletViewReducer.self)
public struct ConnectingWalletView: View {

  // MARK: - Properties
  @Bindable public var store: StoreOf<ConnectingWalletViewReducer>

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
              send(.backButtonPressed)
            })
          }
        #elseif os(macOS)
          ToolbarItem(placement: .cancellationAction) {
            CancelButton(action: {
              send(.backButtonPressed)
            })
          }
        #endif
      }
      .alert($store.scope(\.alert, action: \.alert))
      .task {
          await send(.task).finish()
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

extension AlertState where Action == ConnectingWalletViewReducer.Action.Alert {
    public static let couldNotOpenWallet = Self {
        TextState("Unable to open the local wallet", bundle: .module)
    } actions: {
        ButtonState(role: .cancel, action: .dismissAlert) {
            TextState("Cancel", bundle: .module)
        }
    }
}
