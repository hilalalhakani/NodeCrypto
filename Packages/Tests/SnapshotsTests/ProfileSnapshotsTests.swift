//
//  ProfileSnapshotsTests.swift
//
//
//  Created by Hilal Hakkani on 20/07/2024.
//

#if os(iOS)
import ComposableArchitecture
import DependenciesTestSupport
import Foundation
import Keychain
import ProfileFeature
import Root
import SharedModels
import SwiftUI
import Testing

@Suite(.dependencies {
    $0.defaultInMemoryStorage = .init()
    $0.keychainManager.get = { _ in try JSONEncoder().encode(User.mock1) }
})
@MainActor
struct ProfileSnapshotsTests {

    @Test
    func testLoadingState() {
        let store = StoreOf<ProfileFeatureReducer>.snapshot(.init())

        let profileView = NavigationStack { ProfileView(store: store) }
        assertScreenSnapshot(profileView)
    }

    @Test
    func testLoadedState_onSaleTab() {
        let store = StoreOf<ProfileFeatureReducer>.snapshot(
            .init(
                nfts: nfts,
                aboutMeItems: aboutmeItems,
                isLoading: false,
                selectedTitle: "On sale"
            )
        )

        assertScreenSnapshot(NavigationStack { ProfileView(store: store) })
    }

    @Test
    func testLoadedState_aboutMeTab() {
        let store = StoreOf<ProfileFeatureReducer>.snapshot(
            .init(
                nfts: nfts,
                aboutMeItems: aboutmeItems,
                isLoading: false,
                selectedTitle: "About me"
            )
        )

        assertScreenSnapshot(NavigationStack { ProfileView(store: store) })
    }

    @Test
    func testProfileActionsSheet() {
        let store = StoreOf<RootFeature>.snapshot(
            .init(showsProfileActionsList: true, selectedTab: .profile)
        )

        let rootView = RootView(store: store)
        assertScreenSnapshot(rootView)
    }

    @Test
    func testLoadedState_onSaleTab_french() {
        let store = StoreOf<ProfileFeatureReducer>.snapshot(
            .init(
                nfts: nfts,
                aboutMeItems: aboutmeItems,
                isLoading: false,
                selectedTitle: "On sale"
            )
        )

        assertScreenSnapshot(
            NavigationStack { ProfileView(store: store) }
                .environment(\.locale, Locale(identifier: "fr")),
            named: "testLoadedState_fr"
        )
    }
}

// MARK: - Test Data

private let nfts: [NFT] = [
    .mockImage,
    .mockVideo,
]

private let aboutmeItems: [AboutMeItem] = [
    .mockItems,
    .mockCollection,
    .mockFollowers,
]
#endif
