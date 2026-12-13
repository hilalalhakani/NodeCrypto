import Foundation
import ComposableArchitecture

@CasePathable
public enum WalletType: String, CaseIterable, Sendable {
  case rainbow
  case coinbase
  case metamask
}
