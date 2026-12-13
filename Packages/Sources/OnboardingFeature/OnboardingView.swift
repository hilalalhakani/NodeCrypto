import AnalyticsClient
import ComposableArchitecture
import SharedViews
import StyleGuide
import SwiftUI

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
        case delegate(Delegate)
        case onboardingStepper(OnboardingStepperFeature.Action)
        case view(View)

        @CasePathable
        public enum View: Sendable {
            case getStartedButtonTapped
            case skipButtonTapped
            case stepSelected(OnboardingStep)
        }

        @CasePathable
        public enum Delegate: Sendable {
            case finished
        }
    }

    public var body: some ReducerOf<Self> {
        Scope(\.onboardingStepper, action: \.onboardingStepper) {
            OnboardingStepperFeature()
        }
        Reduce { state, action in
            switch action {
            case .view(.skipButtonTapped):
                state.onboardingStepper.currentStep = .step4
                return .run { _ in sendAnalytics(.event(name: "onSkipButtonPressed")) }

            case let .view(.stepSelected(step)):
                state.onboardingStepper.currentStep = step
                return .none

            case .view(.getStartedButtonTapped):
                guard state.currentStep.isLast else { return .none }
                return .run { send in
                    sendAnalytics(.event(name: "onGetStartedButtonPressed"))
                    await send(.delegate(.finished))
                }

            case .onboardingStepper, .delegate:
                return .none
            }
        }
    }
}

@ViewAction(for: OnboardingFeature.self)
public struct OnboardingView: View {
    @Bindable public var store: StoreOf<OnboardingFeature>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    #if os(iOS)
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    #endif
    @ScaledMetric(relativeTo: .headline) private var buttonFontSize = 16

    public init(store: StoreOf<OnboardingFeature>) {
        self.store = store
    }

    public var body: some View {
        ZStack {
            BackgroundLinearGradient(colors: store.currentStep.content.gradientColors)
                .ignoresSafeArea()

            if needsScrolling {
                ScrollView { content }
            } else {
                content
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: store.currentStep)
    }

    private var needsScrolling: Bool {
        #if os(iOS)
        textSize.isAccessibilitySize || verticalSizeClass == .compact
        #else
        textSize.isAccessibilitySize
        #endif
    }

    private var content: some View {
        let page = store.currentStep.content
        return VStack {
            HStack {
                SkipButton { send(.skipButtonTapped) }
                Spacer()
                OnboardingBarStepper(currentStep: $store.currentStep.sending(\.view.stepSelected))
            }

            VStack {
                Image(page.imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
                OnboardingLabels(title: page.title, subtitle: page.subtitle)
            }
            .id(store.currentStep)
            .transition(contentTransition)

            Spacer().frame(height: 75)

            Group {
                if store.currentStep.isLast {
                    Button {
                        send(.getStartedButtonTapped)
                    } label: {
                        Text("Get started now", bundle: .module)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                            .padding(.vertical, 16)
                    }
                    .buttonStyle(.borderedProminent)
                    .font(Font(.dmSansBold, size: buttonFontSize))
                    .tint(Color.primary1)
                    .clipShape(Capsule())
                } else {
                    OnboardingStepper(
                        store: store.scope(\.onboardingStepper, action: \.onboardingStepper)
                    )
                }
            }
            .padding(.bottom, 40)
        }
        .padding([.horizontal, .top])
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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

private struct OnboardingLabels: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    @ScaledMetric(relativeTo: .largeTitle) private var titleFontSize = 40
    @ScaledMetric(relativeTo: .body) private var subtitleFontSize = 14

    var body: some View {
        VStack(spacing: 12) {
            Text(title, bundle: .module)
                .font(Font(.dmSansBold, size: titleFontSize))
                .foregroundStyle(Color.neutral2)

            Text(subtitle, bundle: .module)
                .font(Font(.poppinsRegular, size: subtitleFontSize))
                .foregroundStyle(Color.neutral2)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Preview
#Preview {
    OnboardingView(store: Store(initialState: .init()) { OnboardingFeature() })
}
