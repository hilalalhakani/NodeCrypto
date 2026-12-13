import StyleGuide
import SwiftUI

public struct BottomSheetBackground<Content: View>: View {
    let cornerRadius: CGFloat
    let content: Content

    public init(cornerRadius: CGFloat = 32, @ViewBuilder content: () -> Content) {
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    public var body: some View {
        Color.connectWalletGradient1.opacity(0.2)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipShape(.rect(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius))
            .ignoresSafeArea(edges: [.bottom])
            .overlay {
                ScrollView {
                    content
                }
            }
    }
}
