import SharedModels
import StyleGuide
import SwiftUI

struct WalletList: View {
    let walletSelected: (WalletType) -> Void

    var body: some View {
        RoundedRectangle(cornerRadius: 32, style: .circular)
            .foregroundStyle(Color.neutral8)
            .overlay {
                ScrollView {
                    VStack {
                        Text("Choose your wallet", bundle: .module)
                            .foregroundStyle(Color.neutral2)
                            .font(Font(.poppinsRegular, size: 16))

                        Text("Choose a demo wallet to explore the marketplace on this device.", bundle: .module)
                            .font(Font(.poppinsRegular, size: 12))
                            .foregroundStyle(Color.neutral4)
                            .multilineTextAlignment(.center)

                        VStack(spacing: 8) {
                            ForEach(WalletType.allCases, id: \.self) { wallet in
                                Button {
                                    walletSelected(wallet)
                                } label: {
                                    HStack {
                                        Label {
                                            Text(wallet.title, bundle: .module)
                                                .font(Font(.poppinsBold, size: 18))
                                        } icon: {
                                            Image(wallet.rawValue, bundle: .module)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .accessibilityHidden(true)
                                    }
                                    .foregroundStyle(Color.neutral2)
                                }
                                .buttonStyle(WalletButtonStyle())
                            }
                        }
                    }
                }
                .padding(24)
            }
    }
}

private struct WalletButtonStyle: ButtonStyle {
    @ScaledMetric private var buttonHeight: CGFloat = 64

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal)
            .frame(minHeight: buttonHeight)
            .background(configuration.isPressed ? Color.highlightedButtonSelected : .clear, in: .rect(cornerRadius: 16))
            .contentShape(Rectangle())
    }
}

private extension WalletType {
    var title: LocalizedStringKey {
        switch self {
        case .coinbase: "Coinbase"
        case .metamask: "MetaMask"
        case .rainbow: "Rainbow"
        }
    }
}
