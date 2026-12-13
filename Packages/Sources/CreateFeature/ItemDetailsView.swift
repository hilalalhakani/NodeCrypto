import ComposableArchitecture
import SharedViews
import StyleGuide
import SwiftUI

@ViewAction(for: ItemDetailsFeature.self)
public struct ItemDetailsView: View {
    // MARK: - Properties
    @Bindable public var store: StoreOf<ItemDetailsFeature>

    enum Field: Hashable {
        case label, description, price
    }

    @FocusState private var focusedField: Field?

    // MARK: - Initialization
    public init(store: StoreOf<ItemDetailsFeature>) {
        self.store = store
    }

    // MARK: - Body
    public var body: some View {
        ZStack {
            Color.neutral8
                .ignoresSafeArea()
                .onTapGesture {
                    focusedField = nil
                }

            VStack(spacing: 0) {
                CreateTopBar(
                    isNextButtonEnabled: store.canContinue,
                    onBack: { send(.backButtonTapped) },
                    onNext: { send(.nextButtonTapped) }
                )

                BottomSheetBackground(cornerRadius: 32) {
                    VStack(alignment: .leading, spacing: 32) {
                        ItemDetailsHeader()

                        LabelFieldSection(
                            text: $store.label,
                            focusedField: $focusedField
                        )

                        DescriptionFieldSection(
                            text: $store.description,
                            focusedField: $focusedField
                        )

                        PriceTypeSelector(
                            isFixedPrice: store.isFixedPrice,
                            onFixedPrice: { send(.fixedPriceTapped) },
                            onLiveAuction: { send(.liveAuctionTapped) }
                        )

                        PricingGridSection(
                            isFixedPrice: store.isFixedPrice,
                            price: $store.price,
                            currency: $store.currency,
                            royalties: $store.royalties,
                            focusedField: $focusedField
                        )

                        TogglesSection(
                            isUnlockOncePurchased: $store.isUnlockOncePurchased,
                            isPutOnSale: $store.isPutOnSale
                        )
                    }
                    .padding(24)
                    .scrollDismissesKeyboard(.interactively)
                }
            }
        }
        #if canImport(UIKit)
        .navigationBarHidden(true)
        #endif
    }
}

// MARK: - Subviews

struct ItemDetailsHeader: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text("2")
                    .font(Font(.poppinsBold, size: 12))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Color.neutral2)
                    .clipShape(Circle())

                Text("Item details", bundle: .module)
                    .font(Font(.poppinsBold, size: 16))
                    .foregroundStyle(Color.neutral2)
                    .lineLimit(1)
            }
            Text("Describe your item", bundle: .module)
                .font(Font(.poppinsRegular, size: 12))
                .foregroundStyle(Color.neutral4)
                .padding(.leading, 32)
        }
    }
}

struct LabelFieldSection: View {
    @Binding var text: String
    @FocusState.Binding var focusedField: ItemDetailsView.Field?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("LABEL", bundle: .module)
                .font(Font(.poppinsBold, size: 12))
                .foregroundStyle(Color.neutral5)

            TextField(text: $text) { Text("For example, Redeemable Bitcoin Card", bundle: .module) }
                .focused($focusedField, equals: .label)
                .font(Font(.poppinsRegular, size: 14))
                .foregroundStyle(Color.neutral4)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.neutral8)
                .cornerRadius(12)
        }
    }
}

struct DescriptionFieldSection: View {
    @Binding var text: String
    @FocusState.Binding var focusedField: ItemDetailsView.Field?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("DESCRIPTION", bundle: .module)
                .font(Font(.poppinsBold, size: 12))
                .foregroundStyle(Color.neutral5)

            TextField(text: $text, axis: .vertical) { Text("Describe what makes this item unique", bundle: .module) }
                .focused($focusedField, equals: .description)
                .font(Font(.poppinsRegular, size: 14))
                .foregroundStyle(Color.neutral4)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(height: 96, alignment: .topLeading)
                .background(Color.neutral8)
                .cornerRadius(12)
        }
    }
}

struct PriceTypeSelector: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let isFixedPrice: Bool
    let onFixedPrice: () -> Void
    let onLiveAuction: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onFixedPrice) {
                Text("Fixed price", bundle: .module)
                    .font(Font(.dmSansBold, size: 14))
                    .foregroundStyle(isFixedPrice ? Color.neutral8 : .neutral2)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(isFixedPrice ? Color.neutral2 : Color.neutral6)
                    .cornerRadius(90)
            }
            .accessibilityAddTraits(isFixedPrice ? .isSelected : [])

            Button(action: onLiveAuction) {
                Text("Live auction", bundle: .module)
                    .font(Font(.dmSansBold, size: 14))
                    .foregroundStyle(!isFixedPrice ? Color.neutral8 : .neutral2)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(!isFixedPrice ? Color.neutral2 : Color.neutral6)
                    .cornerRadius(90)
            }
            .accessibilityAddTraits(isFixedPrice ? [] : .isSelected)
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: isFixedPrice)
    }
}

