#if os(iOS)
import ComposableArchitecture
import DependenciesTestSupport
import Foundation
import SharedModels
import SnapshotTesting
import StyleGuide
import SwiftUI
import Testing
import UIKit

@Suite(.dependencies { try $0.bootstrapDatabase() })
struct DatabaseSnapshots {}

enum ScreenLanguage: String, CaseIterable, Sendable {
    case english = "en"
    case french = "fr"

    var locale: Locale {
        Locale(identifier: self == .english ? "en_US" : "fr")
    }
}

extension Store {
    /// Renders the supplied feature state without running its effects.
    static func snapshot(_ state: State) -> Store<State, Action> {
        Store(initialState: state) { EmptyReducer() }
    }
}

@MainActor
func assertScreenSnapshot(
    _ view: some View,
    language: ScreenLanguage = .english,
    textSize: DynamicTypeSize = .large,
    named name: String? = nil,
    fileID: StaticString = #fileID,
    file filePath: StaticString = #filePath,
    testName: String = #function,
    line: UInt = #line,
    column: UInt = #column
) {
    FontName.registerAllFonts()
    let viewController = UIHostingController(
        rootView: view
            .environment(\.locale, language.locale)
            .environment(\.dynamicTypeSize, textSize)
            .transaction { transaction in
                transaction.disablesAnimations = true
                transaction.animation = nil
            }
    )
    viewController.overrideUserInterfaceStyle = .light

    let traits = UITraitCollection(displayScale: 3)
    let device = ViewImageConfig(
        safeArea: .init(top: 62, left: 0, bottom: 34, right: 0),
        size: .init(width: 402, height: 874),
        traits: traits
    )
    let record = ProcessInfo.processInfo.environment["SNAPSHOT_TESTING_RECORD"]
        .flatMap(SnapshotTestingConfiguration.Record.init(rawValue:)) ?? .never

    UIView.performWithoutAnimation {
        assertSnapshot(
            of: viewController,
            as: .image(on: device, perceptualPrecision: 0.98, traits: traits),
            named: name ?? language.rawValue,
            record: record,
            fileID: fileID,
            file: filePath,
            testName: String(testName.prefix { $0 != "(" }),
            line: line,
            column: column
        )
    }
}
#endif
