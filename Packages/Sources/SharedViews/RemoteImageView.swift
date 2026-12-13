import SharedModels
import StyleGuide
import SwiftUI

public struct RemoteImageView: View {
    private let url: URL?
    @State private var localImage: (file: URL, image: Image)?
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
                    if let localImage, localImage.file == file {
                        localImage.image.resizable()
                    } else {
                        placeholder
                    }
                }
                .task(id: file) { await loadLocalImage(file) }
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

    private func loadLocalImage(_ file: URL) async {
        guard localImage?.file != file else { return }
        let image = await Task.detached(priority: .userInitiated) {
            (try? Data(contentsOf: file)).flatMap { ImageDataResource(data: $0).image }
        }.value
        guard !Task.isCancelled, let image else { return }
        localImage = (file, image)
    }

    private var placeholder: some View {
        Rectangle().fill(Color.secondary.opacity(0.15))
    }
}
