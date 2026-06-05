import Foundation
import SwiftUI
import StyleGuide

struct SkipButton: View {
    let action: () -> Void
    @ScaledMetric(relativeTo: .subheadline) private var fontSize = 14

    var body: some View {
        Button(action: action) {
            Text("Skip", bundle: .module)
                .font(.init(.dmSansBold, size: fontSize))
        }
        .foregroundStyle(Color.neutral2)
        .buttonStyle(.borderedProminent)
        .tint(.skipButtonTint)
    }
}

#Preview {
    SkipButton() {}
}
