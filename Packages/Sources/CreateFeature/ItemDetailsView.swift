import ComposableArchitecture
import StyleGuide
import SwiftUI
import SharedViews

@ViewAction(for: ItemDetailsFeature.self)
public struct ItemDetailsView: View {
    // MARK: - Properties
    @Bindable public var store: StoreOf<ItemDetailsFeature>

    enum Field: Hashable {
        case label, description, price
    }

    @FocusState fileprivate var focusedField: Field?

    // MARK: - Initialization
    public init(store: StoreOf<ItemDetailsFeature>) {
        self.store = store
    }

    // MARK: - Body
    public var body: some View {
        ZStack {
            Color.neutral8
                .edgesIgnoringSafeArea(.all)
                .onTapGesture {
                    focusedField = nil
                }

            VStack(spacing: 0) {
                ItemDetailsTopBar(
                    canContinue: store.canContinue,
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

struct ItemDetailsTopBar: View {
    let canContinue: Bool
    let onBack: () -> Void
    let onNext: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Button(action: onBack) {
              Circle()
                .foregroundColor(Color.neutral6)
                .frame(width: 32, height: 32)
                .overlay {
                    Image(systemName: "chevron.backward")
                        .resizable()
                        .foregroundStyle(Color.neutral2)
                        .frame(width: 7, height: 12)
                        .font(.headline)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Back", bundle: .module))

            Text("New collectible", bundle: .module)
                .font(Font(FontName.poppinsBold, size: 12))
                .foregroundColor(.neutral1)
            Spacer()
            Button(action: onNext) {
                Text("Next", bundle: .module)
                    .font(Font(FontName.poppinsBold, size: 12))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color.primary1)
                    .cornerRadius(90)
            }
            .disabled(!canContinue)
            .opacity(canContinue ? 1 : 0.5)
        }
        .padding(.horizontal, 24)
        .padding(.top, 56)
        .padding(.bottom, 20)
    }
}

struct ItemDetailsHeader: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text("2")
                    .font(Font(FontName.poppinsBold, size: 12))
                    .foregroundColor(.white)
                    .frame(width: 24, height: 24)
                    .background(Color.neutral2)
                    .clipShape(Circle())
                
                Text("Item details", bundle: .module)
                    .font(Font(FontName.poppinsBold, size: 16))
                    .foregroundColor(.neutral2)
                    .lineLimit(1)
            }
            Text("Describe your item", bundle: .module)
                .font(Font(FontName.poppinsRegular, size: 12))
                .foregroundColor(.neutral4)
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
                .font(Font(FontName.poppinsBold, size: 12))
                .foregroundColor(.neutral5)
            
            TextField(text: $text) { Text("For example, Redeemable Bitcoin Card", bundle: .module) }
                .focused($focusedField, equals: .label)
                .font(Font(FontName.poppinsRegular, size: 14))
                .foregroundColor(.neutral4)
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
                .font(Font(FontName.poppinsBold, size: 12))
                .foregroundColor(.neutral5)
            
            TextField(text: $text, axis: .vertical) { Text("Describe what makes this item unique", bundle: .module) }
                .focused($focusedField, equals: .description)
                .font(Font(FontName.poppinsRegular, size: 14))
                .foregroundColor(.neutral4)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(height: 96, alignment: .topLeading)
                .background(Color.neutral8)
                .cornerRadius(12)
        }
    }
}

struct PriceTypeSelector: View {
    let isFixedPrice: Bool
    let onFixedPrice: () -> Void
    let onLiveAuction: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onFixedPrice) {
                Text("Fixed price", bundle: .module)
                    .font(Font(FontName.dmSansBold, size: 14))
                    .foregroundColor(isFixedPrice ? Color.neutral8 : .neutral2)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(isFixedPrice ? Color.neutral2 : Color.neutral6)
                    .cornerRadius(90)
            }
            
            Button(action: onLiveAuction) {
                Text("Live auction", bundle: .module)
                    .font(Font(FontName.dmSansBold, size: 14))
                    .foregroundColor(!isFixedPrice ? Color.neutral8 : .neutral2)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(!isFixedPrice ? Color.neutral2 : Color.neutral6)
                    .cornerRadius(90)
            }
        }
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
                    .font(Font(FontName.poppinsBold, size: 12))
                    .foregroundColor(.neutral5)
                
                HStack {
                    TextField("1", text: $price)
                        .focused($focusedField, equals: .price)
                        .font(Font(FontName.poppinsBold, size: 14))
                        .foregroundColor(.neutral2)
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
                                    .foregroundColor(.primary4)
                            }
                            
                            Text(currency)
                                .font(Font(FontName.poppinsBold, size: 14))
                                .foregroundColor(.primary4)
                                .fixedSize()
                            Image(systemName: "chevron.down")
                                .foregroundColor(.primary4)
                                .font(.system(size: 10))
                        }
                    }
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
                    .font(Font(FontName.poppinsBold, size: 12))
                    .foregroundColor(.neutral5)
                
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
                            .font(Font(FontName.poppinsBold, size: 14))
                            .foregroundColor(.neutral2)
                        Spacer()
                        Image(systemName: "chevron.down")
                            .foregroundColor(.neutral2)
                            .font(.system(size: 10))
                    }
                }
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
                    .font(Font(FontName.poppinsBold, size: 16))
                    .foregroundColor(.neutral2)
                Text(subtitle, bundle: .module)
                    .font(Font(FontName.poppinsRegular, size: 12))
                    .foregroundColor(.neutral4)
            }
            Spacer()
            Toggle(isOn: $isOn) { Text(title, bundle: .module) }
                .labelsHidden()
                .tint(Color.primary1)
        }
    }
}
