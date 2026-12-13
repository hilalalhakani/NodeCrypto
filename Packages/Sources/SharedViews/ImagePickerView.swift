import ComposableArchitecture
import PhotosUI
import SharedModels
import SwiftUI

@DependencyClient
struct PhotoDataLoader: Sendable {
    var load: @Sendable (_ item: PhotosPickerItem) async throws -> Data?
}

extension PhotoDataLoader: DependencyKey {
    static var liveValue: Self { Self(load: { try await $0.loadTransferable(type: Data.self) }) }
    static var testValue: Self { Self() }
}

extension DependencyValues {
    var photoDataLoader: PhotoDataLoader {
        get { self[PhotoDataLoader.self] }
        set { self[PhotoDataLoader.self] = newValue }
    }
}

@Reducer
public struct ImagesPicker {
    public init() {}

    public enum PickerMode: Equatable, Sendable {
        case single
        case multiple
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        @Presents public var alert: AlertState<Never>?
        public var isLoading = false
        public var pickerItem: PhotosPickerItem?
        public var pickerItems: [PhotosPickerItem] = []
        public let pickerMode: PickerMode

        public init(pickerMode: PickerMode = .single) {
            self.pickerMode = pickerMode
        }
    }

    @CasePathable
    public enum Delegate: Sendable {
        case multiplePhotosLoaded([(Image, Data)])
        case singlePhotoLoaded(Image?, Data?)
    }

    public enum Action: Sendable {
        case alert(PresentationAction<Never>)
        case delegate(Delegate)
        case multiplePhotosResponse(Result<[(Image, Data)], any Error>)
        case selectedMultiplePhotos([PhotosPickerItem])
        case selectedSinglePhoto(PhotosPickerItem?)
        case singlePhotoResponse(Result<(Image, Data), any Error>)
    }

    @Dependency(\.photoDataLoader) private var loader
    private enum CancelID { case load }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .selectedSinglePhoto(item):
                state.pickerItem = item
                state.alert = nil
                state.isLoading = item != nil
                guard let item else {
                    return .concatenate(.cancel(id: CancelID.load), .send(.delegate(.singlePhotoLoaded(nil, nil))))
                }
                return .run { [loader] send in
                    await send(.singlePhotoResponse(Result { try await Self.decode(item, using: loader) }))
                }
                .cancellable(id: CancelID.load, cancelInFlight: true)

            case let .selectedMultiplePhotos(items):
                state.pickerItems = items
                state.isLoading = !items.isEmpty
                state.alert = nil
                guard !items.isEmpty else {
                    return .concatenate(.cancel(id: CancelID.load), .send(.delegate(.multiplePhotosLoaded([]))))
                }
                return .run { [loader] send in
                    await send(.multiplePhotosResponse(Result {
                        var images: [(Image, Data)] = []
                        for item in items {
                            try Task.checkCancellation()
                            images.append(try await Self.decode(item, using: loader))
                        }
                        return images
                    }))
                }
                .cancellable(id: CancelID.load, cancelInFlight: true)

            case let .singlePhotoResponse(.success((image, data))):
                state.isLoading = false
                return .send(.delegate(.singlePhotoLoaded(image, data)))

            case let .multiplePhotosResponse(.success(images)):
                state.isLoading = false
                return .send(.delegate(.multiplePhotosLoaded(images)))

            case .singlePhotoResponse(.failure):
                state.pickerItem = nil
                state.isLoading = false
                state.alert = .photoLoadFailed
                return .none

            case .multiplePhotosResponse(.failure):
                state.pickerItems = []
                state.isLoading = false
                state.alert = .photoLoadFailed
                return .none

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }

    private static func decode(_ item: PhotosPickerItem, using loader: PhotoDataLoader) async throws -> (Image, Data) {
        guard let data = try await loader.load(item) else { throw CocoaError(.fileReadUnknown) }
        try Task.checkCancellation()
        guard let image = ImageDataResource(data: data).image else { throw CocoaError(.fileReadCorruptFile) }
        return (image, data)
    }
}

extension AlertState where Action == Never {
    static var photoLoadFailed: Self {
        Self {
            TextState("Unable to open the selected photo", bundle: .module)
        } actions: {
            ButtonState(role: .cancel) { TextState("OK") }
        }
    }
}

public struct ImagePickerView<Label: View>: View {
    @Bindable private var store: StoreOf<ImagesPicker>
    @State private var isPresented = false
    private let label: Label

    public init(store: StoreOf<ImagesPicker>, @ViewBuilder label: @MainActor () -> Label) {
        self.store = store
        self.label = label()
    }

    public var body: some View {
        let button = Button { isPresented = true } label: { label }
        Group {
            switch store.pickerMode {
            case .single:
                button.photosPicker(
                    isPresented: $isPresented,
                    selection: $store.pickerItem.sending(\.selectedSinglePhoto),
                    matching: .images
                )
            case .multiple:
                button.photosPicker(
                    isPresented: $isPresented,
                    selection: $store.pickerItems.sending(\.selectedMultiplePhotos),
                    selectionBehavior: .ordered,
                    matching: .images
                )
            }
        }
        .alert($store.scope(\.alert, action: \.alert))
    }
}
