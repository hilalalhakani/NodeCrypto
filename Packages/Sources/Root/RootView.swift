import CreateFeature
import Foundation
import HomeFeature
import NotificationsFeature
import ProfileFeature
import SearchFeature
import SwiftUI
import ComposableArchitecture
import StyleGuide
import TCAHelpers

@Reducer
public struct RootFeature: Sendable {
    // MARK: - Initialization
    public init() {}

    // MARK: - State
    @ObservableState
    public struct State: Equatable, Sendable {
        public var profile: ProfileFeatureReducer.State = .init()
        public var notifications: NotificationFeature.State = .init()
        public var home: HomeFeature.State = .init()
        public var search: SearchFeatureReducer.State = .init()
        @Presents public var create: CreateFeature.State?
        public var showsProfileActionsList = false
        public var showsWobbleMenu = false
        public var selectedTab: Tab = .home
        public var showsAddButton: Bool { selectedTab != .profile || profile.editProfile == nil }

        public init(
            showsProfileActionsList: Bool = false,
            showsWobbleMenu: Bool = false,
            selectedTab: Tab = .home
        ) {
            self.showsProfileActionsList = showsProfileActionsList
            self.showsWobbleMenu = showsWobbleMenu
            self.selectedTab = selectedTab
        }
    }

    // MARK: - Action
    @CasePathable
    public enum Action: TCAFeatureAction, Sendable {
        case view(ViewAction)
        case `internal`(InternalAction)
        case delegate(DelegateAction)
    }

    @CasePathable
    public enum InternalAction: Sendable {
        case create(PresentationAction<CreateFeature.Action>)
        case profile(ProfileFeatureReducer.Action)
        case notifications(NotificationFeature.Action)
        case search(SearchFeatureReducer.Action)
        case home(HomeFeature.Action)
    }

    @CasePathable
    public enum DelegateAction: Sendable {}

    @CasePathable
    public enum ViewAction: Sendable {
        case hideProfileActionsList
        case editButtonPressed
        case tabSelected(Tab)
        case addButtonPressed
        case hideWobbleMenu
        case createSingleButtonTapped
        case createMultipleButtonTapped
    }

    // MARK: - Reducer
    public var body: some ReducerOf<Self> {

        Scope(state: \.profile, action: \.internal.profile) {
            ProfileFeatureReducer()
        }

        Scope(state: \.search, action: \.internal.search) {
            SearchFeatureReducer()
        }

        Scope(state: \.notifications, action: \.internal.notifications) {
            NotificationFeature()
        }

        Scope(state: \.home, action: \.internal.home) {
            HomeFeature()
        }

        Reduce { state, action in
            switch action {
            case .view(.hideProfileActionsList), .internal(.profile(.delegate(.closeMenu))):
                state.showsProfileActionsList = false

            case .view(.editButtonPressed):
                state.showsProfileActionsList = false
                if let user = state.profile.user {
                    state.profile.editProfile = .init(user: user)
                }

            case .view(.tabSelected(.add)), .view(.addButtonPressed):
                state.showsProfileActionsList = false
                state.showsWobbleMenu.toggle()

            case let .view(.tabSelected(tab)):
                state.showsWobbleMenu = false
                state.showsProfileActionsList = false
                state.selectedTab = tab

            case .view(.createSingleButtonTapped):
                guard state.create == nil else { return .none }
                state.create = .init(pickerMode: .single)
                state.showsWobbleMenu = false

            case .view(.createMultipleButtonTapped):
                guard state.create == nil else { return .none }
                state.create = .init(pickerMode: .multiple)
                state.showsWobbleMenu = false

            case .view(.hideWobbleMenu):
                state.showsWobbleMenu = false

            case .internal(.notifications(.delegate(.goHome))):
                state.selectedTab = .home
                state.showsWobbleMenu = false
                state.showsProfileActionsList = false

            case .internal(.create(.presented(.delegate(.listingCreated)))):
                state.create = nil
                state.selectedTab = .profile
                state.profile.selectedTitle = "Created"
                state.profile.refreshID += 1

            case .internal(.profile(.delegate(.menuButtonPressed))):
                state.showsWobbleMenu = false
                state.showsProfileActionsList = true

            case .internal, .delegate:
                break
            }
            return .none
        }
        .ifLet(\.$create, action: \.internal.create) {
            CreateFeature()
        }
    }
}

// MARK: - RootView
public struct RootView: View {
    // MARK: - Properties
    @Bindable var store: StoreOf<RootFeature>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Initialization
    public init(store: StoreOf<RootFeature>) {
        self.store = store
    }

