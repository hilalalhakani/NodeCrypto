//
//  EditProfileTests.swift
//
//
//  Created by Hilal Hakkani on 03/08/2024.
//

import ComposableArchitecture
import Foundation
import ProfileFeature
import SharedModels
import SwiftUI
import Testing

#if os(iOS)
@MainActor
struct EditProfileSnapshotsTests {

    @Test
    func testEditProfileScreen() {
        let store = StoreOf<EditProfileFeature>.snapshot(
            .init(user: .mock1)
        )

        let editProfileView = NavigationStack {
            EditProfileView(store: store)
        }

        assertScreenSnapshot(editProfileView)
    }

    @Test
    func testEditProfileScreen_french() {
        let store = StoreOf<EditProfileFeature>.snapshot(
            .init(user: .mock1)
        )

        let editProfileView = NavigationStack {
            EditProfileView(store: store)
        }
        .environment(\.locale, Locale(identifier: "fr"))

        assertScreenSnapshot(editProfileView, named: "testEditProfileScreen_fr")
    }
}
#endif
