import SwiftUI

public extension Image {
    init(collectionArtwork name: String) {
        self.init(name, bundle: .module)
    }
}
