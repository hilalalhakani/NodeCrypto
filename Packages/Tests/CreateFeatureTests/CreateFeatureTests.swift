import APIClient
import ComposableArchitecture
@testable import CreateFeature
import Foundation
import SharedModels
import SharedViews
import SwiftUI
import Testing

@MainActor
struct CreateFeatureTests {
    private static let image = Image(systemName: "photo")
    private static let data = Data([1, 2])
    private static let draft = ListingDraft(
        name: "Photo", description: "My landscape", price: "2.5", currency: "ETH",
        royalties: "10", isFixedPrice: true, isUnlockOncePurchased: false,
        isPutOnSale: true, collectionID: ""
    )

    @Test
    func nextRequiresPhotoAndCannotReplacePresentedDetails() async {
        let store = TestStore(initialState: CreateFeature.State(pickerMode: .single)) {
            CreateFeature()
        } withDependencies: { $0.uuid = .incrementing }

        await store.send(\.view.nextButtonTapped)
        await store.send(.internal(.picker(.delegate(.loadSingleImage(Self.image, Self.data))))) {
            $0.selectedImages = [.init(id: UUID(0), image: Self.image, data: Self.data)]
        }
        await store.receive(\.delegate.imageSelected)
        await store.send(\.view.nextButtonTapped) {
            $0.itemDetails = .init(imageData: [Self.data])
        }
        await store.send(\.view.nextButtonTapped)
        await store.send(.internal(.itemDetails(.dismiss))) { $0.itemDetails = nil }
        await store.send(.internal(.picker(.delegate(.loadSingleImage(nil, nil))))) {
            $0.selectedImages = []
        }
        #expect(!store.state.isNextButtonEnabled)
    }

    @Test
    func replacingAPhotoCannotOpenDetailsForThePreviousSelection() async {
        var state = CreateFeature.State(pickerMode: .single)
        state.selectedImages = [.init(id: UUID(0), image: Self.image, data: Self.data)]
        state.picker.isLoading = true
        let store = TestStore(initialState: state) { CreateFeature() }

        #expect(!store.state.isNextButtonEnabled)
        await store.send(\.view.nextButtonTapped)
        await store.send(.internal(.picker(.selectedSinglePhoto(nil)))) {
            $0.picker.isLoading = false
        }
        await store.receive(\.internal.picker.delegate) {
            $0.selectedImages = []
        }
        await store.send(\.view.nextButtonTapped)
    }

    @Test
    func multiplePhotosKeepSelectionOrderAndSkipEmptyData() async {
        let store = TestStore(initialState: CreateFeature.State(pickerMode: .multiple)) {
            CreateFeature()
        } withDependencies: { $0.uuid = .incrementing }

        let next = Data([3])
        await store.send(.internal(.picker(.delegate(.loadMultipleImages([
            (Self.image, Self.data), (Self.image, Data()), (Self.image, next)
        ]))))) {
            $0.selectedImages = [
                .init(id: UUID(0), image: Self.image, data: Self.data),
                .init(id: UUID(1), image: Self.image, data: next)
            ]
        }
        await store.receive(\.delegate.multipleImagesSelected)
        await store.send(.internal(.picker(.delegate(.loadMultipleImages([]))))) {
            $0.selectedImages = []
        }
        await store.receive(\.delegate.multipleImagesSelected)
    }

    @Test
    func itemDetailsBuildsDraftForSelectedMedia() async {
        let store = TestStore(initialState: ItemDetailsFeature.State(imageData: [Self.data])) { ItemDetailsFeature() }
        await store.send(\.view.nextButtonTapped)
        await store.send(\.view.labelChanged, " Photo ") { $0.label = " Photo " }
        await store.send(\.view.descriptionChanged, "My landscape") { $0.description = "My landscape" }
        await store.send(\.view.priceChanged, "2,5") { $0.price = "2,5" }
        await store.send(\.view.nextButtonTapped) {
            $0.collectible = .init(draft: Self.draft, imageData: [Self.data])
        }
    }

    @Test
    func changingListingOptionsCarriesValuesIntoDraft() async {
        let store = TestStore(initialState: ItemDetailsFeature.State(imageData: [Self.data])) { ItemDetailsFeature() }
        await store.send(\.view.labelChanged, "Print") { $0.label = "Print" }
        await store.send(\.view.priceChanged, "5") { $0.price = "5" }
        await store.send(\.view.liveAuctionTapped) { $0.isFixedPrice = false }
        await store.send(\.view.fixedPriceTapped) { $0.isFixedPrice = true }
        await store.send(\.view.liveAuctionTapped) { $0.isFixedPrice = false }
        await store.send(\.view.currencyChanged, "BTC") { $0.currency = "BTC" }
        await store.send(\.view.royaltiesChanged, "5") { $0.royalties = "5" }
        await store.send(\.view.unlockOncePurchasedChanged, true) { $0.isUnlockOncePurchased = true }

        await store.send(\.view.nextButtonTapped) {
            $0.collectible = .init(draft: ListingDraft(
                name: "Print", description: "", price: "5", currency: "BTC", royalties: "5",
                isFixedPrice: false, isUnlockOncePurchased: true, isPutOnSale: true, collectionID: ""
            ), imageData: [Self.data])
        }
        await store.send(.internal(.collectible(.dismiss))) { $0.collectible = nil }
    }

