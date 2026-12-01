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
        .package(url: "https://github.com/pointfreeco/swift-composable-architecture", from: "1.26.2"),
        .package(url: "https://github.com/pointfreeco/swift-dependencies", from: "1.17.2"),
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing", from: "1.19.7"),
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
                "AuthenticationClient",
                "TCAHelpers",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "Dependencies", package: "swift-dependencies"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "AppFeatureTests",
            dependencies: [
                "AppFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "SharedModels",
                "Keychain",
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
                "TCAHelpers",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "Dependencies", package: "swift-dependencies"),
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
                "TCAHelpers",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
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
                "StyleGuide",
                .product(name: "DependenciesMacros", package: "swift-dependencies"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "HomeTests",
            dependencies: [
                "HomeFeature",
                "SharedModels",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "APIClient",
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
                "SharedViews",
                "SharedModels",
                .product(name: "Dependencies", package: "swift-dependencies"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "ProfileTests",
            dependencies: [
                "ProfileFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "APIClient",
                "SharedModels",
                "AuthenticationClient",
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
                "SharedModels",
                .product(name: "Dependencies", package: "swift-dependencies"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "SearchFeatureTests",
            dependencies: [
                "SearchFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "SharedModels",
                "APIClient",
            ]
        ),

        .target(
            name: "CreateFeature",
            dependencies: [
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "SharedViews",
                "TCAHelpers",
                "APIClient",
                "SharedModels",
                "StyleGuide",
                .product(name: "Dependencies", package: "swift-dependencies"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "CreateFeatureTests",
            dependencies: [
                "CreateFeature",
                "SharedViews",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "APIClient",
                "SharedModels",
            ]
        ),

        .target(
            name: "NotificationsFeature",
            dependencies: [
                "APIClient",
                "TCAHelpers",
                "StyleGuide",
                "SharedViews",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "Dependencies", package: "swift-dependencies"),
                "SharedModels",
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "NotificationsFeatureTests",
            dependencies: [
                "NotificationsFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "SharedModels",
            ]
        ),

        .target(
            name: "ConnectWalletFeature",
            dependencies: [
                "APIClient",
                "AuthenticationClient",
                "StyleGuide",
                "TCAHelpers",
                "SharedModels",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "Dependencies", package: "swift-dependencies"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "ConnectWalletFeatureTests",
            dependencies: [
                "ConnectWalletFeature",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "APIClient",
                "AuthenticationClient",
                "TCAHelpers",
                "SharedModels",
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
                "SharedModels",
            ],
            resources: [.process("Resources")]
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
                .product(name: "DependenciesMacros", package: "swift-dependencies"),
            ]
        ),

        .target(
            name: "APIClientLive",
            dependencies: ["APIClient", "SharedModels", "AuthenticationClient", .product(name: "Dependencies", package: "swift-dependencies")],
            resources: [.process("Resources")]
        ),

        .testTarget(
            name: "APIClientLiveTests",
            dependencies: [
                "APIClientLive", "APIClient", "SharedModels", "AuthenticationClient", "Keychain",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),

        .target(
            name: "AuthenticationClient",
            dependencies: [
                "Keychain",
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
                "Root",
                "OnboardingFeature",
                "APIClient",
            ],
            exclude: ["__Snapshots__"]
        ),
    ]
)
