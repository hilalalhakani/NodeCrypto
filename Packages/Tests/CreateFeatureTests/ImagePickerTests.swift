import ComposableArchitecture
import Foundation
import PhotosUI
import SwiftUI
@testable import SharedViews
import Testing

@MainActor
struct ImagePickerTests {
    @Test
    func clearingSelectionCancelsAnInFlightLoad() async {
        let item = PhotosPickerItem(itemIdentifier: "first")
        let store = TestStore(initialState: ImagesPicker.State()) { ImagesPicker() } withDependencies: {
            $0.photoDataLoader.load = { _ in
                try await Task.sleep(for: .seconds(60))
                return nil
            }
        }

        await store.send(.selectedSinglePhoto(item)) {
            $0.pickerItem = item
            $0.isLoading = true
        }
        await store.send(.selectedSinglePhoto(nil)) {
            $0.pickerItem = nil
            $0.isLoading = false
        }
        await store.receive(\.delegate)
        await store.finish()
    }

    @Test(arguments: [Data(), Data([0, 1, 2])])
    func unreadableDataAllowsRetry(_ data: Data) async {
        let item = PhotosPickerItem(itemIdentifier: "unreadable")
        let store = TestStore(initialState: ImagesPicker.State()) { ImagesPicker() } withDependencies: {
            $0.photoDataLoader.load = { _ in data }
        }

        await store.send(.selectedSinglePhoto(item)) {
            $0.pickerItem = item
            $0.isLoading = true
        }
        await store.receive(\.loadSingleImage) {
            $0.pickerItem = nil
            $0.isLoading = false
            $0.showsLoadError = true
        }
        await store.send(.binding(.set(\.showsLoadError, false))) { $0.showsLoadError = false }
    }

    @Test
    func batchLoadsEachPhotoOnceInSelectionOrder() async throws {
        let pixel = try #require(Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j9ZkAAAAASUVORK5CYII="))
        let items = ["one", "two"].map(PhotosPickerItem.init(itemIdentifier:))
        let requested = LockIsolated<[String?]>([])
        let store = TestStore(initialState: ImagesPicker.State(pickerMode: .multiple)) { ImagesPicker() } withDependencies: {
            $0.photoDataLoader.load = { item in
                requested.withValue { $0.append(item.itemIdentifier) }
                return pixel
            }
        }

        await store.send(.selectedMultiplePhotos(items)) {
            $0.pickerItems = items
            $0.isLoading = true
        }
        await store.receive(\.loadMultipleImages) { $0.isLoading = false }
        await store.receive(\.delegate)
        #expect(requested.value == ["one", "two"])
    }

    @Test
    func emptyMultipleSelectionPublishesAnEmptyGallery() async {
        let store = TestStore(initialState: ImagesPicker.State(pickerMode: .multiple)) { ImagesPicker() }

        await store.send(.selectedMultiplePhotos([]))
        await store.receive(\.loadMultipleImages)
        await store.receive(\.delegate)
    }
}
