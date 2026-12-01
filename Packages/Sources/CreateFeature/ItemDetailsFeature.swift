import ComposableArchitecture
import Foundation
import SharedModels

@Reducer
public struct ItemDetailsFeature: Sendable {
    public init() {}

    @ObservableState
    public struct State: Equatable, Sendable {
        public var label: String = ""
        public var description: String = ""
        public var isFixedPrice: Bool = true // false for Live auction
        public var price: String = ""
        public var currency: String = "ETH"
        public var royalties: String = "10"
        public var isUnlockOncePurchased: Bool = false
        public var isPutOnSale: Bool = true
        public init() {}

        var normalizedPrice: String {
            price.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        }

        var canContinue: Bool {
            guard !label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
            guard isPutOnSale else { return true }
            let number = normalizedPrice
            return number.range(of: #"^(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)$"#, options: .regularExpression) != nil
                && (Decimal(string: number, locale: Locale(identifier: "en_US_POSIX")) ?? 0) > 0
        }
    }

    public enum Action: ViewAction, Sendable {
        case view(View)
        case delegate(Delegate)

        @CasePathable
        public enum View: BindableAction, Sendable {
            case binding(BindingAction<State>)
            case backButtonTapped
            case nextButtonTapped
            case fixedPriceTapped
            case liveAuctionTapped
        }

        @CasePathable
        public enum Delegate: Sendable {
            case continueTapped(ListingDraft)
        }
    }

    @Dependency(\.dismiss) var dismiss

    public var body: some ReducerOf<Self> {
        BindingReducer(action: \.view)
        Reduce { state, action in
            switch action {
            case .view(.backButtonTapped):
                return .run { _ in await dismiss() }

            case .view(.nextButtonTapped):
                guard state.canContinue else { return .none }
                let draft = ListingDraft(
                    name: state.label.trimmingCharacters(in: .whitespacesAndNewlines),
                    description: state.description,
                    price: state.isPutOnSale ? state.normalizedPrice : "",
                    currency: state.currency,
                    royalties: state.royalties,
                    isFixedPrice: state.isFixedPrice,
                    isUnlockOncePurchased: state.isUnlockOncePurchased,
                    isPutOnSale: state.isPutOnSale,
                    collectionID: ""
                )
                return .send(.delegate(.continueTapped(draft)))

            case .view(.fixedPriceTapped):
                state.isFixedPrice = true
                return .none

            case .view(.liveAuctionTapped):
                state.isFixedPrice = false
                return .none

            case .view(.binding), .delegate:
                return .none
            }
        }
    }
}
