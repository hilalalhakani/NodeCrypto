import StyleGuide
import SwiftUI

public struct ExpandingMenuButton: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isExpanded = false
    @Binding private var selectedTitle: String
    private let titles: [String]
    private let bundle: Bundle

    public init(selectedTitle: Binding<String>, titles: [String], bundle: Bundle = .main) {
        self._selectedTitle = selectedTitle
        self.titles = titles
        self.bundle = bundle
    }

    public var body: some View {
        VStack(spacing: 4) {
            ForEach(isExpanded ? titles : [selectedTitle], id: \.self) { title in
                Button {
                    if isExpanded { selectedTitle = title }
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) {
                        isExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 40) {
                        Text(LocalizedStringKey(title), bundle: bundle)
                        Spacer()
                        if selectedTitle == title {
                            Image(systemName: "checkmark")
                                .accessibilityHidden(true)
                        }
                    }
                    .font(.custom(FontName.poppinsRegular.rawValue, size: 14))
                    .foregroundStyle(Color.neutral8)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(title == selectedTitle ? .isSelected : [])
            }
        }
        .fixedSize()
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .background(Color.glassDark, in: RoundedRectangle(cornerRadius: isExpanded ? 20 : 48))
        .padding(16)
        .frame(maxHeight: .infinity, alignment: .bottom)
    }
}
