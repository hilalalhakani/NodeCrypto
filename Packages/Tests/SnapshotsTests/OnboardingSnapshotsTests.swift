#if os(iOS)
import OnboardingFeature
import Testing

@MainActor
struct OnboardingSnapshotsTests {
    @Test func testStep1_welcome() {
        assertScreenSnapshot(OnboardingView(store: .snapshot(.init(currentStep: .step1))))
    }

    @Test func testStep2_discover() {
        assertScreenSnapshot(OnboardingView(store: .snapshot(.init(currentStep: .step2))))
    }

    @Test func testStep3_create() {
        assertScreenSnapshot(OnboardingView(store: .snapshot(.init(currentStep: .step3))))
    }

    @Test func testStep4_complete() {
        assertScreenSnapshot(OnboardingView(store: .snapshot(.init(currentStep: .step4))))
    }
}
#endif
