import ComposableArchitecture

@Reducer
public enum CreatePath {
    case collectible(CollectibleFeature)
    case itemDetails(ItemDetailsFeature)
}

extension CreatePath.State: Equatable, Sendable {}
extension CreatePath.Action: Sendable {}
