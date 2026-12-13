#if os(iOS)
import ComposableArchitecture
import CreateFeature
import Foundation
import SharedModels
import Testing

extension DatabaseSnapshots {
    @Suite
    @MainActor
    struct CollectibleSnapshotsTests {
        @Test func choosingCollection() {
            assertScreenSnapshot(CollectibleView(store: .snapshot(draft)))
        }

        @Test func collectionSelected() throws {
            var state = draft
            state.selectedCollectionId = try #require(state.collections.first?.id)

            assertScreenSnapshot(CollectibleView(store: .snapshot(state)))
        }

        @Test func savingCollectible() throws {
            var state = draft
            state.selectedCollectionId = try #require(state.collections.first?.id)
            state.isSaving = true

            assertScreenSnapshot(CollectibleView(store: .snapshot(state)))
        }

        private var draft: CollectibleFeature.State {
            .init(
                draft: .init(
                    name: "Redeemable Bitcoin Card",
                    description: "A digital collectible.",
                    price: "2.5",
                    currency: "ETH",
                    royalties: "10",
                    isFixedPrice: true,
                    isUnlockOncePurchased: false,
                    isPutOnSale: true,
                    collectionID: ""
                ),
                imageData: [Data()]
            )
        }
    }
}
#endif
