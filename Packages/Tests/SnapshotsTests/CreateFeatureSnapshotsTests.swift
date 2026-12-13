#if os(iOS)
import ComposableArchitecture
import CreateFeature
import Foundation
import StyleGuide
import SwiftUI
import Testing

@MainActor
struct CreateFeatureSnapshotsTests {
    @Test func noPhotosSelected() {
        assertScreenSnapshot(CreateView(store: .snapshot(.init(pickerMode: .single))))
    }

    @Test func singlePhotoSelected() {
        var state = CreateFeature.State(pickerMode: .single)
        state.selectedImages = [
            .init(id: UUID(0), image: Image(collectionArtwork: "Collection3"), data: Data())
        ]

        assertScreenSnapshot(CreateView(store: .snapshot(state)))
    }

    @Test func multiplePhotosSelected() {
        var state = CreateFeature.State(pickerMode: .multiple)
        state.selectedImages = [
            .init(id: UUID(0), image: Image(collectionArtwork: "Collection1"), data: Data()),
            .init(id: UUID(1), image: Image(collectionArtwork: "Collection4"), data: Data()),
            .init(id: UUID(2), image: Image(collectionArtwork: "Collection5"), data: Data())
        ]

        assertScreenSnapshot(CreateView(store: .snapshot(state)))
    }

    @Test func emptyItemDetails() {
        assertScreenSnapshot(NavigationStack { ItemDetailsView(store: .snapshot(.init())) })
    }

    @Test(arguments: ScreenLanguage.allCases)
    func fixedPrice(_ language: ScreenLanguage) {
        var state = ItemDetailsFeature.State()
        state.label = "Redeemable Bitcoin Card"
        state.description = "After purchasing you will be able to redeem this rare digital collectible."
        state.isFixedPrice = true
        state.price = "2.5"
        state.currency = "ETH"
        state.royalties = "10"

        assertScreenSnapshot(
            NavigationStack { ItemDetailsView(store: .snapshot(state)) },
            language: language
        )
    }

    @Test func liveAuction() {
        var state = ItemDetailsFeature.State()
        state.label = "Rare Digital Art"
        state.description = "One-of-a-kind NFT up for live auction."
        state.isFixedPrice = false
        state.price = "1.0"
        state.currency = "ETH"
        state.royalties = "5"

        assertScreenSnapshot(NavigationStack { ItemDetailsView(store: .snapshot(state)) })
    }

    @Test func unlockOncePurchased() {
        var state = ItemDetailsFeature.State()
        state.isUnlockOncePurchased = true
        state.isPutOnSale = true

        assertScreenSnapshot(NavigationStack { ItemDetailsView(store: .snapshot(state)) })
    }

    @Test func notForSale() {
        var state = ItemDetailsFeature.State()
        state.isPutOnSale = false

        assertScreenSnapshot(NavigationStack { ItemDetailsView(store: .snapshot(state)) })
    }
}
#endif
