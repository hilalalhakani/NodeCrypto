import APIClient
import ComposableArchitecture
import Foundation
import SharedModels
import SQLiteData

@Reducer
public struct CollectibleFeature: Sendable {
    @Dependency(\.apiClient.create.createListing) private var createListing
    @Dependency(\.defaultDatabase) private var database
    @Dependency(\.dismiss) private var dismiss
    @Dependency(\.uuid) private var uuid

    public init() {}

    @ObservableState
    public struct State: Equatable, Sendable {
        static let featured = [
            CollectionItem(id: "1", title: "The great collection", imageName: "Collection1"),
            CollectionItem(id: "3", title: "Bento\nillustration", imageName: "Collection3"),
            CollectionItem(id: "4", title: "Robot\ncollection", imageName: "Collection4"),
            CollectionItem(id: "5", title: "Amazing\ncollection", imageName: "Collection5")
        ]

        @FetchAll(CollectionItem.order(by: \.position)) public var customCollections
        @Presents public var destination: Destination.State?
        public let draft: ListingDraft?
        public let imageData: [Data]
        public var isSaving = false
        public var selectedCollectionId: String?

        public var collections: [CollectionItem] { Self.featured + customCollections }

        public init(draft: ListingDraft? = nil, imageData: [Data] = []) {
            self.draft = draft
            self.imageData = imageData
        }
    }

    @Reducer
    public enum Destination {
        case alert(AlertState<Never>)
        case collectionForm(CollectionForm)
    }

    public enum Action: ViewAction, Sendable {
        case collectionResponse(Result<String, any Error>)
        case delegate(Delegate)
        case destination(PresentationAction<Destination.Action>)
        case saveResponse(Result<Void, any Error>)
        case view(View)

        @CasePathable
        public enum View: Sendable {
            case backButtonTapped
            case collectionTapped(String)
            case createCollectionButtonTapped
            case saveCollectibleButtonTapped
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
            public var isSaving = false
            public var name = ""
            public var saveFailed = false
            var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

            public init() {}
        }

        public enum Action: BindableAction, Sendable {
            case binding(BindingAction<State>)
            case cancelButtonTapped
            case createButtonTapped
        }

        public var body: some ReducerOf<Self> {
            BindingReducer()
        }
    }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.backButtonTapped):
                guard !state.isSaving, state.destination == nil else { return .none }
                return .run { _ in await dismiss() }

            case .view(.createCollectionButtonTapped):
                guard !state.isSaving, state.destination == nil else { return .none }
                state.destination = .collectionForm(.init())

            case .destination(.presented(.collectionForm(.createButtonTapped))):
                guard let form = state.destination?.collectionForm,
                      !form.isSaving, !form.trimmedName.isEmpty else { return .none }
                let name = form.trimmedName
                if let existing = state.collections.first(where: {
                    $0.title.replacingOccurrences(of: "\n", with: " ").localizedCaseInsensitiveCompare(name) == .orderedSame
                }) {
                    state.selectedCollectionId = existing.id
                    state.destination = nil
                    return .none
                }
                state.destination?.modify(\.collectionForm) {
                    $0.isSaving = true
                    $0.saveFailed = false
                }
                return .run { send in
                    await send(.collectionResponse(Result { try await saveCollection(named: name) }))
                }

            case let .collectionResponse(.success(id)):
                state.selectedCollectionId = id
                state.destination = nil

            case .collectionResponse(.failure):
                state.destination?.modify(\.collectionForm) {
                    $0.isSaving = false
                    $0.saveFailed = true
                }

            case .destination(.presented(.collectionForm(.cancelButtonTapped))):
                guard state.destination?.collectionForm?.isSaving == false else { return .none }
                state.destination = nil

            case let .view(.collectionTapped(id)):
                guard !state.isSaving, state.destination == nil,
                      state.collections.contains(where: { $0.id == id }) else { return .none }
                state.selectedCollectionId = id

            case .view(.saveCollectibleButtonTapped):
                guard !state.isSaving, state.destination == nil, var draft = state.draft, !state.imageData.isEmpty,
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
                state.destination = .alert(.saveFailed)

            case .destination, .delegate:
                break
            }
            return .none
        }
        .ifLet(\.$destination, action: \.destination)
    }

    private func saveCollection(named name: String) async throws -> String {
        let id = uuid().uuidString
        try await database.write { db in
            let position = try CollectionItem.fetchCount(db)
            try CollectionItem.insert {
                CollectionItem(id: id, title: name, position: position)
            }.execute(db)
        }
        return id
    }
}

extension CollectibleFeature.Destination.State: Equatable, Sendable {}
extension CollectibleFeature.Destination.Action: Sendable {}

extension AlertState where Action == Never {
    static var saveFailed: Self {
        Self {
            TextState("Could not save collectible", bundle: .module)
        } message: {
            TextState("Your selections are still here. Try saving again.", bundle: .module)
        }
    }
}
