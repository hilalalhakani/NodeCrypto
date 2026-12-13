import ComposableArchitecture
import Foundation
import SharedViews
import SwiftUI

@Reducer
public struct CreateFeature: Sendable {
    @Dependency(\.dismiss) private var dismiss
    @Dependency(\.uuid) private var uuid

    public init() {}

    public struct GalleryItem: Identifiable, Equatable, Sendable {
        public let id: UUID
        public let image: Image
        public let data: Data

        public init(id: UUID, image: Image, data: Data) {
            self.id = id
            self.image = image
            self.data = data
        }
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        public var path = StackState<CreatePath.State>()
        public var picker: ImagesPicker.State
        public var selectedImages: IdentifiedArrayOf<GalleryItem> = []

        public var isNextButtonEnabled: Bool { !selectedImages.isEmpty && !picker.isLoading }

        public init(pickerMode: ImagesPicker.PickerMode) {
            self.picker = ImagesPicker.State(pickerMode: pickerMode)
        }
    }

    public enum Action: ViewAction, Sendable {
        case delegate(Delegate)
        case path(StackActionOf<CreatePath>)
        case picker(ImagesPicker.Action)
        case view(View)

        @CasePathable
        public enum View: Sendable {
            case backButtonTapped
            case nextButtonTapped
        }

        @CasePathable
        public enum Delegate: Sendable {
            case listingCreated
        }
    }

    public var body: some ReducerOf<Self> {
        CombineReducers {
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

                case let .picker(.delegate(.singlePhotoLoaded(image, data))):
                    guard let image, let data, !data.isEmpty else {
                        state.selectedImages = []
                        return .none
                    }
                    state.selectedImages = [GalleryItem(id: uuid(), image: image, data: data)]
                    return .none

                case let .picker(.delegate(.multiplePhotosLoaded(images))):
                    state.selectedImages = .init(uniqueElements: images.compactMap { image, data in
                        data.isEmpty ? nil : GalleryItem(id: uuid(), image: image, data: data)
                    })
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
        }
        .forEach(\.path, action: \.path) {
            CreatePath.body
        }
    }
}
