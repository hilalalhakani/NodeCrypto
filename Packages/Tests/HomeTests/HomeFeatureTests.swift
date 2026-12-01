//
//  HomeFeatureTests.swift
//  HomeFeatureTests
//
//  Created by Hilal Hakkani on 10/03/2024.
//

import ComposableArchitecture
import Testing
@testable import HomeFeature
import SharedModels
import Foundation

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

    @Test func onAppear_loadsDataSuccessfully() async {
        let store = TestStore(initialState: HomeFeature.State()) {
            HomeFeature()
        } withDependencies: {
            $0.apiClient.home.getCreators = { self.creators }
            $0.apiClient.home.getNFTS = { self.nfts }
        }

        await store.send(\.view.task)

        await store.receive(\.internal.catalogResponse.success) {
            $0.creators = .init(uniqueElements: self.creators)
            $0.nfts = .init(uniqueElements: self.nfts)
            $0.isLoading = false
        }
        store.dependencies.apiClient.home.getNFTS = { [] }
        await store.send(\.view.task)
        await store.receive(\.internal.catalogResponse.success) {
            $0.nfts = []
        }
    }

    @Test func tappedNFT_setsPlayerViewReducerState() async {
        let nftItem = nfts.first!
        let store = TestStore(initialState: HomeFeature.State()) {
            HomeFeature()
        }

        await store.send(\.view.nftTapped, nftItem) {
            $0.playerViewReducerState = PlayerViewReducer.State(nft: nftItem)
        }
    }

    @Test func tappedStillImageKeepsPlayerClosed() async {
        let store = TestStore(initialState: HomeFeature.State()) { HomeFeature() }
        await store.send(\.view.nftTapped, NFTItem.mock1)
        #expect(store.state.playerViewReducerState == nil)
    }

    @Test func playerViewAction_stopPlayer() async {
        let store = TestStore(initialState: HomeFeature.State(playerViewReducerState: .init(nft: nfts.first!))) {
            HomeFeature()
        }

        await store.send(\.internal.playerViewAction, .presented(.delegate(.playerClosed))) {
            $0.playerViewReducerState = nil
        }
    }

    @Test func onAppear_loadsDataFailure() async throws {
        let store = TestStore(initialState: HomeFeature.State()) {
            HomeFeature()
        } withDependencies: {
            $0.apiClient.home.getCreators = { throw URLError(.badURL) }
            $0.apiClient.home.getNFTS = { throw URLError(.badURL) }
        }

        await store.send(\.view.task)

        await store.receive(\.internal.catalogResponse.failure) {
            $0.errorMessage = "Failed to load items"
            $0.isLoading = false
        }

        store.dependencies.apiClient.home.getCreators = { [] }
        store.dependencies.apiClient.home.getNFTS = { [] }
        await store.send(\.view.retryButtonTapped) {
            $0.isLoading = true
            $0.errorMessage = nil
        }
        await store.receive(\.internal.catalogResponse.success) {
            $0.isLoading = false
        }
    }

    @Test func cancelledLoadDoesNotShowAnError() async {
        let store = TestStore(initialState: HomeFeature.State()) {
            HomeFeature()
        } withDependencies: {
            $0.apiClient.home.getCreators = {
                try await Task.sleep(for: .seconds(60))
                return []
            }
            $0.apiClient.home.getNFTS = { [] }
        }

        await store.send(\.view.task).cancel()
        await store.finish()
        #expect(store.state.errorMessage == nil)
    }

    @Test func allCreatorsShowsErrorAndCanRetryAnEmptyList() async {
        let store = TestStore(initialState: AllCreatorsReducer.State(creators: [])) { AllCreatorsReducer() } withDependencies: {
            $0.apiClient.home.getCreators = { throw URLError(.badServerResponse) }
        }
        await store.send(.view(.onAppear)) { $0.isLoading = true }
        await store.receive(\.internal) {
            $0.isLoading = false
            $0.loadFailed = true
        }
        store.dependencies.apiClient.home.getCreators = { [] }
        await store.send(.view(.onAppear)) {
            $0.isLoading = true
            $0.loadFailed = false
        }
        await store.receive(\.internal) { $0.isLoading = false }
    }

    @Test func followingCreatorSurvivesReturningToHome() async {
        let initial = Creator(image: "avatar", name: "Artist", price: "1 ETH", isFollowing: false)
        let store = TestStore(initialState: HomeFeature.State(creators: [initial], isLoading: false)) {
            HomeFeature()
        }
        await store.send(\.view.allCreatorsButtonTapped) {
            $0.allCreatorsState = .init(creators: [initial])
        }
        await store.send(.internal(.allCreatorsAction(.presented(.view(.followButtonTapped(initial)))))) {
            $0.allCreatorsState?.$followOverrides.withLock { $0[initial.id] = true }
        }
        #expect(store.state.allCreatorsState?.isFollowing(initial) == true)
    }
}
