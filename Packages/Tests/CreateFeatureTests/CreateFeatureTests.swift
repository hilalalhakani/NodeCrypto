import APIClient
import ComposableArchitecture
@testable import CreateFeature
import CustomDump
import DependenciesTestSupport
import Foundation
import SharedModels
import SharedViews
import SQLiteData
import SwiftUI
import Testing

@Suite(.dependencies {
    try $0.bootstrapDatabase()
    $0.uuid = .incrementing
})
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
        }

        await store.send(\.view.nextButtonTapped)
        await store.send(.picker(.delegate(.singlePhotoLoaded(Self.image, Self.data)))) {
            $0.selectedImages = [.init(id: UUID(0), image: Self.image, data: Self.data)]
        }
        await store.send(\.view.nextButtonTapped) {
            $0.path.append(.itemDetails(.init()))
        }
        await store.send(\.view.nextButtonTapped)
        await store.send(.picker(.delegate(.singlePhotoLoaded(nil, nil))))
        await store.send(\.path.popFrom, 0) { $0.path.removeAll() }
        await store.send(.picker(.delegate(.singlePhotoLoaded(nil, nil)))) {
            $0.selectedImages.removeAll()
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
        await store.send(.picker(.selectedSinglePhoto(nil))) {
            $0.picker.isLoading = false
        }
        await store.receive(\.picker.delegate) {
            $0.selectedImages.removeAll()
        }
        await store.send(\.view.nextButtonTapped)
    }

    @Test
    func multiplePhotosKeepSelectionOrderAndSkipEmptyData() async {
        let store = TestStore(initialState: CreateFeature.State(pickerMode: .multiple)) {
            CreateFeature()
        }

        let next = Data([3])
        await store.send(.picker(.delegate(.multiplePhotosLoaded([
            (Self.image, Self.data), (Self.image, Data()), (Self.image, next)
        ])))) {
            $0.selectedImages = [
                .init(id: UUID(0), image: Self.image, data: Self.data),
                .init(id: UUID(1), image: Self.image, data: next)
            ]
        }
        await store.send(.picker(.delegate(.multiplePhotosLoaded([])))) {
            $0.selectedImages.removeAll()
        }
    }

    @Test
    func itemDetailsNormalizesNameAndPrice() async {
        let store = TestStore(initialState: ItemDetailsFeature.State()) { ItemDetailsFeature() }
        await store.send(\.view.nextButtonTapped)
        await store.send(\.view.binding.label, " Photo ") { $0.label = " Photo " }
        await store.send(\.view.binding.description, "My landscape") { $0.description = "My landscape" }
        await store.send(\.view.binding.price, "2,5") { $0.price = "2,5" }
        await store.send(\.view.nextButtonTapped)
        await store.receive(\.delegate.continueTapped, Self.draft)
    }

    @Test
    func changingListingOptionsCarriesValuesIntoDraft() async {
        let store = TestStore(initialState: ItemDetailsFeature.State()) { ItemDetailsFeature() }
        await store.send(\.view.binding.label, "Print") { $0.label = "Print" }
        await store.send(\.view.binding.price, "5") { $0.price = "5" }
        await store.send(\.view.liveAuctionTapped) { $0.isFixedPrice = false }
        await store.send(\.view.fixedPriceTapped) { $0.isFixedPrice = true }
        await store.send(\.view.liveAuctionTapped) { $0.isFixedPrice = false }
        await store.send(\.view.binding.currency, "BTC") { $0.currency = "BTC" }
        await store.send(\.view.binding.royalties, "5") { $0.royalties = "5" }
        await store.send(\.view.binding.isUnlockOncePurchased, true) { $0.isUnlockOncePurchased = true }

        await store.send(\.view.nextButtonTapped)
        await store.receive(\.delegate.continueTapped, ListingDraft(
            name: "Print", description: "", price: "5", currency: "BTC", royalties: "5",
            isFixedPrice: false, isUnlockOncePurchased: true, isPutOnSale: true, collectionID: ""
        ))
    }

    @Test(arguments: ["", "0", "-1", ".", "2ETH", "1.2.3", " "])
    func invalidSalePriceCannotContinue(_ price: String) async {
        var state = ItemDetailsFeature.State()
        state.label = "Photo"
        state.price = price
        let store = TestStore(initialState: state) { ItemDetailsFeature() }
        await store.send(\.view.nextButtonTapped)
    }

    @Test
    func keepingItemOffSaleRequiresOnlyName() async {
        let store = TestStore(initialState: ItemDetailsFeature.State()) { ItemDetailsFeature() }
        await store.send(\.view.binding.isPutOnSale, false) { $0.isPutOnSale = false }
        await store.send(\.view.binding.label, "  ") { $0.label = "  " }
        await store.send(\.view.nextButtonTapped)
        await store.send(\.view.binding.label, "Photo") { $0.label = "Photo" }
        var expected = Self.draft
        expected.price = ""
        expected.description = ""
        expected.isPutOnSale = false
        await store.send(\.view.nextButtonTapped)
        await store.receive(\.delegate.continueTapped, expected)
    }

    @Test
    func customCollectionTrimsAndReusesName() async throws {
        let store = TestStore(initialState: CollectibleFeature.State()) {
            CollectibleFeature()
        }
        await store.send(\.view.collectionTapped, "missing")
        await store.send(\.view.createCollectionButtonTapped) { $0.destination = .collectionForm(.init()) }
        await store.send(\.destination.collectionForm.createButtonTapped)
        await store.send(\.destination.collectionForm.binding.name, " Maps ") {
            $0.destination?.modify(\.collectionForm) { $0.name = " Maps " }
        }
        await store.send(\.destination.collectionForm.createButtonTapped) {
            $0.destination?.modify(\.collectionForm) { $0.isSaving = true }
        }
        await store.receive(\.collectionResponse.success, UUID(0).uuidString) {
            $0.selectedCollectionId = UUID(0).uuidString
            $0.destination = nil
        }
        try await store.state.$customCollections.load()
        expectNoDifference(store.state.customCollections, [.init(id: UUID(0).uuidString, title: "Maps")])
        await store.send(\.view.createCollectionButtonTapped) { $0.destination = .collectionForm(.init()) }
        await store.send(\.destination.collectionForm.binding.name, "maps") {
            $0.destination?.modify(\.collectionForm) { $0.name = "maps" }
        }
        await store.send(\.destination.collectionForm.createButtonTapped) { $0.destination = nil }
        await store.send(\.view.createCollectionButtonTapped) { $0.destination = .collectionForm(.init()) }
        await store.send(\.destination.collectionForm.cancelButtonTapped) { $0.destination = nil }
        await store.send(\.view.createCollectionButtonTapped) { $0.destination = .collectionForm(.init()) }
        await store.send(\.destination.dismiss) { $0.destination = nil }

        let reopened = CollectibleFeature.State()
        try await reopened.$customCollections.load()
        expectNoDifference(reopened.customCollections, [.init(id: UUID(0).uuidString, title: "Maps")])
    }

    @Test
    func collectionWriteFailurePreservesNameAndRetryInsertsInOrder() async throws {
        @Dependency(\.defaultDatabase) var database
        let initial = CollectionItem(id: UUID(0).uuidString, title: "First")
        try await database.write { db in
            try CollectionItem.insert { initial }.execute(db)
        }
        let state = CollectibleFeature.State()
        try await state.$customCollections.load()
        let store = TestStore(initialState: state) { CollectibleFeature() }
        await store.send(\.view.createCollectionButtonTapped) { $0.destination = .collectionForm(.init()) }
        await store.send(\.destination.collectionForm.binding.name, "Second") {
            $0.destination?.modify(\.collectionForm) { $0.name = "Second" }
        }
        await store.send(\.destination.collectionForm.createButtonTapped) {
            $0.destination?.modify(\.collectionForm) { $0.isSaving = true }
        }
        await store.receive(\.collectionResponse.failure) {
            $0.destination?.modify(\.collectionForm) {
                $0.isSaving = false
                $0.saveFailed = true
            }
        }
        await store.send(\.destination.collectionForm.createButtonTapped) {
            $0.destination?.modify(\.collectionForm) {
                $0.isSaving = true
                $0.saveFailed = false
            }
        }
        await store.receive(\.collectionResponse.success, UUID(1).uuidString) {
            $0.selectedCollectionId = UUID(1).uuidString
            $0.destination = nil
        }
        try await store.state.$customCollections.load()
        expectNoDifference(store.state.customCollections, [
            initial, CollectionItem(id: UUID(1).uuidString, title: "Second", position: 1)
        ])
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
        await store.send(\.view.saveCollectibleButtonTapped)
        await store.send(\.view.collectionTapped, "1") { $0.selectedCollectionId = "1" }
        await store.send(\.view.saveCollectibleButtonTapped) { $0.isSaving = true }
        await store.receive(\.saveResponse) {
            $0.isSaving = false
            $0.destination = .alert(.saveFailed)
        }
        await store.send(\.view.createCollectionButtonTapped)
        await store.send(\.view.saveCollectibleButtonTapped)
        await store.send(\.destination.dismiss) { $0.destination = nil }

        let (saveResults, finishSaving) = AsyncStream<Void>.makeStream()
        var draft = Self.draft
        draft.collectionID = "1"
        store.dependencies.apiClient.create.createListing = { [draft] listing, images in
            expectNoDifference(listing, draft)
            expectNoDifference(images, imageData)
            guard await saveResults.first(where: { _ in true }) != nil else {
                throw CancellationError()
            }
        }
        await store.send(\.view.saveCollectibleButtonTapped) { $0.isSaving = true }
        await store.send(\.view.saveCollectibleButtonTapped)
        await store.send(\.view.collectionTapped, "3")
        finishSaving.yield(())
        finishSaving.finish()
        await store.receive(\.saveResponse) { $0.isSaving = false }
        await store.receive(\.delegate.listingCreated)
    }

    @Test
    func saveFlowsThroughThePresentedCollectionStep() async {
        var state = CreateFeature.State(pickerMode: .single)
        state.selectedImages = [.init(id: UUID(0), image: Self.image, data: Self.data)]
        let data = Self.data
        var listing = Self.draft
        listing.collectionID = "1"
        let store = TestStore(initialState: state) {
            CreateFeature()
        } withDependencies: {
            $0.apiClient.create.createListing = { [listing] draft, images in
                expectNoDifference(draft, listing)
                expectNoDifference(images, [data])
            }
        }

        await store.send(\.view.nextButtonTapped) {
            $0.path.append(.itemDetails(.init()))
        }
        await store.send(\.path[id: 0].itemDetails.view.binding.label, "Photo") {
            $0.path[id: 0]?.modify(\.itemDetails) { $0.label = "Photo" }
        }
        await store.send(\.path[id: 0].itemDetails.view.binding.description, "My landscape") {
            $0.path[id: 0]?.modify(\.itemDetails) { $0.description = "My landscape" }
        }
        await store.send(\.path[id: 0].itemDetails.view.binding.price, "2.5") {
            $0.path[id: 0]?.modify(\.itemDetails) { $0.price = "2.5" }
        }
        await store.send(\.path[id: 0].itemDetails.view.nextButtonTapped)
        await store.receive(\.path[id: 0].itemDetails.delegate.continueTapped, Self.draft) {
            $0.path[id: 1] = .collectible(.init(draft: Self.draft, imageData: [Self.data]))
        }

        await store.send(\.path[id: 1].collectible.view.backButtonTapped)
        await store.receive(\.path.popFrom) { $0.path.removeLast() }
        expectNoDifference(store.state.path[id: 0]?.itemDetails?.label, "Photo")

        await store.send(\.path[id: 0].itemDetails.view.nextButtonTapped)
        await store.receive(\.path[id: 0].itemDetails.delegate.continueTapped, Self.draft) {
            $0.path[id: 2] = .collectible(.init(draft: Self.draft, imageData: [Self.data]))
        }
        await store.send(\.path[id: 2].collectible.view.collectionTapped, "1") {
            $0.path[id: 2]?.modify(\.collectible) { $0.selectedCollectionId = "1" }
        }
        await store.send(\.path[id: 2].collectible.view.saveCollectibleButtonTapped) {
            $0.path[id: 2]?.modify(\.collectible) { $0.isSaving = true }
        }
        await store.receive(\.path[id: 2].collectible.saveResponse) {
            $0.path[id: 2]?.modify(\.collectible) { $0.isSaving = false }
        }
        await store.receive(\.path[id: 2].collectible.delegate.listingCreated)
        await store.receive(\.delegate.listingCreated)
    }
}
