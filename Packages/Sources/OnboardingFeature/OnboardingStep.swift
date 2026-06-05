import Foundation
import StyleGuide
import SwiftUI
import ComposableArchitecture

@CasePathable
public enum OnboardingStep: Int, CaseIterable, Comparable, Equatable, Sendable {
    public struct Step {
        let title: String
        let subtitle: String
        let imageName: ImageResource
        /// from top right corner to bottom left corner
        let gradientColors: [Color]
    }

    case step1
    case step2
    case step3
    case step4

    var isFirst: Bool {
        self == Self.first
    }

    var isLast: Bool {
        self == Self.last
    }

    mutating func next() {
        self = advanced(by: 1)
    }

    mutating func previous() {
        self = advanced(by: -1)
    }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    public func value() -> Step {
        switch self {
        case .step1:
            return Step(
                title: String(localized: "The new NFT marketplace", bundle: .module),
                subtitle: String(localized: "Explore and trade in a diverse world of digital art and collectibles.", bundle: .module),
                imageName: ImageResource(name: "Onboarding1", bundle: .module),
                gradientColors: [Color.onboarding1Gradient1, Color.onboarding1Gradient2]
            )
        case .step2:
            return Step(
                title: String(localized: "Get success in the crypto art", bundle: .module),
                subtitle: String(localized: "Unlock your potential in a booming market of crypto-based artistry.", bundle: .module),
                imageName: ImageResource(name: "Onboarding2", bundle: .module),
                gradientColors: [Color.onboarding2Gradient1, Color.onboarding2Gradient2]
            )
        case .step3:
            return Step(
                title: String(localized: "A new NFT experience", bundle: .module),
                subtitle: String(localized: "Immerse yourself in a cutting-edge platform for NFT discovery and acquisition.", bundle: .module),
                imageName: ImageResource(name: "Onboarding3", bundle: .module),
                gradientColors: [Color.onboarding3Gradient1, Color.onboarding3Gradient2]
            )
        case .step4:
            return Step(
                title: String(localized: "Lowest fees in the market", bundle: .module),
                subtitle: String(localized: "Enjoy trading and collecting NFTs with minimal fees and maximum value.", bundle: .module),
                imageName: ImageResource(name: "Onboarding4", bundle: .module),
                gradientColors: [Color.onboarding2Gradient1, Color.onboarding2Gradient2]
            )
        }
    }

    private static var first: Self {
        allCases.first ?? .step1
    }

    private static var last: Self {
        allCases.last ?? .step4
    }

    private func advanced(by offset: Int) -> Self {
        let rawValue = min(max(self.rawValue + offset, Self.first.rawValue), Self.last.rawValue)
        return Self(rawValue: rawValue) ?? self
    }
}
