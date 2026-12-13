import StyleGuide
import SwiftUI

struct WalletConfirmation: View {
    let confirm: () -> Void
    let cancel: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            Color.neutral1
                .opacity(colorScheme == .dark ? 0.75 : 0.5)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Text("Open this local demo wallet?", bundle: .module)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.neutral2)
                    .font(Font(.poppinsRegular, size: 12))
                    .frame(width: 215)
                    .padding(.bottom, 20)

                Button(action: confirm) {
                    Text("Open", bundle: .module)
                        .font(Font(.dmSansBold, size: 14))
                        .frame(width: 160)
                }
                .clipShape(Capsule())
                .buttonStyle(.borderedProminent)
                .foregroundStyle(.white)
                .tint(Color.primary1)
                .padding(.bottom, 12)

                Button(action: cancel) {
                    Text("Cancel", bundle: .module)
                        .font(Font(.dmSansBold, size: 14))
                        .frame(width: 160)
                }
                .clipShape(Capsule())
                .buttonStyle(.borderedProminent)
                .foregroundStyle(Color.neutral2)
                .tint(.clear)
                .overlay {
                    RoundedRectangle(cornerRadius: 90, style: .circular)
                        .inset(by: 1)
                        .stroke(Color.connectWalletCancelBorder)
                }
            }
            .padding(32)
            .background(Color.connectWalletAlertBackground, in: .rect(cornerRadius: 32, style: .circular))
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape) { cancel() }
        }
    }
}
