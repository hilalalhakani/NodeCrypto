import APIClient
import APIClientLive
import ComposableArchitecture
import TCAHelpers

@MainActor
public func makeAppStore() -> StoreOf<AppFeature>? {
    @Dependency(\.context) var context
    guard context != .test else { return nil }
    return Store(initialState: AppFeature.State()) {
        AppFeature()
    } withDependencies: {
        $0.apiClient = .local
        $0.analyticsClient = .consoleLogger
    }
}
