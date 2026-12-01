import ComposableArchitecture
import StyleGuide
import TCAHelpers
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

    @CasePathable
    public enum Action: TCAFeatureAction, Sendable {
        case view(ViewAction)
        case `internal`(InternalAction)
        case delegate(DelegateAction)
    }

    @CasePathable
    public enum InternalAction: Sendable {}

    @CasePathable
    public enum DelegateAction: Sendable {}

    @CasePathable
    public enum ViewAction: Sendable {
        case onBackwardButtonPress
        case onForwardButtonPress
    }

    public var body: some Reducer<State, Action> {
        Reduce { state, action in
            switch action {
            case .view(.onForwardButtonPress):
                state.currentStep.next()
            case .view(.onBackwardButtonPress):
                state.currentStep.previous()
            case .delegate, .internal:
                break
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
                store.send(.view(.onBackwardButtonPress))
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
                store.send(.view(.onForwardButtonPress))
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
