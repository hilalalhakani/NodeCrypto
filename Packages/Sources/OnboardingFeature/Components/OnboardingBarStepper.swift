import StyleGuide
import SwiftUI

struct OnboardingBarStepper: View {
    @Binding var currentStep: OnboardingStep

    var body: some View {
        HStack {
            ForEach(OnboardingStep.allCases, id: \.self) { step in
                Button {
                    currentStep = step
                } label: {
                    RoundedRectangle(cornerRadius: 4, style: .circular)
                        .foregroundStyle(step == currentStep ? Color.primary1 : Color.stepperInactive)
                        .frame(width: step == currentStep ? 24 : 12, height: 4)
                        .contentShape(Rectangle().inset(by: -4))
                }
                .buttonStyle(.plain)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Onboarding page", bundle: .module))
        .accessibilityValue(Text("\(currentStep.rawValue + 1)/\(OnboardingStep.allCases.count)"))
        .accessibilityAdjustableAction { pageAdjusted($0) }
    }

    private func pageAdjusted(_ direction: AccessibilityAdjustmentDirection) {
        switch direction {
        case .increment: currentStep.next()
        case .decrement: currentStep.previous()
        @unknown default: break
        }
    }
}

#Preview {
    @Previewable @State var currentStep = OnboardingStep.step1
    OnboardingBarStepper(currentStep: $currentStep)
}
