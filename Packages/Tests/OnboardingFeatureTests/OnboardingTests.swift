//
//  OnboardingTests.swift
//
//
//  Created by HH on 26/11/2023.
//

import ComposableArchitecture
import CustomDump
import DependenciesTestSupport
import OnboardingFeature
import Testing

@Suite(.dependencies {
    $0.defaultInMemoryStorage = .init()
})
@MainActor
struct OnboardingTests {

    @Test
    func forwardButtonAdvancesStep() async {
        @Shared(.currentStep) var currentStep

        let store = TestStore(
            initialState: OnboardingStepperFeature.State()
        ) {
            OnboardingStepperFeature()
        }

        expectNoDifference(currentStep, .step1)

        expectNoDifference(store.state.backwardButtonDisabled, true)
        expectNoDifference(store.state.forwardButtonDisabled, false)

        await store.send(.view(.onForwardButtonPress)) {
            $0.backwardButtonDisabled = false
        }

        expectNoDifference(currentStep, .step2)
    }

    @Test
    func navigationForwardThenBackwardUpdatesSteps() async {
        @Shared(.currentStep) var currentStep
        let store = TestStore(
            initialState: OnboardingStepperFeature.State()
        ) {
            OnboardingStepperFeature()
        }

        await store.send(.view(.onForwardButtonPress)) {
            $0.backwardButtonDisabled = false
        }

        expectNoDifference(currentStep, .step2)

        await store.send(.view(.onBackwardButtonPress)) {
            $0.backwardButtonDisabled = true
        }

        expectNoDifference(currentStep, .step1)
    }

    @Test
    func forwardButtonReachesLastStepAndDisables() async {
        @Shared(.currentStep) var currentStep
        let store = TestStore(
            initialState: OnboardingStepperFeature.State()
        ) {
            OnboardingStepperFeature()
        }

        await store.send(.view(.onForwardButtonPress)) {
            $0.backwardButtonDisabled = false
        }

        expectNoDifference(currentStep, .step2)

        await store.send(.view(.onForwardButtonPress))

        expectNoDifference(currentStep, .step3)

        await store.send(.view(.onForwardButtonPress)) {
            $0.forwardButtonDisabled = true
        }

        expectNoDifference(currentStep, .step4)
    }

    @Test
    func forwardButtonDoesNotAdvancePastLastStep() async {
        @Shared(.currentStep) var currentStep = .step4
        let store = TestStore(
            initialState: OnboardingStepperFeature.State(currentStep: currentStep)
        ) {
            OnboardingStepperFeature()
        }

        expectNoDifference(store.state.forwardButtonDisabled, true)

        await store.send(.view(.onForwardButtonPress))

        expectNoDifference(currentStep, .step4)
    }

    @Test
    func backwardButtonDoesNotMoveBeforeFirstStep() async {
        @Shared(.currentStep) var currentStep
        let store = TestStore(
            initialState: OnboardingStepperFeature.State()
        ) {
            OnboardingStepperFeature()
        }

        expectNoDifference(store.state.backwardButtonDisabled, true)

        await store.send(.view(.onBackwardButtonPress))

        expectNoDifference(currentStep, .step1)
    }

    @Test
    func skipButtonPressedMovesToLastStep() async {
        @Shared(.currentStep) var currentStep
        let store = TestStore(initialState: OnboardingFeature.State()) {
            OnboardingFeature()
        }

        store.dependencies.analyticsClient.expect(
            .event(name: "onSkipButtonPressed", properties: [:])
        )

        await store.send(\.view.onSkipButtonPressed) {
            $0.isGetStartedButtonHidden = false
        }

        await store.receive(\.view.onboardingStepper.internal.currentStepChanged, .step4) {
            $0.onboardingStepper.backwardButtonDisabled = false
            $0.onboardingStepper.forwardButtonDisabled = true
        }
        expectNoDifference(currentStep, .step4)
    }

    @Test
    func selectedStepUpdatesControlsImmediately() async {
        @Shared(.currentStep) var currentStep
        let store = TestStore(initialState: OnboardingFeature.State()) {
            OnboardingFeature()
        }

        await store.send(\.view.onSelectedIndexChange, .step4) {
            $0.isGetStartedButtonHidden = false
        }

        await store.receive(\.view.onboardingStepper.internal.currentStepChanged, .step4) {
            $0.onboardingStepper.backwardButtonDisabled = false
            $0.onboardingStepper.forwardButtonDisabled = true
        }

        expectNoDifference(currentStep, .step4)

        await store.send(\.view.onSelectedIndexChange, .step1) {
            $0.isGetStartedButtonHidden = true
        }

        await store.receive(\.view.onboardingStepper.internal.currentStepChanged, .step1) {
            $0.onboardingStepper.backwardButtonDisabled = true
            $0.onboardingStepper.forwardButtonDisabled = false
        }

        expectNoDifference(currentStep, .step1)
    }

    @Test
    func getStartedButtonPressedDelegates() async {
        let store = TestStore(initialState: OnboardingFeature.State()) {
            OnboardingFeature()
        }

        store.dependencies.analyticsClient.expect(
            .event(name: "onGetStartedButtonPressed", properties: [:])
        )

        await store.send(\.view.onGetStartedButtonPressed)
        await store.receive(\.delegate.onGetStartedButtonPressed)
    }

    @Test
    func onboardingStepperChangedSynchronizesParentControls() async {
        @Shared(.currentStep) var currentStep
        let store = TestStore(initialState: OnboardingFeature.State()) {
            OnboardingFeature()
        }

        await store.send(\.view.onboardingStepper.view.onForwardButtonPress) {
            $0.isGetStartedButtonHidden = true
            $0.onboardingStepper.backwardButtonDisabled = false
        }

        expectNoDifference(currentStep, .step2)
    }
}
