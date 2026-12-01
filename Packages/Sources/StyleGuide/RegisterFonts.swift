import Foundation
import CoreText

// MARK: - Shared implementation

private final class FontRegistrar: @unchecked Sendable {
    static let shared = FontRegistrar()

    private var registered = Set<URL>()
    private let lock = NSLock()

    func register(_ url: URL) -> Bool {
        lock.withLock {
            guard !registered.contains(url) else { return true }
            var error: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                guard let registrationError = error?.takeRetainedValue(),
                      CFErrorGetDomain(registrationError) as String == kCTFontManagerErrorDomain as String,
                      CFErrorGetCode(registrationError) == CTFontManagerError.alreadyRegistered.rawValue
                else { return false }
            }
            registered.insert(url)
            return true
        }
    }
}

@discardableResult
func _registerFont(bundle: Bundle, fontName: String, fontExtension: String) -> Bool {
    guard let url = bundle.url(forResource: fontName, withExtension: fontExtension) else {
        return false
    }
    return FontRegistrar.shared.register(url)
}

// MARK: - Bulk registration (shared, runs exactly once across all platforms)

private let _registerAllFontsOnce: Void = {
    guard let urls = Bundle.module.urls(forResourcesWithExtension: "ttf", subdirectory: nil) else { return }
    for url in urls {
        _registerFont(bundle: .module, fontName: url.deletingPathExtension().lastPathComponent, fontExtension: "ttf")
    }
}()

// MARK: - UIFont (iOS / Mac Catalyst)

#if canImport(UIKit)
import UIKit

extension UIFont {
    @discardableResult
    public static func registerFont(bundle: Bundle, fontName: String, fontExtension: String) -> Bool {
        _registerFont(bundle: bundle, fontName: fontName, fontExtension: fontExtension)
    }

    public static func registerAllFonts() { _ = _registerAllFontsOnce }
}
#endif

// MARK: - NSFont (macOS)

#if canImport(AppKit)
import AppKit

extension NSFont {
    @discardableResult
    public static func registerFont(bundle: Bundle, fontName: String, fontExtension: String) -> Bool {
        _registerFont(bundle: bundle, fontName: fontName, fontExtension: fontExtension)
    }

    public static func registerAllFonts() { _ = _registerAllFontsOnce }
}
#endif
