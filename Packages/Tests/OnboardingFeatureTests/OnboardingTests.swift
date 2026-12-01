import ComposableArchitecture
import OnboardingFeature
import TCAHelpers
import Testing

@MainActor
struct OnboardingTests {
    @Test
    func stepperStopsAtBothEnds() async {
        let store = TestStore(initialState: OnboardingFeature.State()) { OnboardingFeature() }

        await store.send(\.view.onboardingStepper.view.onBackwardButtonPress)
        for step in [OnboardingStep.step2, .step3, .step4] {
            await store.send(\.view.onboardingStepper.view.onForwardButtonPress) {
                $0.onboardingStepper.currentStep = step
            }
        }
        #expect(store.state.onboardingStepper.forwardButtonDisabled)
        await store.send(\.view.onboardingStepper.view.onForwardButtonPress)
        for step in [OnboardingStep.step3, .step2, .step1] {
            await store.send(\.view.onboardingStepper.view.onBackwardButtonPress) {
                $0.onboardingStepper.currentStep = step
            }
        }
        #expect(store.state.onboardingStepper.backwardButtonDisabled)
    }

    @Test(arguments: OnboardingStep.allCases)
    func initialPageMatchesControls(_ step: OnboardingStep) {
        let state = OnboardingFeature.State(currentStep: step)
        #expect(state.currentStep == step)
        #expect(state.onboardingStepper.backwardButtonDisabled == (step == .step1))
        #expect(state.onboardingStepper.forwardButtonDisabled == (step == .step4))
    }

    @Test
    func selectSkipAndFinish() async {
        let events = LockIsolated<[AnalyticsData]>([])
        let store = TestStore(initialState: OnboardingFeature.State()) {
            OnboardingFeature()
        } withDependencies: {
            $0.analyticsClient.sendAnalytics = { event in events.withValue { $0.append(event) } }
        }
        await store.send(\.view.onSelectedIndexChange, .step2) {
            $0.onboardingStepper.currentStep = .step2
        }
        await store.send(\.view.onSkipButtonPressed) {
            $0.onboardingStepper.currentStep = .step4
        }
        await store.finish()
        #expect(events.value == [.event(name: "onSkipButtonPressed")])

        await store.send(\.view.onGetStartedButtonPressed)
        await store.receive(\.delegate.onGetStartedButtonPressed)
        await store.finish()
        #expect(events.value == [.event(name: "onSkipButtonPressed"), .event(name: "onGetStartedButtonPressed")])
    }
}
