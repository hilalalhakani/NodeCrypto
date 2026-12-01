import AppFeature
import SwiftUI

@main
struct NodeCryptoApp: App {
    private let store = makeAppStore()

    var body: some Scene {
        WindowGroup {
            if let store {
                AppView(store: store)
            }
        }
    }
}
