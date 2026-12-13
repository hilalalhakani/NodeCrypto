import ComposableArchitecture
import StyleGuide
import SwiftUI

@Reducer
public struct OnboardingStepperFeature: Sendable {
    public init() {}

    @ObservableState
    public struct State: Equatable, Sendable {
        public var currentStep: OnboardingStep
        public var backwardButtonDisabled: Bool { currentStep.isFirst }
        public var forwardButtonDisabled: Bool { currentStep.isLast }

        public init(currentStep: OnboardingStep = .step1) {
            self.currentStep = currentStep
        }
    }

    public enum Action: Sendable {
        case backButtonTapped
        case nextButtonTapped
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .nextButtonTapped:
                state.currentStep.next()
            case .backButtonTapped:
                state.currentStep.previous()
            }
            return .none
        }
    }
}

struct OnboardingStepper: View {
    let store: StoreOf<OnboardingStepperFeature>

    var body: some View {
        HStack {
            Button {
                store.send(.backButtonTapped)
            } label: {
                Label {
                    Text("Previous onboarding page", bundle: .module)
                } icon: {
                    Image(systemName: "arrow.backward")
                }
            }
            .labelStyle(.iconOnly)
            .disabled(store.backwardButtonDisabled)

            Divider()
                .frame(width: 2, height: 24)

            Button {
                store.send(.nextButtonTapped)
            } label: {
                Label {
                    Text("Next onboarding page", bundle: .module)
                } icon: {
                    Image(systemName: "arrow.forward")
                }
            }
            .labelStyle(.iconOnly)
            .disabled(store.forwardButtonDisabled)
        }
        .buttonStyle(StepperButtonStyle())
        .frame(width: 154, height: 64)
        .background(Color.neutral8)
        .clipShape(.rect(cornerRadius: 16))
    }
}

private struct StepperButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .foregroundStyle(Color.neutral2.opacity(isEnabled && !configuration.isPressed ? 1 : 0.5))
    }
}

#Preview {
    OnboardingStepper(store: Store(initialState: .init()) { OnboardingStepperFeature() })
}