    // MARK: - Body
    public var body: some View {
        ZStack {
            TabView(selection: $store.selectedTab.sending(\.view.tabSelected)) {
                NavigationStack {
                    HomeView(
                        store: store.scope(state: \.home, action: \.internal.home)
                    )
                }
                .tabItem {
                    RootTabIcon(tab: .home)
                }
                .tag(Tab.home)
                #if os(iOS)
                .toolbarBackground(Color.neutral8, for: .tabBar)
                #endif

                NavigationStack {
                    SearchView(
                        store: store.scope(
                            state: \.search,
                            action: \.internal.search
                        )
                    )
                }
                .tabItem {
                    RootTabIcon(tab: .search)
                }
                .tag(Tab.search)
                #if os(iOS)
                .toolbarBackground(Color.neutral8, for: .tabBar)
                #endif

                Color.clear
                    .tabItem {
                        RootTabIcon(tab: .add)
                    }
                    .tag(Tab.add)

                NavigationStack {
                    NotificationsView(
                        store: store.scope(
                            state: \.notifications,
                            action: \.internal.notifications
                        )
                    )
                }
                .tabItem {
                    RootTabIcon(tab: .notifications)
                }
                .tag(Tab.notifications)
                #if os(iOS)
                .toolbarBackground(Color.neutral8, for: .tabBar)
                #endif

                NavigationStack {
                    ProfileView(
                        store: store.scope(
                            state: \.profile,
                            action: \.internal.profile
                        )
                    )
                }
                .tabItem {
                    RootTabIcon(tab: .profile)
                }
                .tag(Tab.profile)
                #if os(iOS)
                .toolbarBackground(Color.neutral8, for: .tabBar)
                #endif
            }

            if store.showsWobbleMenu {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture {
                        store.send(.view(.hideWobbleMenu))
                    }
                    .ignoresSafeArea()
            }

            VStack {
                if store.showsWobbleMenu {
                    wobbleMenuView
                }

                if store.showsAddButton {
                    AddButton {
                        store.send(.view(.addButtonPressed))
                    }
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
            .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8), value: store.showsWobbleMenu)
            .ignoresSafeArea(.keyboard)
        }
        .overlay {
            if store.showsProfileActionsList {
                blurView
            }
        }
        #if canImport(UIKit)
        .fullScreenCover(item: $store.scope(state: \.create, action: \.internal.create)) { store in
            CreateView(store: store)
        }
        #else
        .sheet(item: $store.scope(state: \.create, action: \.internal.create)) { store in
            CreateView(store: store)
        }
        #endif
    }

    // MARK: - View Components
    @ViewBuilder
    private var blurView: some View {
        Rectangle()
            .foregroundStyle(.clear)
            .background(BlurView())
            .ignoresSafeArea()
            .onTapGesture {
                store.send(
                    .view(.hideProfileActionsList),
                    animation: reduceMotion ? nil : .easeIn(duration: 0.2)
                )
            }
            .overlay(alignment: .topTrailing) {
                ProfileActionsList(store: store.scope(state: \.profile, action: \.internal.profile)) {
                    store.send(.view(.editButtonPressed))
                }
            }
    }

    @ViewBuilder
    private var wobbleMenuView: some View {
        Image("WobbleMenu", bundle: .module)
            .frame(width: 180, height: 150)
            .scaledToFill()
            .overlay {
                VStack(spacing: 30) {
                    Button(action: {
                        store.send(.view(.createSingleButtonTapped))
                    }) {
                        Text("Single", bundle: .module)
                            .foregroundStyle(Color.white)
                            .font(.system(size: 16, weight: .bold))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    Divider()
                        .background(Color.white.opacity(0.3))

                    Button(action: {
                        store.send(.view(.createMultipleButtonTapped))
                    }) {
                        Text("Multiple", bundle: .module)
                            .foregroundStyle(Color.white)
                            .font(.system(size: 16, weight: .bold))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(.bottom, 30)
                .padding(.horizontal, 20)
            }
            .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .bottom)))
    }
}

// MARK: - Cross-platform blur view

#if os(iOS)
struct BlurView: UIViewRepresentable {
    var style: UIBlurEffect.Style = .extraLight

    func makeUIView(context: Context) -> UIVisualEffectView {
        UIVisualEffectView(effect: UIBlurEffect(style: style))
    }

    func updateUIView(_ uiView: UIVisualEffectView, context: Context) {
        uiView.effect = UIBlurEffect(style: style)
    }
}
#elseif os(macOS)
struct BlurView: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .withinWindow
        view.state = .active
        view.material = .sidebar // closest match to UIBlurEffect.extraLight on iOS
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
#endif

// MARK: - Preview
#Preview {
    RootView(
        store: .init(
            initialState: .init(),
            reducer: { RootFeature() }
        )
    )
}
