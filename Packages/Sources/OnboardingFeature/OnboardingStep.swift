import StyleGuide
import SwiftUI

public enum OnboardingStep: Int, CaseIterable, Sendable {
    struct Content {
        let title: LocalizedStringKey
        let subtitle: LocalizedStringKey
        let imageName: ImageResource
        let gradientColors: [Color]
    }

    case step1
    case step2
    case step3
    case step4

    var isFirst: Bool { self == .step1 }
    var isLast: Bool { self == .step4 }

    mutating func next() {
        self = Self(rawValue: rawValue + 1) ?? self
    }

    mutating func previous() {
        self = Self(rawValue: rawValue - 1) ?? self
    }

    var content: Content {
        switch self {
        case .step1:
            Content(
                title: "The new NFT marketplace",
                subtitle: "Explore and trade in a diverse world of digital art and collectibles.",
                imageName: ImageResource(name: "Onboarding1", bundle: .module),
                gradientColors: [Color.onboarding1Gradient1, Color.onboarding1Gradient2]
            )
        case .step2:
            Content(
                title: "Get success in the crypto art",
                subtitle: "Unlock your potential in a booming market of crypto-based artistry.",
                imageName: ImageResource(name: "Onboarding2", bundle: .module),
                gradientColors: [Color.onboarding2Gradient1, Color.onboarding2Gradient2]
            )
        case .step3:
            Content(
                title: "A new NFT experience",
                subtitle: "Immerse yourself in a cutting-edge platform for NFT discovery and acquisition.",
                imageName: ImageResource(name: "Onboarding3", bundle: .module),
                gradientColors: [Color.onboarding3Gradient1, Color.onboarding3Gradient2]
            )
        case .step4:
            Content(
                title: "Lowest fees in the market",
                subtitle: "Enjoy trading and collecting NFTs with minimal fees and maximum value.",
                imageName: ImageResource(name: "Onboarding4", bundle: .module),
                gradientColors: [Color.onboarding2Gradient1, Color.onboarding2Gradient2]
            )
        }
    }
}
