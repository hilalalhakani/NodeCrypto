import ComposableArchitecture
import CreateFeature
import HomeFeature
import NotificationsFeature
import ProfileFeature
import SearchFeature
import SharedModels
import StyleGuide
import SwiftUI

@Reducer
public struct RootFeature: Sendable {
    @Dependency(\.haptics.impactOccurred) private var impactOccurred

    // MARK: - Initialization
    public init() {}

    public enum Menu: Hashable, Sendable {
        case create
        case profile
    }

    // MARK: - State
    @ObservableState
    public struct State: Equatable, Sendable {
        @Presents public var create: CreateFeature.State?
        public var home = HomeFeature.State()
        public var menu: Menu?
        public var notifications = NotificationFeature.State()
        public var profile = Profile.State()
        public var search = Search.State()
        public var selectedTab: Tab

        public var showsAddButton: Bool { selectedTab != .profile || profile.editProfile == nil }

        public init(menu: Menu? = nil, selectedTab: Tab = .home) {
            self.menu = menu
            self.selectedTab = selectedTab
        }
    }

    public enum Action: ViewAction, Sendable {
        case create(PresentationAction<CreateFeature.Action>)
        case delegate(Delegate)
        case home(HomeFeature.Action)
        case notifications(NotificationFeature.Action)
        case profile(Profile.Action)
        case search(Search.Action)
        case view(View)

        @CasePathable
        public enum View: Sendable {
            case addButtonPressed
            case createMenuBackgroundTapped
            case createMultipleButtonTapped
            case createSingleButtonTapped
            case editButtonPressed
            case profileMenuBackgroundTapped
            case tabSelected(Tab)
        }

        @CasePathable
        public enum Delegate: Sendable {
            case signedOut
        }
    }

    // MARK: - Reducer
    public var body: some ReducerOf<Self> {
        CombineReducers {
            Scope(\.home, action: \.home) { HomeFeature() }
            Scope(\.notifications, action: \.notifications) { NotificationFeature() }
            Scope(\.profile, action: \.profile) { Profile() }
            Scope(\.search, action: \.search) { Search() }

            Reduce { state, action in
                switch action {
                case .view(.profileMenuBackgroundTapped), .profile(.delegate(.closeMenu)):
                    if state.menu == .profile { state.menu = nil }

                case .view(.editButtonPressed):
                    state.menu = nil
                    return .send(.profile(.editButtonTapped))

                case .view(.tabSelected(.add)), .view(.addButtonPressed):
                    guard state.create == nil, state.showsAddButton else { return .none }
                    state.menu = state.menu == .create ? nil : .create
                    return .run { _ in impactOccurred(.medium) }

                case let .view(.tabSelected(tab)):
                    state.menu = nil
                    state.selectedTab = tab

                case .view(.createSingleButtonTapped):
                    guard state.menu == .create, state.create == nil else { return .none }
                    state.create = .init(pickerMode: .single)
                    state.menu = nil

                case .view(.createMultipleButtonTapped):
                    guard state.menu == .create, state.create == nil else { return .none }
                    state.create = .init(pickerMode: .multiple)
                    state.menu = nil

                case .view(.createMenuBackgroundTapped):
                    if state.menu == .create { state.menu = nil }

                case .notifications(.delegate(.goHome)):
                    state.menu = nil
                    state.selectedTab = .home

                case .create(.presented(.delegate(.listingCreated))):
                    state.create = nil
                    state.selectedTab = .profile
                    return .send(.profile(.listingCreated))

                case .profile(.delegate(.menuButtonPressed)):
                    state.menu = .profile

                case .profile(.delegate(.signedOut)):
                    state.menu = nil
                    return .send(.delegate(.signedOut))

                case .create, .profile, .notifications, .search, .home, .delegate:
                    break
                }
                return .none
            }
        }
        .ifLet(\.$create, action: \.create) { CreateFeature() }
    }
}

// MARK: - RootView
@ViewAction(for: RootFeature.self)
public struct RootView: View {
    // MARK: - Properties
    @Bindable public var store: StoreOf<RootFeature>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Initialization
    public init(store: StoreOf<RootFeature>) {
        self.store = store
    }

    // MARK: - Body
    public var body: some View {
        ZStack {
            TabView(selection: $store.selectedTab.sending(\.view.tabSelected)) {
                ForEach(Tab.allCases, id: \.self) { tab in
                    tabContent(tab)
                        .tabItem { RootTabIcon(tab: tab) }
                        .tag(tab)
                        #if os(iOS)
                        .toolbarBackground(Color.neutral8, for: .tabBar)
                        #endif
                }
            }
            .accessibilityHidden(store.menu != nil)

            if store.menu == .create {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { send(.createMenuBackgroundTapped) }
                    .accessibilityHidden(true)
                    .ignoresSafeArea()
            }

            VStack {
                if store.menu == .create {
                    createMenu
                        .accessibilityAction(.escape) { send(.createMenuBackgroundTapped) }
                }

                if store.showsAddButton {
                    AddButton {
                        send(.addButtonPressed)
                    }
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
            .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8), value: store.menu == .create)
            .ignoresSafeArea(.keyboard)
            .accessibilityHidden(store.menu == .profile)
        }
        .overlay {
            ZStack {
                if store.menu == .profile {
                    profileMenu
                        .transition(.opacity)
                        .accessibilityAction(.escape) { send(.profileMenuBackgroundTapped) }
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: store.menu == .profile)
        }
        #if canImport(UIKit)
        .fullScreenCover(item: $store.scope(state: \.create, action: \.create)) { store in
            CreateView(store: store)
        }
        #else
        .sheet(item: $store.scope(state: \.create, action: \.create)) { store in
            CreateView(store: store)
        }
        #endif
    }

    // MARK: - View Components
    @ViewBuilder
    private func tabContent(_ tab: Tab) -> some View {
        switch tab {
        case .home:
            NavigationStack { HomeView(store: store.scope(state: \.home, action: \.home)) }
        case .search:
            NavigationStack { SearchView(store: store.scope(state: \.search, action: \.search)) }
        case .add:
            Color.clear
        case .notifications:
            NavigationStack { NotificationsView(store: store.scope(state: \.notifications, action: \.notifications)) }
        case .profile:
            NavigationStack { ProfileView(store: store.scope(state: \.profile, action: \.profile)) }
        }
    }

    private var profileMenu: some View {
        Rectangle()
            .foregroundStyle(.clear)
            .background(BlurView())
            .ignoresSafeArea()
            .onTapGesture { send(.profileMenuBackgroundTapped) }
            .overlay(alignment: .topTrailing) {
                ProfileActionsList(store: store.scope(state: \.profile, action: \.profile)) {
                    send(.editButtonPressed)
                }
            }
    }

    private var createMenu: some View {
        Image("WobbleMenu", bundle: .module)
            .frame(width: 180, height: 150)
            .scaledToFill()
            .overlay {
                VStack(spacing: 30) {
                    Button(action: {
                        send(.createSingleButtonTapped)
                    }) {
                        Text("Single", bundle: .module)
                            .foregroundStyle(Color.white)
                            .font(.system(size: 16, weight: .bold))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    Divider()
                        .background(Color.white.opacity(0.3))

                    Button(action: {
                        send(.createMultipleButtonTapped)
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
            .transition(reduceMotion ? .identity : .opacity.combined(with: .scale(scale: 0.9, anchor: .bottom)))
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
@available(iOS 18, macOS 15, *)
#Preview(traits: .dependencies { try $0.bootstrapDatabase() }) {
    RootView(
        store: .init(
            initialState: .init(),
            reducer: { RootFeature() }
        )
    )
}
