import Dependencies
import Foundation
import HomeFeature
import SwiftUI

public struct AddButton: View {
    let action: () -> Void
    @Dependency(\.haptics) var haptics

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        Button {
            haptics.impactOccurred(.medium)
            action()
        } label: {
            Label {
                Text("Create collectible", bundle: .module)
            } icon: {
                Image("Add", bundle: .module)
                    .padding(12)
                    .background(
                        Circle()
                            .foregroundStyle(Color.primary1)
                            .shadow(color: Color.primary1.opacity(0.3), radius: 4, x: 0, y: 2)
                    )
            }
        }
        .labelStyle(.iconOnly)
        .frame(width: 48, height: 48)
        .buttonStyle(ScaleButtonStyle())
    }
}

public struct ScaleButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.9 : 1.0)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

#Preview {
    AddButton() {}
}
