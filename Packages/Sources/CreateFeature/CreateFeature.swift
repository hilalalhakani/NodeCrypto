import ComposableArchitecture
import Foundation
import SharedViews
import SwiftUI

@Reducer
public struct CreateFeature: Sendable {
    @Dependency(\.dismiss) var dismiss
    @Dependency(\.uuid) var uuid

    public init() {}

    @Reducer
    public enum Path {
        case itemDetails(ItemDetailsFeature)
        case collectible(CollectibleFeature)
    }

    public struct GalleryItem: Identifiable, Equatable, Sendable {
        public let id: UUID
        public let image: Image
        public let data: Data

        public init(id: UUID = UUID(), image: Image, data: Data) {
            self.id = id
            self.image = image
            self.data = data
        }
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        public var picker: ImagesPicker.State
        public var selectedImages: [GalleryItem] = []
        public var path = StackState<Path.State>()

        public var isNextButtonEnabled: Bool { !selectedImages.isEmpty && !picker.isLoading }

        public init(pickerMode: ImagesPicker.PickerMode) {
            self.picker = ImagesPicker.State(pickerMode: pickerMode)
        }
    }

    public enum Action: ViewAction, Sendable {
        case path(StackActionOf<Path>)
        case picker(ImagesPicker.Action)
        case view(View)
        case delegate(Delegate)

        @CasePathable
        public enum View: Sendable {
            case nextButtonTapped
            case backButtonTapped
        }

        @CasePathable
        public enum Delegate: Sendable {
            case listingCreated
        }
    }

    public var body: some ReducerOf<Self> {
        Scope(\.picker, action: \.picker) {
            ImagesPicker()
        }
        Reduce { state, action in
            switch action {
            case .view(.nextButtonTapped):
                guard state.isNextButtonEnabled, state.path.isEmpty else { return .none }
                state.path.append(.itemDetails(.init()))
                return .none

            case .view(.backButtonTapped):
                return .run { _ in await dismiss() }

            case .picker(.delegate) where !state.path.isEmpty:
                return .none

            case let .picker(.delegate(.loadSingleImage(image, data))):
                guard let image, let data, !data.isEmpty else {
                    state.selectedImages = []
                    return .none
                }
                state.selectedImages = [GalleryItem(id: uuid(), image: image, data: data)]
                return .none

            case let .picker(.delegate(.loadMultipleImages(images))):
                state.selectedImages = images.filter { !$0.1.isEmpty }.map { image, data in
                    GalleryItem(id: uuid(), image: image, data: data)
                }
                return .none

            case let .path(.element(id, .itemDetails(.delegate(.continueTapped(draft))))):
                guard id == state.path.ids.last else { return .none }
                state.path.append(.collectible(.init(draft: draft, imageData: state.selectedImages.map(\.data))))
                return .none

            case .path(.element(_, .collectible(.delegate(.listingCreated)))):
                return .send(.delegate(.listingCreated))

            case .path, .picker, .delegate:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
    }
}

extension CreateFeature.Path.State: Equatable, Sendable {}
extension CreateFeature.Path.Action: Sendable {}
