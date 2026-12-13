import ComposableArchitecture
import SharedModels
import SharedViews
import StyleGuide
import SwiftUI

@ViewAction(for: CollectibleFeature.self)
public struct CollectibleView: View {
    // MARK: - Properties
    @Bindable public var store: StoreOf<CollectibleFeature>

    // MARK: - Initialization
    public init(store: StoreOf<CollectibleFeature>) {
        self.store = store
    }

    let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    // MARK: - Body
    public var body: some View {
        ZStack {
            Color.neutral8
                .ignoresSafeArea()

            VStack(spacing: 0) {
                CollectibleTopBar(
                    onBack: { send(.backButtonTapped) }
                )

                BottomSheetBackground(cornerRadius: 32) {
                    CollectibleGridContent(
                        collections: store.collections,
                        selectedCollectionID: store.selectedCollectionId,
                        columns: columns,
                        onCreate: { send(.createCollectionButtonTapped) },
                        onSelect: { send(.collectionTapped($0)) }
                    )
                }
            }

            VStack {
                Spacer()
                Button {
                    send(.saveCollectibleButtonTapped)
                } label: {
                    HStack {
                        if store.isSaving { ProgressView().tint(.white) }
                        Text("Save collectible", bundle: .module)
                    }
                        .font(Font(.dmSansBold, size: 16))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 16)
                        .background(Color.primary1)
                        .cornerRadius(90)
                        .shadow(color: Color.black.opacity(0.12), radius: 32, x: 0, y: 40)
                }
                .disabled(store.selectedCollectionId == nil)
                .opacity(store.selectedCollectionId == nil ? 0.6 : 1.0)
                .padding(.bottom, 24)
            }
        }
        .disabled(store.isSaving)
        .interactiveDismissDisabled(store.isSaving)
        .alert($store.scope(\.$destination, action: \.destination).alert)
        .sheet(item: $store.scope(\.$destination, action: \.destination).collectionForm) { form in
            CollectionFormView(store: form)
                .presentationDetents([.height(240), .large])
                .interactiveDismissDisabled(form.isSaving)
        }
        #if canImport(UIKit)
        .navigationBarHidden(true)
        #endif
    }
}

private struct CollectionFormView: View {
    @Bindable var store: StoreOf<CollectibleFeature.CollectionForm>

    var body: some View {
        VStack(spacing: 16) {
            Text("New collection", bundle: .module).font(.headline)
            TextField(text: $store.name) {
                Text("Collection name", bundle: .module)
            }
            .textFieldStyle(.roundedBorder)
            if store.saveFailed {
                Text("Could not save collection. Try again.", bundle: .module)
                    .foregroundStyle(.red)
            }
            HStack {
                Button { store.send(.cancelButtonTapped) } label: { Text("Cancel", bundle: .module) }
                Button { store.send(.createButtonTapped) } label: {
                    if store.isSaving {
                        ProgressView()
                    } else {
                        Text("Create", bundle: .module)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(store.trimmedName.isEmpty)
            }
        }
        .disabled(store.isSaving)
        .padding()
    }
}

// MARK: - Subviews

struct CollectibleGridContent: View {
    let collections: [CollectionItem]
    let selectedCollectionID: String?
    let columns: [GridItem]
    let onCreate: () -> Void
    let onSelect: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            CollectibleHeader()
            gridContent
            Spacer().frame(height: 100)
        }
        .padding(24)
    }

    private var gridContent: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            createCollectionButton

            ForEach(collections) { item in
                collectionButton(for: item)
            }
        }
    }

    private var createCollectionButton: some View {
        Button(action: onCreate) {
            CreateCollectionCell()
        }
        .buttonStyle(.plain)
    }

    private func collectionButton(for item: CollectionItem) -> some View {
        Button {
            onSelect(item.id)
        } label: {
            CollectionCell(
                item: item,
                isSelected: selectedCollectionID == item.id
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selectedCollectionID == item.id ? .isSelected : [])
    }
}

struct CollectibleTopBar: View {
    let onBack: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Button(action: onBack) {
                Circle()
                    .foregroundStyle(Color.neutral6)
                    .frame(width: 32, height: 32)
                    .overlay {
                        Image(systemName: "chevron.backward")
                            .resizable()
                            .foregroundStyle(Color.neutral2)
                            .frame(width: 7, height: 12)
                            .font(.headline)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Back", bundle: .module))

            Text("New collectible", bundle: .module)
                .font(Font(.poppinsBold, size: 24))
                .foregroundStyle(Color.neutral2)
            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.top, 40)
        .padding(.bottom, 20)
    }
}

struct CollectibleHeader: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text("2")
                    .font(Font(.poppinsBold, size: 12))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Color.neutral2)
                    .clipShape(Circle())

                Text("Collection", bundle: .module)
                    .font(Font(.poppinsRegular, size: 16))
                    .foregroundStyle(Color.neutral2)
                    .lineLimit(1)
            }
            Text("Choose an existing collection or create a new one", bundle: .module)
                .font(Font(.poppinsRegular, size: 12))
                .foregroundStyle(Color.neutral4)
                .padding(.leading, 32)
        }
    }
}

struct CreateCollectionCell: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Circle()
                .fill(Color.neutral2)
                .frame(width: 32, height: 32)
                .overlay {
                    Image(systemName: "plus")
                        .foregroundStyle(.white)
                        .font(.system(size: 16, weight: .bold))
                }
            Spacer()
            Text("Create\ncollection", bundle: .module)
                .font(Font(.dmSansBold, size: 14))
                .foregroundStyle(Color.neutral2)
                .multilineTextAlignment(.leading)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 160)
        .background(Color.neutral7)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.neutral4, style: StrokeStyle(lineWidth: 2, dash: [8, 4]))
        )
    }
}

struct CollectionCell: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let item: CollectionItem
    let isSelected: Bool

    var body: some View {
        Group {
            if let artwork = item.imageName {
                Image(collectionArtwork: artwork)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Color.primary1
            }
        }
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .clipped()
            .overlay(
                LinearGradient(
                    gradient: Gradient(colors: [Color.black.opacity(0.3), Color.clear, Color.black.opacity(0.4)]),
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                VStack(alignment: .leading) {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.white)
                            .font(.system(size: 20))
                    }

                    Spacer()

                    Text(item.title)
                        .font(Font(.dmSansBold, size: 14))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                }
                .padding(20),
                alignment: .topLeading
            )
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 160)
            .cornerRadius(16)
            .scaleEffect(isSelected && !reduceMotion ? 1.05 : 1)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.primary1 : Color.clear, lineWidth: 4)
            )
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: isSelected)
    }
}
