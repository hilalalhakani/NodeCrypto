import ComposableArchitecture
import CreateFeature
import Foundation
import StyleGuide
import SwiftUI
import Testing

#if os(iOS)
@MainActor
struct CreateFeatureSnapshotsTests {

    // MARK: - CreateView

    @Test
    func test_createView_empty() {
        let store = StoreOf<CreateFeature>.snapshot(CreateFeature.State(pickerMode: .single))

        assertScreenSnapshot(CreateView(store: store))
    }

    @Test
    func test_createView_singleImageSelected() {
        var initialState = CreateFeature.State(pickerMode: .single)
        initialState.selectedImages = [
            .init(image: Image(collectionArtwork: "Collection3"), data: Data())
        ]

        let store = StoreOf<CreateFeature>.snapshot(initialState)

        assertScreenSnapshot(CreateView(store: store))
    }

    @Test
    func test_createView_multipleImagesSelected() {
        var initialState = CreateFeature.State(pickerMode: .multiple)
        initialState.selectedImages = ["Collection1", "Collection4", "Collection5"].map {
            .init(image: Image(collectionArtwork: $0), data: Data())
        }

        let store = StoreOf<CreateFeature>.snapshot(initialState)

        assertScreenSnapshot(CreateView(store: store))
    }

    // MARK: - ItemDetailsView

    @Test
    func test_itemDetailsView_defaultState() {
        let store = StoreOf<ItemDetailsFeature>.snapshot(ItemDetailsFeature.State())

        assertScreenSnapshot(NavigationStack { ItemDetailsView(store: store) })
    }

    @Test
    func test_itemDetailsView_fixedPrice() {
        var state = ItemDetailsFeature.State()
        state.label = "Redeemable Bitcoin Card"
        state.description = "After purchasing you will be able to redeem this rare digital collectible."
        state.isFixedPrice = true
        state.price = "2.5"
        state.currency = "ETH"
        state.royalties = "10"

        let store = StoreOf<ItemDetailsFeature>.snapshot(state)

        assertScreenSnapshot(NavigationStack { ItemDetailsView(store: store) })
    }

    @Test
    func test_itemDetailsView_liveAuction() {
        var state = ItemDetailsFeature.State()
        state.label = "Rare Digital Art"
        state.description = "One-of-a-kind NFT up for live auction."
        state.isFixedPrice = false
        state.price = "1.0"
        state.currency = "ETH"
        state.royalties = "5"

        let store = StoreOf<ItemDetailsFeature>.snapshot(state)

        assertScreenSnapshot(NavigationStack { ItemDetailsView(store: store) })
    }

    @Test
    func test_itemDetailsView_unlockOncePurchased_enabled() {
        var state = ItemDetailsFeature.State()
        state.isUnlockOncePurchased = true
        state.isPutOnSale = true

        let store = StoreOf<ItemDetailsFeature>.snapshot(state)

        assertScreenSnapshot(NavigationStack { ItemDetailsView(store: store) })
    }

    @Test
    func test_itemDetailsView_putOnSale_disabled() {
        var state = ItemDetailsFeature.State()
        state.isPutOnSale = false

        let store = StoreOf<ItemDetailsFeature>.snapshot(state)

        assertScreenSnapshot(NavigationStack { ItemDetailsView(store: store) })
    }

    @Test
    func test_itemDetailsView_french() {
        var state = ItemDetailsFeature.State()
        state.label = "Redeemable Bitcoin Card"
        state.description = "After purchasing you will be able to redeem this rare digital collectible."
        state.isFixedPrice = true
        state.isUnlockOncePurchased = true
        state.isPutOnSale = true

        let store = StoreOf<ItemDetailsFeature>.snapshot(state)

        assertScreenSnapshot(
            NavigationStack { ItemDetailsView(store: store) }
                .environment(\.locale, Locale(identifier: "fr")),
            named: "test_itemDetailsView_fr"
        )
    }
}
#endif
