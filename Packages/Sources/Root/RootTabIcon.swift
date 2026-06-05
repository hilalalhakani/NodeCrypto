import SwiftUI

struct RootTabIcon: View {
    let tab: Tab

    var body: some View {
        icon
            .accessibilityLabel(Text(LocalizedStringKey(tab.title), bundle: .module))
    }

    @ViewBuilder
    private var icon: some View {
        switch tab {
        case .add:
            Color.clear
                .frame(width: 30, height: 30)

        default:
            Image(tab.systemImage, bundle: .module)
                .renderingMode(.template)
        }
    }
}

#Preview {
    HStack(spacing: 24) {
        RootTabIcon(tab: .home)
        RootTabIcon(tab: .search)
        RootTabIcon(tab: .profile)
    }
}
