import CoreText
import Foundation
import SwiftUI

public enum FontName: String, CaseIterable, Sendable {
    case dmSansBold = "DMSans-Bold"
    case dmSansRegular = "DMSans-Regular"
    case poppinsBold = "Poppins-Bold"
    case poppinsRegular = "Poppins-Regular"

    public static func registerAllFonts() {
        _ = registeredFonts
    }

    private static let registeredFonts: Void = {
        for name in allCases {
            guard let url = Bundle.module.url(forResource: name.rawValue, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()
}

public extension Font {
    init(_ name: FontName, size: CGFloat) {
        FontName.registerAllFonts()
        self = .custom(name.rawValue, size: size)
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 12) {
        ForEach(FontName.allCases, id: \.self) { name in
            Text(verbatim: name.rawValue)
                .font(Font(name, size: 22))
        }
    }
}
