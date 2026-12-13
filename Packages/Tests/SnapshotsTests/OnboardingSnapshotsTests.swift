#if os(iOS)
import OnboardingFeature
import SwiftUI
import Testing

@MainActor
struct OnboardingSnapshotsTests {
    @Test func welcome() {
        assertScreenSnapshot(OnboardingView(store: .snapshot(.init(currentStep: .step1))))
    }

    @Test func discover() {
        assertScreenSnapshot(OnboardingView(store: .snapshot(.init(currentStep: .step2))))
    }

    @Test func create() {
        assertScreenSnapshot(OnboardingView(store: .snapshot(.init(currentStep: .step3))))
    }

    @Test func complete() {
        assertScreenSnapshot(OnboardingView(store: .snapshot(.init(currentStep: .step4))))
    }

    @Test func welcomeAtLargerTextSize() {
        assertScreenSnapshot(
            OnboardingView(store: .snapshot(.init(currentStep: .step1))),
            language: .french,
            textSize: .xxxLarge
        )
    }
}
#endif
