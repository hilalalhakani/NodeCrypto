import ComposableArchitecture
import SharedViews
import StyleGuide
import SwiftUI

@ViewAction(for: Profile.self)
public struct ProfileActionsList: View {
    public let store: StoreOf<Profile>
    let editButtonPressed: () -> Void

    public init(store: StoreOf<Profile>, editButtonPressed: @escaping () -> Void) {
        self.store = store
        self.editButtonPressed = editButtonPressed
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Button(action: editButtonPressed) {
                Self.rowLabel("Edit Profile", icon: "pencil")
            }
            .foregroundStyle(Color.primary1)

            Divider()

            if let user = store.user {
                ShareLink(item: [user.fullName, user.walletAddress].filter { !$0.isEmpty }.joined(separator: "\n")) {
                    Self.rowLabel("Share", icon: "square.and.arrow.up")
                }
            }

            ImagePickerView(store: store.scope(state: \.coverPicker, action: \.coverPicker)) {
                Self.rowLabel("Replace cover", icon: "photo")
            }

            if store.user?.coverImage != nil {
                Button {
                    send(.removeCoverButtonTapped)
                } label: {
                    Self.rowLabel("Remove cover", icon: "xmark")
                }
                .disabled(store.coverPicker.isLoading)
            }

            Button(role: .destructive) {
                send(.signOutButtonTapped)
            } label: {
                Self.rowLabel("Sign out", icon: "rectangle.portrait.and.arrow.right")
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.neutral2)
        .padding(25)
        .background(Color.neutral8, in: RoundedRectangle(cornerRadius: 12))
        .shadow(color: Color.black.opacity(0.2), radius: 8, x: 0, y: 4)
        .padding(.vertical, 64)
        .padding(.horizontal, 25)
        .fixedSize()
    }

    private static func rowLabel(_ title: LocalizedStringKey, icon: String) -> some View {
        HStack {
            Text(title, bundle: .module)
                .font(.init(FontName.dmSansBold, size: 16))
            Spacer()
            Image(systemName: icon)
                .accessibilityHidden(true)
        }
        .frame(minWidth: 180)
        .contentShape(Rectangle())
    }
}
