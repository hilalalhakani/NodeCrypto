import ComposableArchitecture
import Foundation
import SharedModels

@Reducer
public struct ItemDetailsFeature: Sendable {
    public init() {}

    @ObservableState
    public struct State: Equatable, Sendable {
        public var currency = "ETH"
        public var description = ""
        public var isFixedPrice = true
        public var isPutOnSale = true
        public var isUnlockOncePurchased = false
        public var label = ""
        public var price = ""
        public var royalties = "10"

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
        case delegate(Delegate)
        case view(View)

        @CasePathable
        public enum View: BindableAction, Sendable {
            case backButtonTapped
            case binding(BindingAction<State>)
            case fixedPriceTapped
            case liveAuctionTapped
            case nextButtonTapped
        }

        @CasePathable
        public enum Delegate: Sendable {
            case continueTapped(ListingDraft)
        }
    }

    @Dependency(\.dismiss) private var dismiss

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
