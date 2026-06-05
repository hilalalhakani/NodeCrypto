// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "Main",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "AppFeature", targets: ["AppFeature"]),
        .library(name: "APIClient", targets: ["APIClient"]),
        .library(name: "APIClientLive", targets: ["APIClientLive"]),
        .library(name: "OnboardingFeature", targets: ["OnboardingFeature"]),
        .library(name: "HomeFeature", targets: ["HomeFeature"]),
        .library(name: "ProfileFeature", targets: ["ProfileFeature"]),
        .library(name: "SearchFeature", targets: ["SearchFeature"]),
        .library(name: "CreateFeature", targets: ["CreateFeature"]),
        .library(name: "NotificationsFeature", targets: ["NotificationsFeature"]),
        .library(name: "ConnectWalletFeature", targets: ["ConnectWalletFeature"]),
        .library(name: "StyleGuide", targets: ["StyleGuide"]),
        .library(name: "TCAHelpers", targets: ["TCAHelpers"]),
        .library(name: "SharedModels", targets: ["SharedModels"]),
        .library(name: "SharedViews", targets: ["SharedViews"]),
        .library(name: "AuthenticationClient", targets: ["AuthenticationClient"]),
        .library(name: "Keychain", targets: ["Keychain"]),
    ],
    dependencies: [
        .package(url: "https://github.com/pointfreeco/swift-composable-architecture", from: "1.17.1"),
        .package(url: "https://github.com/pointfreeco/swift-custom-dump", from: "1.1.2"),
        .package(url: "https://github.com/pointfreeco/swift-dependencies", from: "1.12.0"),
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing", from: "1.17.6"),
        .package(url: "https://github.com/firebase/firebase-ios-sdk.git", from: "12.4.0"),
        .package(url: "https://github.com/hmlongco/Factory", from: "3.0.4"),
        .package(url: "https://github.com/hmlongco/Navigator", from: "2.0.2"),
        .package(url: "https://github.com/tgrapperon/swift-dependencies-additions", revision: "0afff683710e63433847641562da5908fe01205f"),
    ],
    targets: [
        // MARK: - Core Infrastructure

        .target(
            name: "AppFeature",
            dependencies: [
                "APIClient",
                "APIClientLive",
                "Root",
                "OnboardingFeature",
                "ConnectWalletFeature",
                "SharedViews",
                "SharedModels",
                "Keychain",
                .product(name: "FactoryKit", package: "Factory"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "AppFeatureTests",
            dependencies: [
                "AppFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture")
            ]
        ),

        .target(
            name: "Root",
            dependencies: [
                "HomeFeature",
                "ProfileFeature",
                "NotificationsFeature",
                "SearchFeature",
                "CreateFeature",
                "StyleGuide",
                .product(name: "NavigatorUI", package: "Navigator"),
            ],
            resources: [.process("Media.xcassets"), .process("en.lproj"), .process("fr.lproj")]
        ),
        .testTarget(
            name: "RootTests",
            dependencies: [
                "Root",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture")
            ]
        ),

        // MARK: - Features

        .target(
            name: "OnboardingFeature",
            dependencies: [
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "TCAHelpers",
                "StyleGuide",
                "SharedViews"
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "OnboardingFeatureTests",
            dependencies: [
                "OnboardingFeature",
                .product(name: "CustomDump", package: "swift-custom-dump"),
                .product(name: "DependenciesTestSupport", package: "swift-dependencies"),
            ]
        ),

        .target(
            name: "HomeFeature",
            dependencies: [
                "APIClient",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "TCAHelpers",
                .product(name: "Dependencies", package: "swift-dependencies"),
                "SharedModels",
                "SharedViews",
                "StyleGuide"
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "HomeTests",
            dependencies: [
                "HomeFeature",
                "SharedModels",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture")
            ]
        ),

        .target(
            name: "ProfileFeature",
            dependencies: [
                "Keychain",
                "AuthenticationClient",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "StyleGuide",
                "APIClient",
                "TCAHelpers",
                "SharedViews"
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "ProfileTests",
            dependencies: [
                "ProfileFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture")
            ]
        ),

        .target(
            name: "SearchFeature",
            dependencies: [
                "APIClient",
                "SharedViews",
                "StyleGuide",
                "TCAHelpers",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "NavigatorUI", package: "Navigator")
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "SearchFeatureTests",
            dependencies: [
                "SearchFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture")
            ]
        ),

        .target(
            name: "CreateFeature",
            dependencies: [
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "SharedViews",
                "TCAHelpers"
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "CreateFeatureTests",
            dependencies: [
                "CreateFeature",
                "SharedViews",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture")
            ]
        ),

        .target(
            name: "NotificationsFeature",
            dependencies: [
                "Keychain",
                "AuthenticationClient",
                "APIClient",
                "TCAHelpers",
                "StyleGuide",
                "SharedViews",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "Dependencies", package: "swift-dependencies")
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "NotificationsFeatureTests",
            dependencies: [
                "NotificationsFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture")
            ]
        ),

        .target(
            name: "ConnectWalletFeature",
            dependencies: [
                "APIClient",
                "AuthenticationClient",
                "Keychain",
                "StyleGuide",
                "TCAHelpers",
                .product(name: "DependenciesAdditions", package: "swift-dependencies-additions")
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "ConnectWalletFeatureTests",
            dependencies: [
                "ConnectWalletFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture")
            ]
        ),

        // MARK: - Shared Utilities

        .target(
            name: "SharedModels",
            dependencies: [
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "Dependencies", package: "swift-dependencies"),
            ]
        ),

        .target(
            name: "SharedViews",
            dependencies: [
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "StyleGuide",
            ]
        ),

        .target(
            name: "StyleGuide",
            dependencies: [],
            resources: [
                .process("Fonts"),
                .process("Media.xcassets")
            ]
        ),

        .target(
            name: "TCAHelpers",
            dependencies: [
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),

        // MARK: - Clients & Services

        .target(
            name: "APIClient",
            dependencies: [
                .product(name: "Dependencies", package: "swift-dependencies"),
                "SharedModels",
            ]
        ),

        .target(
            name: "APIClientLive",
            dependencies: ["APIClient"]
        ),

        .target(
            name: "AuthenticationClient",
            dependencies: [
                "Keychain",
                .product(name: "FirebaseAuth", package: "firebase-ios-sdk"),
                "SharedModels",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "Dependencies", package: "swift-dependencies")
            ]
        ),

        .target(
            name: "Keychain",
            dependencies: [
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "Dependencies", package: "swift-dependencies")
            ]
        ),
        .testTarget(
            name: "KeychainTests",
            dependencies: ["Keychain"]
        ),

        // MARK: - Testing

        .testTarget(
            name: "SnapshotsTests",
            dependencies: [
                .product(name: "SnapshotTesting", package: "swift-snapshot-testing"),
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "DependenciesTestSupport", package: "swift-dependencies"),
                "AppFeature",
                "APIClientLive",
                "CreateFeature",
                "HomeFeature",
                "ProfileFeature",
                "SearchFeature",
                "NotificationsFeature",
                "ConnectWalletFeature",
                "Keychain",
                "SharedModels",
                "StyleGuide",
                "Root"
            ]
        ),
    ]
)