    @Test(arguments: ["", "0", "-1", ".", "2ETH", "1.2.3", " "])
    func invalidSalePriceCannotContinue(_ price: String) async {
        var state = ItemDetailsFeature.State(imageData: [Self.data])
        state.label = "Photo"
        state.price = price
        let store = TestStore(initialState: state) { ItemDetailsFeature() }
        await store.send(\.view.nextButtonTapped)
    }

    @Test
    func keepingItemOffSaleRequiresOnlyName() async {
        let store = TestStore(initialState: ItemDetailsFeature.State(imageData: [Self.data])) { ItemDetailsFeature() }
        await store.send(\.view.putOnSaleChanged, false) { $0.isPutOnSale = false }
        await store.send(\.view.labelChanged, "  ") { $0.label = "  " }
        await store.send(\.view.nextButtonTapped)
        await store.send(\.view.labelChanged, "Photo") { $0.label = "Photo" }
        var expected = Self.draft
        expected.price = ""
        expected.description = ""
        expected.isPutOnSale = false
        await store.send(\.view.nextButtonTapped) {
            $0.collectible = .init(draft: expected, imageData: [Self.data])
        }
    }

    @Test
    func customCollectionTrimsAndReusesName() async {
        let store = TestStore(initialState: CollectibleFeature.State()) {
            CollectibleFeature()
        } withDependencies: {
            $0.uuid = .incrementing
            $0.defaultFileStorage = .inMemory
        }
        await store.send(\.view.collectionTapped, "missing")
        await store.send(\.view.createCollectionTapped) { $0.newCollectionName = "" }
        await store.send(\.view.confirmCollection)
        await store.send(\.view.collectionNameChanged, " Maps ") { $0.newCollectionName = " Maps " }
        await store.send(\.view.confirmCollection) {
            $0.$customCollections.withLock { $0.append(.init(id: UUID(0).uuidString, title: "Maps")) }
            $0.selectedCollectionId = UUID(0).uuidString
            $0.newCollectionName = nil
        }
        await store.send(\.view.createCollectionTapped) { $0.newCollectionName = "" }
        await store.send(\.view.collectionNameChanged, "maps") { $0.newCollectionName = "maps" }
        await store.send(\.view.confirmCollection) { $0.newCollectionName = nil }
        await store.send(\.view.createCollectionTapped) { $0.newCollectionName = "" }
        await store.send(\.view.cancelCollection) { $0.newCollectionName = nil }
    }

    @Test
    func failedSavePreservesDraftAndRetrySendsItOnce() async {
        struct WriteError: Error {}
        let imageData = [Self.data]
        let store = TestStore(initialState: CollectibleFeature.State(draft: Self.draft, imageData: imageData)) {
            CollectibleFeature()
        } withDependencies: {
            $0.apiClient.create.createListing = { _, _ in throw WriteError() }
        }
        await store.send(\.view.uploadItemTapped)
        await store.send(\.view.collectionTapped, "1") { $0.selectedCollectionId = "1" }
        await store.send(\.view.uploadItemTapped) { $0.isSaving = true }
        await store.receive(\.internal.saveFailed) {
            $0.isSaving = false
            $0.alert = .saveFailed
        }
        await store.send(.internal(.alert(.dismiss))) { $0.alert = nil }

        let clock = TestClock()
        var draft = Self.draft
        draft.collectionID = "1"
        store.dependencies.apiClient.create.createListing = { [draft] listing, images in
            #expect(listing == draft)
            #expect(images == imageData)
            try await clock.sleep(for: .seconds(1))
        }
        await store.send(\.view.uploadItemTapped) { $0.isSaving = true }
        await store.send(\.view.uploadItemTapped)
        await store.send(\.view.collectionTapped, "3")
        await clock.advance(by: .seconds(1))
        await store.receive(\.internal.saved) { $0.isSaving = false }
        await store.receive(\.delegate.listingCreated)
    }

    @Test
    func successfulSaveReachesParent() async {
        var state = CreateFeature.State(pickerMode: .single)
        state.itemDetails = .init()
        state.itemDetails?.collectible = .init()
        let store = TestStore(initialState: state) { CreateFeature() }
        let saved = CollectibleFeature.Action.delegate(.listingCreated)
        let child = ItemDetailsFeature.Action.internal(.collectible(.presented(saved)))
        await store.send(.internal(.itemDetails(.presented(child))))
        await store.receive(\.internal.itemDetails.presented.delegate.listingCreated)
        await store.receive(\.delegate.listingCreated)
    }
}
