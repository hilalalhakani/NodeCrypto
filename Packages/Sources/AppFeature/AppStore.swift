import APIClient
import APIClientLive
import ComposableArchitecture
import AnalyticsClient

@MainActor
public func makeAppStore() -> StoreOf<AppFeature>? {
    @Dependency(\.context) var context
    guard context != .test else { return nil }
    return Store(initialState: AppFeature.State.launch(.init())) {
        AppFeature.body
    } withDependencies: {
        $0.apiClient = .local
        $0.analyticsClient = .consoleLogger
    }
}
