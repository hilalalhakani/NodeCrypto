import Foundation

/// Media references persisted in a profile stay valid if the app container moves.
public enum LocalMedia {
    public static var directory: URL {
        URL.applicationSupportDirectory.appending(path: "NodeCrypto", directoryHint: .isDirectory)
    }

    public static func reference(for id: UUID) -> String {
        "nodecrypto-media://images/\(id.uuidString)"
    }

    public static func fileURL(for reference: URL, in directory: URL = directory) -> URL? {
        guard reference.scheme == "nodecrypto-media", reference.host == "images",
              let id = UUID(uuidString: String(reference.path.dropFirst()))
        else { return nil }
        return directory.appending(path: id.uuidString + ".image")
    }
}
