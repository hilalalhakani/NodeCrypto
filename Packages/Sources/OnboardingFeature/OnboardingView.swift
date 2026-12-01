import SwiftUI
import SharedViews
import ComposableArchitecture
import AnalyticsClient
import StyleGuide

@Reducer
public struct OnboardingFeature: Sendable {
    @Dependency(\.analyticsClient.sendAnalytics) var sendAnalytics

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

    public enum Action: ViewAction, Sendable {
        case onboardingStepper(OnboardingStepperFeature.Action)
        case view(View)
        case delegate(Delegate)

        @CasePathable
        public enum View: Sendable {
            case onSelectedIndexChange(OnboardingStep)
            case onSkipButtonPressed
            case onGetStartedButtonPressed
        }

        @CasePathable
        public enum Delegate: Sendable {
            case onGetStartedButtonPressed
        }
    }

    public var body: some ReducerOf<Self> {
        Scope(\.onboardingStepper, action: \.onboardingStepper) {
            OnboardingStepperFeature()
        }
        Reduce { state, action in
            switch action {
            case .view(.onSkipButtonPressed):
                state.onboardingStepper.currentStep = .step4
                return .run { _ in sendAnalytics(.event(name: "onSkipButtonPressed")) }

            case let .view(.onSelectedIndexChange(step)):
                state.onboardingStepper.currentStep = step
                return .none

            case .view(.onGetStartedButtonPressed):
                return .run { send in
                    sendAnalytics(.event(name: "onGetStartedButtonPressed"))
                    await send(.delegate(.onGetStartedButtonPressed))
                }

            case .onboardingStepper, .delegate:
                return .none
            }
        }
    }
}

@ViewAction(for: OnboardingFeature.self)
public struct OnboardingView: View {
    // MARK: - Properties
    public let store: StoreOf<OnboardingFeature>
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
                        send(.onSkipButtonPressed)
                    })

                    Spacer()

                    OnboardingBarStepper(
                        numberOfSteps: OnboardingStep.allCases.count,
                        currentStep: .init(
                            get: { currentStep },
                            set: { send(.onSelectedIndexChange($0)) }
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
                                action: \.onboardingStepper
                            )
                        )
                    }
                    else {
                        Button(
                            action: {
                                send(.onGetStartedButtonPressed)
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
