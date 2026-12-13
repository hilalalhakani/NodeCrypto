import Dependencies

public enum AnalyticsData: Equatable, Sendable {
    case event(name: String, properties: [String: String] = [:])
}

public struct AnalyticsClient: Sendable {
    public var sendAnalytics: @Sendable (AnalyticsData) -> Void

    public init(sendAnalytics: @escaping @Sendable (AnalyticsData) -> Void) {
        self.sendAnalytics = sendAnalytics
    }
}

extension AnalyticsClient: DependencyKey {
    public static var liveValue: Self {
        Self { event in
            #if DEBUG
            print("[Analytics] \(event)")
            #endif
        }
    }

    public static var testValue: Self { Self { _ in } }
    public static var previewValue: Self { .testValue }
}

public extension DependencyValues {
    var analyticsClient: AnalyticsClient {
        get { self[AnalyticsClient.self] }
        set { self[AnalyticsClient.self] = newValue }
    }
}
