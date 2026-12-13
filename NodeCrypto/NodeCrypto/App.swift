import APIClientLive
import AppFeature
import ComposableArchitecture
import IssueReporting
import SharedModels
import StyleGuide
import SwiftUI

@main
struct NodeCryptoApp: App {
    private let store: StoreOf<AppFeature>?

    init() {
        @Dependency(\.context) var context
        guard context != .test else {
            store = nil
            return
        }
        FontName.registerAllFonts()
        store = withErrorReporting {
            try prepareDependencies {
                try $0.bootstrapDatabase()
            }
            return Store(initialState: AppFeature.State.launch(.init())) {
                AppFeature.body
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            if let store {
                AppView(store: store)
            } else {
                StorageUnavailableView()
            }
        }
    }
}
