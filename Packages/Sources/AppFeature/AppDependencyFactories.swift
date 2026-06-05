import APIClient
import APIClientLive
import ComposableArchitecture
import FactoryKit
import Foundation
import TCAHelpers

public enum AppFactory {
    @MainActor
    public static func configure(
        apiBaseURL: URL,
        analyticsClient: AnalyticsClient = .consoleLogger
    ) {
        Container.shared.apiBaseURL.register { apiBaseURL }
        Container.shared.analyticsClient.register { analyticsClient }
    }

    @MainActor
    public static func makeStore() -> StoreOf<AppFeature> {
        Container.shared.appStore()
    }
}

public extension Container {
    var apiBaseURL: Factory<URL> {
        self {
            #if DEBUG
            URL(string: "https://dev-api.example.com")!
            #else
            URL(string: "https://api.example.com")!
            #endif
        }
    }

    var analyticsClient: Factory<AnalyticsClient> {
        self { .noop }
    }

    var apiClient: Factory<APIClient> {
        self {
            APIClient.liveValue(baseURL: self.apiBaseURL())
        }
        .singleton
    }

    @MainActor
    var appStore: Factory<StoreOf<AppFeature>> {
        self {
            let apiClient = self.apiClient()
            let analyticsClient = self.analyticsClient()

            return Store(
                initialState: AppFeature.State(),
                reducer: {
                    AppFeature()
                        .dependency(\.analyticsClient, analyticsClient)
                        .dependency(\.apiClient, apiClient)
                }
            )
        }
        .singleton
    }
}
