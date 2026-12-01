import SharedModels
import StyleGuide
import SwiftUI

public struct RemoteImageView: View {
    private let url: URL?
    @State private var localImage: Image?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(url: URL) {
        self.url = url
    }

    public init(_ string: String) {
        self.url = URL(string: string)
    }

    public var body: some View {
        Group {
            if let url, url.scheme == "app", url.host == "art" {
                Image(collectionArtwork: url.lastPathComponent).resizable()
            } else if let url, let file = LocalMedia.fileURL(for: url) {
                Group {
                    if let localImage { localImage.resizable() } else { placeholder }
                }
                .task(id: file) {
                    localImage = nil
                    let data = await Task.detached(priority: .userInitiated) {
                        try? Data(contentsOf: file)
                    }.value
                    guard !Task.isCancelled, let data else { return }
                    localImage = ImageDataResource(data: data).image
                }
            } else if let url, url.scheme == "https" || url.scheme == "http" {
                AsyncImage(url: url, transaction: Transaction(animation: reduceMotion ? nil : .default)) { phase in
                    if let image = phase.image { image.resizable() } else { placeholder }
                }
            } else {
                placeholder
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var placeholder: some View {
        Rectangle().fill(Color.secondary.opacity(0.15))
    }
}
