import AnalyticsClient
import ComposableArchitecture
import CustomDump
import DependenciesTestSupport
import OnboardingFeature
import Testing

@Suite(.dependencies)
@MainActor
struct OnboardingTests {
    @Test
    func stepperStopsAtBothEnds() async {
        let store = TestStore(initialState: OnboardingFeature.State()) { OnboardingFeature() }

        await store.send(\.onboardingStepper.backButtonTapped)
        for step in [OnboardingStep.step2, .step3, .step4] {
            await store.send(\.onboardingStepper.nextButtonTapped) {
                $0.onboardingStepper.currentStep = step
            }
        }
        #expect(store.state.onboardingStepper.forwardButtonDisabled)
        await store.send(\.onboardingStepper.nextButtonTapped)
        for step in [OnboardingStep.step3, .step2, .step1] {
            await store.send(\.onboardingStepper.backButtonTapped) {
                $0.onboardingStepper.currentStep = step
            }
        }
        #expect(store.state.onboardingStepper.backwardButtonDisabled)
    }

    @Test(arguments: OnboardingStep.allCases)
    func initialPageMatchesControls(_ step: OnboardingStep) {
        let state = OnboardingFeature.State(currentStep: step)
        expectNoDifference(state.currentStep, step)
        expectNoDifference(state.onboardingStepper.backwardButtonDisabled, step == .step1)
        expectNoDifference(state.onboardingStepper.forwardButtonDisabled, step == .step4)
    }

    @Test
    func selectingAnEarlierPagePreventsFinishing() async {
        let store = TestStore(initialState: OnboardingFeature.State(currentStep: .step4)) {
            OnboardingFeature()
        }

        await store.send(\.view.stepSelected, .step1) {
            $0.onboardingStepper.currentStep = .step1
        }
        await store.send(\.view.getStartedButtonTapped)
    }

    @Test
    func selectSkipAndFinish() async {
        let events = LockIsolated<[AnalyticsData]>([])
        let store = TestStore(initialState: OnboardingFeature.State()) {
            OnboardingFeature()
        } withDependencies: {
            $0.analyticsClient.sendAnalytics = { event in events.withValue { $0.append(event) } }
        }
        await store.send(\.view.stepSelected, .step2) {
            $0.onboardingStepper.currentStep = .step2
        }
        await store.send(\.view.getStartedButtonTapped)
        await store.send(\.view.skipButtonTapped) {
            $0.onboardingStepper.currentStep = .step4
        }
        await store.finish()
        expectNoDifference(events.value, [.event(name: "onSkipButtonPressed")])

        await store.send(\.view.getStartedButtonTapped)
        await store.receive(\.delegate.finished)
        await store.finish()
        expectNoDifference(events.value, [.event(name: "onSkipButtonPressed"), .event(name: "onGetStartedButtonPressed")])
    }
}
