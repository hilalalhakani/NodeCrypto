import ComposableArchitecture
import CustomDump
import DependenciesTestSupport
import Foundation
import PhotosUI
@testable import SharedViews
import SwiftUI
import Testing

@Suite(.dependencies)
@MainActor
struct ImagePickerTests {
    @Test
    func clearingSelectionCancelsAnInFlightLoad() async {
        let item = PhotosPickerItem(itemIdentifier: "first")
        let store = TestStore(initialState: ImagesPicker.State()) { ImagesPicker() } withDependencies: {
            $0.photoDataLoader.load = { _ in try await Task.never() }
        }

        await store.send(.selectedSinglePhoto(item)) {
            $0.pickerItem = item
            $0.isLoading = true
        }
        await store.send(.selectedSinglePhoto(nil)) {
            $0.pickerItem = nil
            $0.isLoading = false
        }
        await store.receive({
            guard case .delegate(.singlePhotoLoaded(nil, nil)) = $0 else { return false }
            return true
        })
        await store.finish()
    }

    @Test(arguments: [nil, Data(), Data([0, 1, 2])] as [Data?])
    func unreadableDataAllowsRetry(_ data: Data?) async {
        let item = PhotosPickerItem(itemIdentifier: "unreadable")
        let store = TestStore(initialState: ImagesPicker.State()) { ImagesPicker() } withDependencies: {
            $0.photoDataLoader.load = { _ in data }
        }

        await store.send(.selectedSinglePhoto(item)) {
            $0.pickerItem = item
            $0.isLoading = true
        }
        await store.receive(\.singlePhotoResponse) {
            $0.pickerItem = nil
            $0.isLoading = false
            $0.alert = .photoLoadFailed
        }
        await store.send(\.alert.dismiss) { $0.alert = nil }
    }

    @Test(arguments: [false, true])
    func batchLoadsInOrderAndNeverPublishesAPartialSelection(unreadableSecondPhoto: Bool) async throws {
        let pixel = try #require(Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j9ZkAAAAASUVORK5CYII="))
        let items = ["one", "two"].map(PhotosPickerItem.init(itemIdentifier:))
        let requested = LockIsolated<[String?]>([])
        let store = TestStore(initialState: ImagesPicker.State(pickerMode: .multiple)) { ImagesPicker() } withDependencies: {
            $0.photoDataLoader.load = { item in
                requested.withValue { $0.append(item.itemIdentifier) }
                return unreadableSecondPhoto && item.itemIdentifier == "two" ? nil : pixel
            }
        }

        await store.send(.selectedMultiplePhotos(items)) {
            $0.pickerItems = items
            $0.isLoading = true
        }
        if unreadableSecondPhoto {
            await store.receive(\.multiplePhotosResponse) {
                $0.pickerItems.removeAll()
                $0.isLoading = false
                $0.alert = .photoLoadFailed
            }
        } else {
            await store.receive(\.multiplePhotosResponse) { $0.isLoading = false }
            await store.receive({
                guard case let .delegate(.multiplePhotosLoaded(images)) = $0 else { return false }
                return images.map(\.1) == [pixel, pixel]
            })
        }
        expectNoDifference(requested.value, ["one", "two"])
    }

    @Test
    func clearingMultipleSelectionCancelsLoadAndPublishesAnEmptyGallery() async {
        let items = [PhotosPickerItem(itemIdentifier: "first")]
        let store = TestStore(initialState: ImagesPicker.State(pickerMode: .multiple)) {
            ImagesPicker()
        } withDependencies: {
            $0.photoDataLoader.load = { _ in try await Task.never() }
        }

        await store.send(.selectedMultiplePhotos(items)) {
            $0.pickerItems = items
            $0.isLoading = true
        }
        await store.send(.selectedMultiplePhotos([])) {
            $0.pickerItems = []
            $0.isLoading = false
        }
        await store.receive({
            guard case let .delegate(.multiplePhotosLoaded(images)) = $0 else { return false }
            return images.isEmpty
        })
        await store.finish()
    }
}
