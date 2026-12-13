import StyleGuide
import SwiftUI

public struct ExpandingMenuButton<Selection: Hashable>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isExpanded = false
    @Binding private var selection: Selection
    private let options: [Selection]
    private let bundle: Bundle
    private let title: (Selection) -> LocalizedStringKey

    public init(
        selection: Binding<Selection>,
        options: [Selection],
        bundle: Bundle = .main,
        title: @escaping (Selection) -> LocalizedStringKey
    ) {
        self._selection = selection
        self.options = options
        self.bundle = bundle
        self.title = title
    }

    public var body: some View {
        VStack(spacing: 4) {
            ForEach(isExpanded ? options : [selection], id: \.self) { option in
                Button {
                    optionTapped(option)
                } label: {
                    HStack(spacing: 40) {
                        Text(title(option), bundle: bundle)
                        Spacer()
                        if selection == option {
                            Image(systemName: "checkmark")
                                .accessibilityHidden(true)
                        }
                    }
                    .font(Font(.poppinsRegular, size: 14))
                    .foregroundStyle(Color.neutral8)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(option == selection ? .isSelected : [])
            }
        }
        .fixedSize()
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .background(Color.glassDark, in: RoundedRectangle(cornerRadius: isExpanded ? 20 : 48))
        .padding(16)
        .frame(maxHeight: .infinity, alignment: .bottom)
    }

    private func optionTapped(_ option: Selection) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) {
            if isExpanded { selection = option }
            isExpanded.toggle()
        }
    }
}
