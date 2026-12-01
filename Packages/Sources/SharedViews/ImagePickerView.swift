import ComposableArchitecture
import PhotosUI
import SwiftUI

struct PhotoDataLoader: DependencyKey {
    var load: @Sendable (PhotosPickerItem) async throws -> Data?

    static let liveValue = Self { try await $0.loadTransferable(type: Data.self) }
    static let testValue = Self { _ in throw CocoaError(.fileReadUnknown) }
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
        public var pickerItem: PhotosPickerItem?
        public var pickerItems: [PhotosPickerItem] = []
        public var pickerMode: PickerMode
        public var isLoading = false
        public var showsLoadError = false

        public init(pickerMode: PickerMode = .single) {
            self.pickerMode = pickerMode
        }
    }

    public enum Delegate: Sendable {
        case loadSingleImage(Image?, Data?)
        case loadMultipleImages([(Image, Data)])
    }

    public enum Action: BindableAction, Sendable {
        case binding(BindingAction<State>)
        case selectedSinglePhoto(PhotosPickerItem?)
        case selectedMultiplePhotos([PhotosPickerItem])
        case loadSingleImage(Result<(Image?, Data?), Error>)
        case loadMultipleImages(Result<[(Image, Data)], Error>)
        case delegate(Delegate)
    }

    @Dependency(\.photoDataLoader) private var loader
    private enum CancelID { case load }

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case let .selectedSinglePhoto(item):
                state.pickerItem = item
                state.showsLoadError = false
                state.isLoading = item != nil
                guard let item else {
                    return .concatenate(.cancel(id: CancelID.load), .send(.delegate(.loadSingleImage(nil, nil))))
                }
                return .run { [loader] send in
                    let (image, data) = try await Self.decode(item, using: loader)
                    await send(.loadSingleImage(.success((image, data))))
                } catch: { error, send in
                    await send(.loadSingleImage(.failure(error)))
                }
                .cancellable(id: CancelID.load, cancelInFlight: true)

            case let .selectedMultiplePhotos(items):
                state.pickerItems = items
                state.isLoading = !items.isEmpty
                state.showsLoadError = false
                return .run { [loader] send in
                    var images: [(Image, Data)] = []
                    for item in items {
                        try Task.checkCancellation()
                        images.append(try await Self.decode(item, using: loader))
                    }
                    await send(.loadMultipleImages(.success(images)))
                } catch: { error, send in
                    await send(.loadMultipleImages(.failure(error)))
                }
                .cancellable(id: CancelID.load, cancelInFlight: true)

            case let .loadSingleImage(.success((image, data))):
                state.isLoading = false
                return .send(.delegate(.loadSingleImage(image, data)))

            case let .loadMultipleImages(.success(images)):
                state.isLoading = false
                return .send(.delegate(.loadMultipleImages(images)))

            case .loadSingleImage(.failure):
                state.pickerItem = nil
                state.isLoading = false
                state.showsLoadError = true
                return .none

            case .loadMultipleImages(.failure):
                state.pickerItems = []
                state.isLoading = false
                state.showsLoadError = true
                return .none

            case .binding, .delegate:
                return .none
            }
        }
    }

    private static func decode(_ item: PhotosPickerItem, using loader: PhotoDataLoader) async throws -> (Image, Data) {
        guard let data = try await loader.load(item) else { throw CocoaError(.fileReadUnknown) }
        #if canImport(UIKit)
        guard let image = UIImage(data: data) else { throw CocoaError(.fileReadCorruptFile) }
        return (Image(uiImage: image), data)
        #else
        guard let image = NSImage(data: data) else { throw CocoaError(.fileReadCorruptFile) }
        return (Image(nsImage: image), data)
        #endif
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
                button.photosPicker(isPresented: $isPresented, selection: $store.pickerItem.sending(\.selectedSinglePhoto), matching: .images)
            case .multiple:
                button.photosPicker(isPresented: $isPresented, selection: $store.pickerItems.sending(\.selectedMultiplePhotos), matching: .images)
            }
        }
        .alert(Text("Unable to open the selected photo", bundle: .module), isPresented: $store.showsLoadError) {
            Button("OK", role: .cancel) {}
        }
    }
}
