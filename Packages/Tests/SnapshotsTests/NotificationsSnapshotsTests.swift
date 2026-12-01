//
//  NotificationsSnapshotsTests.swift
//  Main
//
//  Created by Hilal Hakkani on 12/10/2024.
//

import ComposableArchitecture
import DependenciesTestSupport
import Foundation
import NotificationsFeature
import SharedModels
import SwiftUI
import Testing

#if os(iOS)
@Suite(.dependencies {
    $0.defaultInMemoryStorage = .init()
})
@MainActor
struct NotificationsSnapshotsTests {

    @Test
    func testLoadingState() {
        let store = StoreOf<NotificationFeature>.snapshot(.init())

        let notificationsView = NotificationsView(store: store)
        assertScreenSnapshot(notificationsView)
    }

    @Test
    func testEmptyState() {
        let store = StoreOf<NotificationFeature>.snapshot(
            .init(
                itemsState: .empty,
                notifications: []
            )
        )

        let notificationsView = NotificationsView(store: store)
        assertScreenSnapshot(notificationsView)
    }

    @Test
    func testLoadedState() {
        let notifications: [SharedModels.Notification] = [
            .mock1,
            .mock2,
        ]
        let store = StoreOf<NotificationFeature>.snapshot(
            .init(
                itemsState: .loaded,
                notifications: notifications
            )
        )

        let notificationsView = NotificationsView(store: store)
        assertScreenSnapshot(notificationsView)
    }

    @Test
    func testLoadedState_french() {
        let notifications: [SharedModels.Notification] = [
            .mock1,
        ]
        let store = StoreOf<NotificationFeature>.snapshot(
            .init(
                itemsState: .loaded,
                notifications: notifications
            )
        )

        let notificationsView = NotificationsView(store: store)
            .environment(\.locale, Locale(identifier: "fr"))

        assertScreenSnapshot(notificationsView, named: "testLoadedState_fr")
    }
}
#endif
