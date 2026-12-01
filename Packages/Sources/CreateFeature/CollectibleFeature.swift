import APIClient
import ComposableArchitecture
import Foundation
import SharedModels

@Reducer
public struct CollectibleFeature: Sendable {
    @Dependency(\.apiClient.create.createListing) var createListing
    @Dependency(\.dismiss) var dismiss
    @Dependency(\.uuid) var uuid

    public init() {}

    public struct CollectionItem: Codable, Equatable, Identifiable, Sendable {
        public let id: String
        public let title: String
        public let imageName: String?

        public init(id: String, title: String, imageName: String? = nil) {
            self.id = id
            self.title = title
            self.imageName = imageName
        }
    }

    @ObservableState
    public struct State: Equatable, Sendable {
        static let featured = [
            CollectionItem(id: "1", title: "The great collection", imageName: "Collection1"),
            CollectionItem(id: "3", title: "Bento\nillustration", imageName: "Collection3"),
            CollectionItem(id: "4", title: "Robot\ncollection", imageName: "Collection4"),
            CollectionItem(id: "5", title: "Amazing\ncollection", imageName: "Collection5")
        ]
        @Shared(.fileStorage(.documentsDirectory.appending(path: "nodecrypto-collections.json")))
        public var customCollections: [CollectionItem] = []
        public var collections: [CollectionItem] { Self.featured + customCollections }

        public var selectedCollectionId: String?
        @Presents public var collectionForm: CollectionForm.State?
        public var isSaving = false
        @Presents public var alert: AlertState<Never>?
        public let draft: ListingDraft?
        public let imageData: [Data]

        public init(draft: ListingDraft? = nil, imageData: [Data] = []) {
            self.draft = draft
            self.imageData = imageData
        }
    }

    public enum Action: ViewAction, Sendable {
        case alert(PresentationAction<Never>)
        case collectionForm(PresentationAction<CollectionForm.Action>)
        case saveResponse(Result<Void, any Error>)
        case view(View)
        case delegate(Delegate)

        @CasePathable
        public enum View: Sendable {
            case backButtonTapped
            case createCollectionTapped
            case confirmCollection
            case cancelCollection
            case collectionTapped(String)
            case uploadItemTapped
        }

        @CasePathable
        public enum Delegate: Sendable {
            case listingCreated
        }
    }

    @Reducer
    public struct CollectionForm: Sendable {
        @ObservableState
        public struct State: Equatable, Sendable {
            public var name = ""
            var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

            public init() {}
        }

        public enum Action: BindableAction, Sendable {
            case binding(BindingAction<State>)
        }

        public var body: some ReducerOf<Self> {
            BindingReducer()
        }
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.backButtonTapped):
                guard !state.isSaving else { return .none }
                return .run { _ in await dismiss() }

            case .view(.createCollectionTapped):
                guard !state.isSaving, state.collectionForm == nil else { return .none }
                state.collectionForm = .init()

            case .view(.confirmCollection):
                guard let name = state.collectionForm?.trimmedName,
                      !name.isEmpty else { return .none }
                if let existing = state.collections.first(where: { $0.title.localizedCaseInsensitiveCompare(name) == .orderedSame }) {
                    state.selectedCollectionId = existing.id
                } else {
                    let collection = CollectionItem(id: uuid().uuidString, title: name)
                    state.$customCollections.withLock { $0.append(collection) }
                    state.selectedCollectionId = collection.id
                }
                state.collectionForm = nil

            case .view(.cancelCollection):
                state.collectionForm = nil

            case let .view(.collectionTapped(id)):
                guard !state.isSaving, state.collections.contains(where: { $0.id == id }) else { return .none }
                state.selectedCollectionId = id

            case .view(.uploadItemTapped):
                guard !state.isSaving, var draft = state.draft, !state.imageData.isEmpty,
                      let collectionID = state.selectedCollectionId,
                      state.collections.contains(where: { $0.id == collectionID }) else { return .none }
                state.isSaving = true
                draft.collectionID = collectionID
                return .run { [draft, images = state.imageData] send in
                    await send(.saveResponse(Result { try await createListing(draft, images) }))
                }

            case .saveResponse(.success):
                state.isSaving = false
                return .send(.delegate(.listingCreated))

            case .saveResponse(.failure):
                state.isSaving = false
                state.alert = .saveFailed

            case .alert, .collectionForm, .delegate:
                break
            }
            return .none
        }
        .ifLet(\.$alert, action: \.alert)
        .ifLet(\.$collectionForm, action: \.collectionForm) {
            CollectionForm()
        }
    }
}

extension AlertState where Action == Never {
    static var saveFailed: Self {
        Self {
            TextState("Could not save collectible", bundle: .module)
        } message: {
            TextState("Your selections are still here. Try saving again.", bundle: .module)
        }
    }
}
