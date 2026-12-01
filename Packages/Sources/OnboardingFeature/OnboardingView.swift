import SwiftUI
import SharedViews
import ComposableArchitecture
import TCAHelpers
import StyleGuide

@Reducer
public struct OnboardingFeature: Sendable {
    public init() {}

    // MARK: - State
    @ObservableState
    public struct State: Equatable, Sendable {
        public var onboardingStepper: OnboardingStepperFeature.State
        public var currentStep: OnboardingStep { onboardingStepper.currentStep }

        public init(currentStep: OnboardingStep = .step1) {
            onboardingStepper = .init(currentStep: currentStep)
        }
    }

    // MARK: - Action
    @CasePathable
    public enum Action: TCAFeatureAction {
        case view(ViewAction)
        case `internal`(InternalAction)
        case delegate(DelegateAction)
    }

    @CasePathable
    public enum InternalAction {}

    @CasePathable
    public enum DelegateAction {
        case onGetStartedButtonPressed
    }

    @CasePathable
    public enum ViewAction {
        case onSelectedIndexChange(OnboardingStep)
        case onSkipButtonPressed
        case onGetStartedButtonPressed
        case onboardingStepper(OnboardingStepperFeature.Action)
    }

    // MARK: - Reducer
    public var body: some Reducer<State, Action> {
        AnalyticsReducer { _, action in
            switch action {
            case let .view(viewAction):
                switch viewAction {
                case .onSkipButtonPressed:
                    return .event(name: "onSkipButtonPressed", properties: [:])

                case .onGetStartedButtonPressed:
                    return .event(name: "onGetStartedButtonPressed", properties: [:])

                default:
                    return .none
                }

            default:
                return .none
            }
        }

        NestedAction(\.view) { state, viewAction in
            switch viewAction {
            case .onboardingStepper:
                return .none

            case .onSkipButtonPressed:
                state.onboardingStepper.currentStep = .step4
                return .none

            case let .onSelectedIndexChange(step):
                state.onboardingStepper.currentStep = step
                return .none

            case .onGetStartedButtonPressed:
                return .send(.delegate(.onGetStartedButtonPressed))
            }
        }

        Scope(state: \.onboardingStepper, action: \.view.onboardingStepper) {
            OnboardingStepperFeature()
        }
    }
}

public struct OnboardingView: View {
    // MARK: - Properties
    let store: StoreOf<OnboardingFeature>
    private var currentStep: OnboardingStep { store.currentStep }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .headline) private var buttonFontSize = 16

    // MARK: - Initialization
    public init(
        store: StoreOf<OnboardingFeature> = .init(initialState: .init()) {
            OnboardingFeature()
        }
    ) {
        self.store = store
    }

    // MARK: - Body
    public var body: some View {
        let page = currentStep.value()
        ZStack(alignment: .center) {
            BackgroundLinearGradient(
                colors: page.gradientColors
            )
            .ignoresSafeArea()

            VStack {
                HStack {
                    SkipButton(action: {
                        store.send(.view(.onSkipButtonPressed))
                    })

                    Spacer()

                    OnboardingBarStepper(
                        numberOfSteps: OnboardingStep.allCases.count,
                        currentStep: .init(
                            get: { currentStep },
                            set: { store.send(.view(.onSelectedIndexChange($0))) }
                        )
                    )
                }
                .frame(maxWidth: .infinity)

                VStack {
                    BackgroundImage(imageName: page.imageName)
                    OnboardingLabels(title: page.title, subtitle: page.subtitle)
                }
                .id(currentStep)
                .transition(contentTransition)

                Spacer()
                    .frame(height: 75)

                Group {
                    if !currentStep.isLast {
                        OnboardingStepper(
                            store: self.store.scope(
                                state: \.onboardingStepper,
                                action: \.view.onboardingStepper
                            )
                        )
                    }
                    else {
                        Button(
                            action: {
                                store.send(.view(.onGetStartedButtonPressed))
                            },
                            label: {
                                Text("Get started now", bundle: .module)
                                    .padding(.horizontal, 32)
                                    .padding(.vertical, 16)
                            }
                        )
                        .buttonStyle(.borderedProminent)
                        .font(Font(FontName.dmSansBold, size: buttonFontSize))
                        .tint(Color.primary1)
                        .clipShape(Capsule())
                    }
                }
                .padding(.bottom, 40)
            }
            .padding([.horizontal, .top])
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(reduceMotion ? nil : .easeIn, value: currentStep)
        }
    }

    private var contentTransition: AnyTransition {
        if reduceMotion {
            .opacity
        } else {
            AnyTransition.asymmetric(
                insertion: .offset(x: 0, y: 50),
                removal: .offset(x: 0, y: -50)
            )
            .combined(with: .opacity)
        }
    }
}

// MARK: - Subviews
struct BackgroundImage: View {
    let imageName: ImageResource

    var body: some View {
        Image(imageName)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(maxWidth: .infinity, alignment: .center)
            .accessibilityHidden(true)
    }
}

struct OnboardingLabels: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    @ScaledMetric(relativeTo: .largeTitle) private var titleFontSize = 40
    @ScaledMetric(relativeTo: .body) private var subtitleFontSize = 14

    var body: some View {
        VStack(spacing: 12) {
            Text(title, bundle: .module)
                .font(Font(FontName.dmSansBold, size: titleFontSize))
                .foregroundStyle(Color.neutral2)

            Text(subtitle, bundle: .module)
                .font(Font(FontName.poppinsRegular, size: subtitleFontSize))
                .foregroundStyle(Color.neutral2)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Preview
#Preview {
    OnboardingView()
}
