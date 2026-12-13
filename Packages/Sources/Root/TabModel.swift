public enum Tab: CaseIterable, Sendable {
  case home
  case search
  case add
  case notifications
  case profile

  var imageName: String {
    switch self {
    case .home:
      return "HomeIcon"
    case .search:
      return "SearchIcon"
    case .add:
      return "plus"
    case .notifications:
      return "NotificationsIcon"
    case .profile:
      return "ProfileIcon"
    }
  }

  var title: String {
    switch self {
    case .home:
      return "Home"
    case .search:
      return "Search"
    case .add:
      return "Create"
    case .notifications:
      return "Notifications"
    case .profile:
      return "Profile"
    }
  }
}
