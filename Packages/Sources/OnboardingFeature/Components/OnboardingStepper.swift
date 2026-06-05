import ComposableArchitecture
import StyleGuide
import TCAHelpers
import SwiftUI

@Reducer
public struct OnboardingStepperFeature: Sendable {
    @Shared(.currentStep) var currentStep: OnboardingStep = .step1
    public init() {}

    @ObservableState
    public struct State: Equatable, Sendable {
        public var backwardButtonDisabled = true
        public var forwardButtonDisabled = false

        public init(currentStep: OnboardingStep = .step1) {
            updateButtonAvailability(currentStep: currentStep)
        }

        mutating func updateButtonAvailability(currentStep: OnboardingStep) {
            backwardButtonDisabled = currentStep.isFirst
            forwardButtonDisabled = currentStep.isLast
        }
    }

    @CasePathable
    public enum Action: TCAFeatureAction, Sendable {
        case view(ViewAction)
        case `internal`(InternalAction)
        case delegate(DelegateAction)
    }

    @CasePathable
    public enum InternalAction: Sendable {
        case currentStepChanged(OnboardingStep)
    }

    @CasePathable
    public enum DelegateAction: Sendable {}

    @CasePathable
    public enum ViewAction: Sendable {
        case onAppear
        case onBackwardButtonPress
        case onForwardButtonPress
    }

    public var body: some Reducer<State, Action> {
        Reduce { state, action in
            switch action {
            case let .view(viewAction):
                switch viewAction {
                case .onForwardButtonPress:
                    if !currentStep.isLast {
                        $currentStep.withLock({ $0.next() })
                    }
                    state.updateButtonAvailability(currentStep: currentStep)
                    return .none

                case .onBackwardButtonPress:
                    if !currentStep.isFirst {
                        $currentStep.withLock({ $0.previous() })
                    }
                    state.updateButtonAvailability(currentStep: currentStep)
                    return .none

                case .onAppear:
                    state.updateButtonAvailability(currentStep: currentStep)
                    return .none
                }

            case .delegate:
                return .none

            case let .internal(.currentStepChanged(step)):
                state.updateButtonAvailability(currentStep: step)
                return .none
            }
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
        .task {
            store.send(.view(.onAppear))
        }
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
