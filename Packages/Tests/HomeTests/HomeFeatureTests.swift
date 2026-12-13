//
//  HomeFeatureTests.swift
//  HomeFeatureTests
//
//  Created by Hilal Hakkani on 10/03/2024.
//

import APIClient
import ComposableArchitecture
import DependenciesTestSupport
import Testing
@testable import HomeFeature
import SharedModels
import Foundation
import SQLiteData

@Suite(.dependencies { try $0.bootstrapDatabase() })
@MainActor
struct HomeFeatureTests {
    let nfts = [
        NFTItem(
            image: "Image 1",
            name: "Name 1",
            creator: "Creator 1",
            creatorImage: "Dummy",
            price: "Dummy",
            cryptoPrice: "Dummy",
            videoURL: "file:///preview.mp4"
        ),
        NFTItem(
            image: "Dummy",
            name: "Name 2",
            creator: "Creator 2",
            creatorImage: "Dummy",
            price: "Dummy",
            cryptoPrice: "Dummy",
            videoURL: "Dummy"
        ),
    ]

    let creators = [
        Creator(image: "Image 1", name: "Name 1", price: "price 1"),
        Creator(image: "Image 2", name: "Name 2", price: "price 2"),
    ]

    @Test func catalogFixturesKeepOneRowPerID() {
        let creator = Creator.mock1
        let nft = NFTItem.mock1
        let home = HomeFeature.State(creators: [creator, creator], nfts: [nft, nft])
        let allCreators = AllCreators.State(creators: [creator, creator])

        expectNoDifference(home.creators.elements, [creator])
        expectNoDifference(home.nfts.elements, [nft])
        expectNoDifference(allCreators.creators.elements, [creator])
    }

    @Test func taskLoadsAndRefreshesCatalog() async {
        let store = TestStore(initialState: HomeFeature.State()) {
            HomeFeature()
        } withDependencies: {
            $0.apiClient.home.getCreators = { self.creators }
            $0.apiClient.home.getNFTs = { self.nfts }
        }

        await store.send(\.view.task)

        await store.receive(\.catalogResponse.success) {
            $0.creators = .init(uniqueElements: self.creators)
            $0.nfts = .init(uniqueElements: self.nfts)
            $0.isLoading = false
        }
        store.dependencies.apiClient.home.getNFTs = { [] }
        await store.send(\.view.task)
        await store.receive(\.catalogResponse.success) {
            $0.nfts = []
        }
    }

    @Test func tappingVideoPresentsOnlyOnePlayerUntilDismissed() async {
        let nftItem = nfts[0]
        let store = TestStore(initialState: HomeFeature.State(isLoading: false, nfts: nfts)) {
            HomeFeature()
        }

        await store.send(\.view.nftTapped, nftItem.id) {
            $0.destination = .player(.init(nft: nftItem))
        }
        await store.send(\.view.allCreatorsButtonTapped)
        await store.send(\.view.nftTapped, nftItem.id)
        await store.send(.destination(.dismiss)) { $0.destination = nil }
    }

    @Test func invalidOrMissingPreviewKeepsThePlayerClosed() async {
        let store = TestStore(initialState: HomeFeature.State(isLoading: false, nfts: [.mock1, nfts[1]])) {
            HomeFeature()
        }
        await store.send(\.view.nftTapped, NFTItem.mock1.id)
        await store.send(\.view.nftTapped, nfts[1].id)
        await store.send(\.view.nftTapped, "removed")
    }

    @Test func failedLoadCanRetry() async {
        let store = TestStore(initialState: HomeFeature.State()) {
            HomeFeature()
        } withDependencies: {
            $0.apiClient.home.getCreators = { throw URLError(.badURL) }
            $0.apiClient.home.getNFTs = { throw URLError(.badURL) }
        }

        await store.send(\.view.task)

        await store.receive(\.catalogResponse.failure) {
            $0.errorMessage = "Failed to load items"
            $0.isLoading = false
        }

        store.dependencies.apiClient.home.getCreators = { [] }
        store.dependencies.apiClient.home.getNFTs = { [] }
        await store.send(\.view.retryButtonTapped) {
            $0.isLoading = true
            $0.errorMessage = nil
        }
        await store.receive(\.catalogResponse.success) {
            $0.isLoading = false
        }
    }

    @Test func cancelledLoadDoesNotShowAnError() async {
        let store = TestStore(initialState: HomeFeature.State()) {
            HomeFeature()
        } withDependencies: {
            $0.apiClient.home.getCreators = { try await Task.never() }
            $0.apiClient.home.getNFTs = { [] }
        }

        await store.send(\.view.task).cancel()
        await store.finish()
        expectNoDifference(store.state.errorMessage, nil)
    }

    @Test func allCreatorsShowsErrorAndCanRetryAnEmptyList() async {
        let store = TestStore(initialState: AllCreators.State(creators: [])) { AllCreators() } withDependencies: {
            $0.apiClient.home.getCreators = { throw URLError(.badServerResponse) }
        }
        await store.send(.task) { $0.isLoading = true }
        await store.receive(\.creatorsResponse) {
            $0.isLoading = false
            $0.loadFailed = true
        }
        store.dependencies.apiClient.home.getCreators = { [] }
        await store.send(.retryButtonTapped) {
            $0.isLoading = true
            $0.loadFailed = false
        }
        await store.receive(\.creatorsResponse) { $0.isLoading = false }
    }

    @Test func followingCreatorSurvivesReturningToHome() async {
        let initial = Creator(image: "avatar", name: "Artist", price: "1 ETH", isFollowing: false)
        let store = TestStore(initialState: HomeFeature.State(creators: [initial], isLoading: false)) {
            HomeFeature()
        }
        await store.send(\.view.allCreatorsButtonTapped) {
            $0.destination = .allCreators(.init(creators: [initial]))
        }
        await store.send(\.destination.allCreators.followButtonTapped, initial.id) {
            $0.destination?.allCreators?.$followOverrides.withLock { $0[initial.id] = true }
        }
        await store.send(.destination(.dismiss)) { $0.destination = nil }
        await store.send(\.view.allCreatorsButtonTapped) {
            $0.destination = .allCreators(.init(creators: [initial]))
        }
        expectNoDifference(store.state.destination?.allCreators?.isFollowing(initial), true)
    }

    @Test func failedUnfollowKeepsTheSavedOverride() async throws {
        @Dependency(\.defaultDatabase) var database
        let creator = Creator.mock2
        let state = AllCreators.State(creators: [creator])
        state.$followOverrides.withLock { $0[creator.id] = true }
        let store = TestStore(initialState: state) { AllCreators() }

        try await database.write { db in
            try #sql("""
                CREATE TRIGGER rejectFollow BEFORE INSERT ON \(CreatorFollow.self)
                BEGIN SELECT RAISE(ABORT, 'Unable to save'); END
                """).execute(db)
        }
        await store.send(\.followButtonTapped, creator.id) {
            $0.$followOverrides.withLock { $0[creator.id] = true }
            $0.alert = .followSaveFailed
        }
        try await store.state.$followOverrides.load()
        #expect(store.state.isFollowing(creator))
        await store.send(.alert(.dismiss)) { $0.alert = nil }
    }
}
