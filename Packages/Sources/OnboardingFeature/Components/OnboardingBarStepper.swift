import SwiftUI
import StyleGuide

struct OnboardingBarStepper: View {
    let numberOfSteps: Int

    @Binding var currentStep: OnboardingStep

    var body: some View {
        HStack {
            ForEach(Array(OnboardingStep.allCases.prefix(numberOfSteps)), id: \.self) { step in
                Button(
                    action: {
                        currentStep = step
                    },
                    label: {
                        RoundedRectangle(cornerRadius: 4, style: .circular)
                    }
                )
                .animation(.easeIn, value: currentStep)
                .accessibilityLabel(
                    Text("Onboarding page", bundle: .module)
                )
                .accessibilityValue(
                    step == currentStep
                        ? Text("Current page", bundle: .module)
                        : Text("\(step.rawValue + 1)/\(numberOfSteps)")
                )
                .buttonStyle(
                    StepperBarButtonStyle(
                        selectedIndex: $currentStep.wrappedValue.rawValue,
                        currentIndex: step.rawValue
                    ))
            }
        }
    }
}

#if DEBUG

#Preview {

    struct Preview: View {
        @State var currentStep = OnboardingStep.step1
        var body: some View {
            OnboardingBarStepper(numberOfSteps: 4, currentStep: $currentStep)
        }
    }

    return Preview()
        .preferredColorScheme(.dark)
}

#endif
