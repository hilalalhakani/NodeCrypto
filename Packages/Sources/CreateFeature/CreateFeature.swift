import ComposableArchitecture
import Foundation
import SharedViews
import SwiftUI
import TCAHelpers

@Reducer
public struct CreateFeature: Sendable {
    @Dependency(\.dismiss) var dismiss
    @Dependency(\.uuid) var uuid

    public init() {}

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
        public var isNextButtonEnabled: Bool { !selectedImages.isEmpty && !picker.isLoading }
        public var selectedImages: [GalleryItem] = []
        @Presents public var itemDetails: ItemDetailsFeature.State? = nil

        public init(pickerMode: ImagesPicker.PickerMode) {
            self.picker = ImagesPicker.State(pickerMode: pickerMode)
        }
    }

    @CasePathable
    public enum Action: TCAFeatureAction, Sendable {
        case view(ViewAction)
        case `internal`(InternalAction)
        case delegate(DelegateAction)
    }

    @CasePathable
    public enum ViewAction: Sendable {
        case nextButtonTapped
        case backButtonTapped
    }

    @CasePathable
    public enum InternalAction: Sendable {
        case picker(ImagesPicker.Action)
        case itemDetails(PresentationAction<ItemDetailsFeature.Action>)
    }

    @CasePathable
    public enum DelegateAction: Sendable {
        case listingCreated
        case imageSelected(Image?, Data?)
        case multipleImagesSelected([(Image, Data)])
    }

    public var body: some ReducerOf<Self> {
        CombineReducers {
            Scope(state: \.picker, action: \.internal.picker) {
                ImagesPicker()
            }

            Reduce { state, action in
                switch action {
                case let .view(viewAction):
                    switch viewAction {
                    case .nextButtonTapped:
                        guard state.isNextButtonEnabled, state.itemDetails == nil else { return .none }
                        state.itemDetails = .init(imageData: state.selectedImages.map(\.data))
                        return .none

                    case .backButtonTapped:
                        return .run { _ in
                            await self.dismiss()
                        }
                    }

                case let .internal(internalAction):
                    switch internalAction {
                    case let .picker(.delegate(.loadSingleImage(image, data))):
                        guard let image, let data, !data.isEmpty else {
                            state.selectedImages = []
                            return .none
                        }
                        state.selectedImages = [GalleryItem(id: uuid(), image: image, data: data)]
                        return .send(.delegate(.imageSelected(image, data)))

                    case let .picker(.delegate(.loadMultipleImages(images))):
                        let images = images.filter { !$0.1.isEmpty }
                        let items = images.map { GalleryItem(id: self.uuid(), image: $0.0, data: $0.1) }
                        state.selectedImages = items
                        return .send(.delegate(.multipleImagesSelected(images)))

                    case .picker:
                        return .none

                    case .itemDetails(.presented(.delegate(.listingCreated))):
                        return .send(.delegate(.listingCreated))

                    case .itemDetails:
                        return .none
                    }

                case .delegate:
                    return .none
                }
            }
        }
        .ifLet(\.$itemDetails, action: \.internal.itemDetails) {
            ItemDetailsFeature()
        }
    }
}
