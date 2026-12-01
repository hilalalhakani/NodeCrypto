import APIClient
import ComposableArchitecture
import Foundation
import SharedModels
import TCAHelpers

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
        public var newCollectionName: String?
        public var isSaving = false
        @Presents public var alert: AlertState<Never>?
        public let draft: ListingDraft?
        public let imageData: [Data]

        public init(draft: ListingDraft? = nil, imageData: [Data] = []) {
            self.draft = draft
            self.imageData = imageData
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
        case backButtonTapped
        case createCollectionTapped
        case collectionNameChanged(String)
        case confirmCollection
        case cancelCollection
        case collectionTapped(String)
        case uploadItemTapped
    }

    @CasePathable
    public enum InternalAction: Sendable {
        case saved
        case saveFailed
        case alert(PresentationAction<Never>)
    }

    @CasePathable
    public enum DelegateAction: Sendable { case listingCreated }

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .view(.backButtonTapped):
                guard !state.isSaving else { return .none }
                return .run { _ in await dismiss() }

            case .view(.createCollectionTapped):
                state.newCollectionName = ""

            case let .view(.collectionNameChanged(name)):
                guard state.newCollectionName != nil else { return .none }
                state.newCollectionName = name

            case .view(.confirmCollection):
                guard let name = state.newCollectionName?.trimmingCharacters(in: .whitespacesAndNewlines),
                      !name.isEmpty else { return .none }
                if let existing = state.collections.first(where: { $0.title.localizedCaseInsensitiveCompare(name) == .orderedSame }) {
                    state.selectedCollectionId = existing.id
                } else {
                    let collection = CollectionItem(id: uuid().uuidString, title: name)
                    state.$customCollections.withLock { $0.append(collection) }
                    state.selectedCollectionId = collection.id
                }
                state.newCollectionName = nil

            case .view(.cancelCollection):
                state.newCollectionName = nil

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
                    try await createListing(draft, images)
                    await send(.internal(.saved))
                } catch: { _, send in
                    await send(.internal(.saveFailed))
                }

            case .internal(.saved):
                state.isSaving = false
                return .send(.delegate(.listingCreated))

            case .internal(.saveFailed):
                state.isSaving = false
                state.alert = .saveFailed

            case .delegate, .internal(.alert):
                break
            }
            return .none
        }
        .ifLet(\.$alert, action: \.internal.alert)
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
