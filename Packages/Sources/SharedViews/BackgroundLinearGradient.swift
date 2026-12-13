import SwiftUI

public struct BackgroundLinearGradient: View {
    private let colors: [Color]

    public init(colors: [Color]) {
        self.colors = colors
    }

    public var body: some View {
        LinearGradient(
            stops: colors.enumerated().map { index, color in
                Gradient.Stop(
                    color: color,
                    location: 0.5 + 0.5 * CGFloat(index) / CGFloat(max(1, colors.count - 1))
                )
            },
            startPoint: .topTrailing,
            endPoint: .bottomLeading
        )
    }
}
