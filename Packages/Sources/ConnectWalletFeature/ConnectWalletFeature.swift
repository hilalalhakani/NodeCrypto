import Foundation
import StyleGuide
import SwiftUI
import ComposableArchitecture
import AnalyticsClient
import SharedModels

@Reducer
public struct ConnectWalletFeature: Sendable {
    @Dependency(\.analyticsClient.sendAnalytics) var sendAnalytics

    public init() {}

    @ObservableState
    public struct State: Equatable, Sendable {
        public var showPopup: Bool { selectedWallet != nil }
        public var selectedWallet: WalletType?
        @Presents public var connectWallet: ConnectingWalletViewReducer.State?

        public init() {}
    }

    public enum Action: ViewAction, Sendable {
        case connectWallet(PresentationAction<ConnectingWalletViewReducer.Action>)
        case view(View)
        case delegate(Delegate)

        @CasePathable
        public enum View: Sendable {
            case onButtonSelect(WalletType)
            case cancelButtonPressed
            case openButtonPressed
        }

        @CasePathable
        public enum Delegate: Sendable {
            case connected
        }
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .view(.onButtonSelect(wallet)):
                state.selectedWallet = wallet
                return .run { _ in
                    sendAnalytics(.event(name: "walletSelected", properties: ["wallet": wallet.rawValue]))
                }

            case .view(.cancelButtonPressed):
                state.selectedWallet = nil
                return .none

            case .view(.openButtonPressed):
                guard let wallet = state.selectedWallet, state.connectWallet == nil else { return .none }
                state.selectedWallet = nil
                state.connectWallet = .init(wallet: wallet)
                return .send(.connectWallet(.presented(.connect)))

            case .connectWallet(.presented(.delegate(.connected))):
                return .send(.delegate(.connected))

            case .connectWallet, .delegate:
                return .none
            }
        }
        .ifLet(\.$connectWallet, action: \.connectWallet) {
            ConnectingWalletViewReducer()
        }
    }
}

@ViewAction(for: ConnectWalletFeature.self)
public struct ConnectWalletView: View {
  // MARK: - Properties
  @Bindable public var store: StoreOf<ConnectWalletFeature>
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  // MARK: - Initialization
  public init(store: StoreOf<ConnectWalletFeature>) {
    self.store = store
  }

  // MARK: - Body
  public var body: some View {
    NavigationStack {
      ZStack {

       BackgroundLinearGradient()

        VStack(alignment: .center) {

          Image("Background", bundle: .module)
            .resizable()
            .scaledToFit()

          Text("Connect Wallet", bundle: .module)
            .multilineTextAlignment(.center)
            .font(Font(FontName.poppinsBold, size: 24))
            .foregroundStyle(Color.neutral2)

          Spacer()

          ListView(didSelectButton: { send(.onButtonSelect($0), animation: reduceMotion ? nil : .easeInOut) })
            .frame(height: 350)
            .padding(.horizontal, 20)

        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.vertical)
      }
      .navigationDestination(
        item: $store.scope(\.connectWallet, action: \.connectWallet)
      ) { store in
        ConnectingWalletView(store: store)
          .navigationBarBackButtonHidden(true)
      }
    }
    .popup(
      isPresented: store.showPopup,
      confirmAction: {
        send(.openButtonPressed, animation: reduceMotion ? nil : .easeInOut)
      },
      cancelAction: {
        send(.cancelButtonPressed, animation: reduceMotion ? nil : .easeInOut)
      }
    )
  }
}

// MARK: - Preview
#Preview {
  ConnectWalletView(
    store: .init(
      initialState: .init(),
      reducer: { ConnectWalletFeature() }
    )
  )
}
