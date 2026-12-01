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
        case onBackwardButtonPress
        case onForwardButtonPress
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .onForwardButtonPress:
                state.currentStep.next()
            case .onBackwardButtonPress:
                state.currentStep.previous()
            }
            return .none
        }
    }
}

struct OnboardingStepper: View {
    let store: StoreOf<OnboardingStepperFeature>

    init(store: StoreOf<OnboardingStepperFeature>) {
        self.store = store
    }

    var body: some View {
        HStack {
            Button {
                store.send(.onBackwardButtonPress)
            } label: {
                Label {
                    Text("Previous onboarding page", bundle: .module)
                } icon: {
                    Image(systemName: "arrow.backward")
                }
            }
            .labelStyle(.iconOnly)
            .frame(maxWidth: .infinity)
            .disabled(store.backwardButtonDisabled)
            .buttonStyle(
                StepperButtonStyle(isDisabled: store.backwardButtonDisabled)
            )

            Divider()
                .frame(width: 2, height: 24)

            Button {
                store.send(.onForwardButtonPress)
            } label: {
                Label {
                    Text("Next onboarding page", bundle: .module)
                } icon: {
                    Image(systemName: "arrow.forward")
                }
            }
            .labelStyle(.iconOnly)
            .frame(maxWidth: .infinity)
            .disabled(store.forwardButtonDisabled)
            .buttonStyle(
                StepperButtonStyle(isDisabled: store.forwardButtonDisabled)
            )
        }
        .frame(width: 154, height: 64)
        .background(Color.neutral8)
        .clipShape(.rect(cornerRadius: 16))
    }
}

#if DEBUG
    #Preview("Dark") {
        OnboardingStepper(
            store: .init(
                initialState: .init(),
                reducer: { OnboardingStepperFeature() }
            )
        )
        .preferredColorScheme(.dark)
    }

    #Preview("Light") {
        OnboardingStepper(
            store: .init(
                initialState: .init(),
                reducer: { OnboardingStepperFeature() }
            )
        )
        .preferredColorScheme(.light)
    }
#endif