struct PricingGridSection: View {
    let isFixedPrice: Bool
    @Binding var price: String
    @Binding var currency: String
    @Binding var royalties: String
    @FocusState.Binding var focusedField: ItemDetailsView.Field?

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 12) {
                Text(isFixedPrice ? "FIXED PRICE" : "STARTING PRICE", bundle: .module)
                    .font(Font(.poppinsBold, size: 12))
                    .foregroundStyle(Color.neutral5)

                HStack {
                    TextField("1", text: $price)
                        .accessibilityLabel(Text(isFixedPrice ? "FIXED PRICE" : "STARTING PRICE", bundle: .module))
                        .focused($focusedField, equals: .price)
                        .font(Font(.poppinsBold, size: 14))
                        .foregroundStyle(Color.neutral2)
                        #if canImport(UIKit)
                        .keyboardType(.decimalPad)
                        #endif
                        .layoutPriority(0)

                    Menu {
                        Button(action: { currency = "ETH" }) { Text("Ethereum") }
                        Button(action: { currency = "BTC" }) { Text("Bitcoin") }
                        Button(action: { currency = "LTC" }) { Text("Litecoin") }
                        Button(action: { currency = "SOL" }) { Text("Solana") }
                        Button(action: { currency = "USDC" }) { Text("USDC") }
                        Button(action: { currency = "USDT" }) { Text("Tether") }
                    } label: {
                        HStack(spacing: 4) {
                            if currency == "ETH" {
                                Image("ETH", bundle: .module)
                                    .resizable()
                                    .frame(width: 14, height: 14)
                                    .foregroundStyle(Color.primary4)
                            }

                            Text(currency)
                                .font(Font(.poppinsBold, size: 14))
                                .foregroundStyle(Color.primary4)
                                .fixedSize()
                            Image(systemName: "chevron.down")
                                .foregroundStyle(Color.primary4)
                                .font(.system(size: 10))
                        }
                    }
                    .accessibilityLabel(Text("Currency", bundle: .module))
                    .accessibilityValue(Text(verbatim: currency))
                    .layoutPriority(1)
                }
                .padding(.vertical, 12)
                .padding(.leading, 16)
                .padding(.trailing, 12)
                .background(Color.neutral8)
                .cornerRadius(12)
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("ROYALTIES", bundle: .module)
                    .font(Font(.poppinsBold, size: 12))
                    .foregroundStyle(Color.neutral5)

                Menu {
                    Button("0%", action: { royalties = "0" })
                    Button("5%", action: { royalties = "5" })
                    Button("10%", action: { royalties = "10" })
                    Button("15%", action: { royalties = "15" })
                    Button("20%", action: { royalties = "20" })
                    Button("25%", action: { royalties = "25" })
                } label: {
                    HStack(spacing: 4) {
                        Text("\(royalties)%")
                            .font(Font(.poppinsBold, size: 14))
                            .foregroundStyle(Color.neutral2)
                        Spacer()
                        Image(systemName: "chevron.down")
                            .foregroundStyle(Color.neutral2)
                            .font(.system(size: 10))
                    }
                }
                .accessibilityLabel(Text("ROYALTIES", bundle: .module))
                .accessibilityValue(Text("\(royalties)%"))
                .padding(.vertical, 12)
                .padding(.leading, 16)
                .padding(.trailing, 12)
                .background(Color.neutral8)
                .cornerRadius(12)
            }
        }
    }
}

struct TogglesSection: View {
    @Binding var isUnlockOncePurchased: Bool
    @Binding var isPutOnSale: Bool

    var body: some View {
        VStack(spacing: 32) {
            ToggleRow(
                title: "Unlock once purchased",
                subtitle: "Content will be unlocked after successful transaction",
                isOn: $isUnlockOncePurchased
            )

            ToggleRow(
                title: "Put on sale",
                subtitle: "You’ll receive bids on this item",
                isOn: $isPutOnSale
            )
        }
    }
}

fileprivate struct ToggleRow: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title, bundle: .module)
                    .font(Font(.poppinsBold, size: 16))
                    .foregroundStyle(Color.neutral2)
                Text(subtitle, bundle: .module)
                    .font(Font(.poppinsRegular, size: 12))
                    .foregroundStyle(Color.neutral4)
            }
            Spacer()
            Toggle(isOn: $isOn) { Text(title, bundle: .module) }
                .labelsHidden()
                .tint(Color.primary1)
        }
    }
}
