import SwiftUI

public struct ImageDataResource: Sendable {
    public var data: Data

    public init(data: Data) {
        self.data = data
    }

    public var image: Image? {
        #if os(macOS)
        NSImage(data: data).map { Image(nsImage: $0) }
        #else
        UIImage(data: data).map { Image(uiImage: $0) }
        #endif
    }
}

public struct PDFResource: Sendable {
    public var data: Data

    public init(data: Data) {
        self.data = data
    }
}
