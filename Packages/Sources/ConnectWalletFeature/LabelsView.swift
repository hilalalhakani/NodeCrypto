import StyleGuide
import SwiftUI

struct LabelsView: View {
    var body: some View {
        Text("Choose a demo wallet to explore the marketplace on this device.", bundle: .module)
            .font(Font(FontName.poppinsRegular, size: 12))
            .foregroundStyle(Color.neutral4)
            .multilineTextAlignment(.center)
    }
}
