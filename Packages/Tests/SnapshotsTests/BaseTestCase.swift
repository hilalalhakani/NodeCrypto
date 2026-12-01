#if os(iOS)
import ComposableArchitecture
import Foundation
import SnapshotTesting
import StyleGuide
import SwiftUI
import UIKit

extension Store {
    /// A screen fixture whose appearance actions cannot replace the state being photographed.
    static func snapshot(_ state: State) -> Store<State, Action> {
        Store(initialState: state) { EmptyReducer() }
    }
}

@MainActor
func assertScreenSnapshot(
    _ view: some View,
    fileID: StaticString = #fileID,
    file filePath: StaticString = #filePath,
    line: UInt = #line,
    column: UInt = #column,
    named: String = #function
) {
    UIFont.registerAllFonts()
    let viewController = UIHostingController(
        rootView: view
            .environment(\.locale, Locale(identifier: "en_US"))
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
        withSnapshotTesting(record: record) {
            assertSnapshot(
                of: viewController,
                as: .image(on: device, perceptualPrecision: 0.98, traits: traits),
                named: named,
                fileID: fileID,
                file: filePath,
                testName: named,
                line: line,
                column: column
            )
        }
    }
}
#endif
