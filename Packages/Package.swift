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
        .library(name: "AnalyticsClient", targets: ["AnalyticsClient"]),
        .library(name: "SharedModels", targets: ["SharedModels"]),
        .library(name: "SharedViews", targets: ["SharedViews"]),
        .library(name: "AuthenticationClient", targets: ["AuthenticationClient"]),
    ],
    dependencies: [
        .package(url: "https://github.com/pointfreeco/sqlite-data", from: "1.13.0"),
        .package(url: "https://github.com/pointfreeco/swift-composable-architecture", from: "1.26.2"),
        .package(url: "https://github.com/pointfreeco/swift-dependencies", from: "1.17.2"),
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing", from: "1.19.7"),
    ],
    targets: [
        // MARK: - Core Infrastructure

        .target(
            name: "AppFeature",
            dependencies: [
                "StyleGuide",
                "APIClient",
                "APIClientLive",
                "Root",
                "OnboardingFeature",
                "ConnectWalletFeature",
                "SharedModels",
                "AuthenticationClient",
                "AnalyticsClient",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "Dependencies", package: "swift-dependencies"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "AppFeatureTests",
            dependencies: [
                "AppFeature",
                .product(name: "DependenciesTestSupport", package: "swift-dependencies"),
            ]
        ),

        .target(
            name: "Root",
            dependencies: [
                "SharedModels",
                "HomeFeature",
                "ProfileFeature",
                "NotificationsFeature",
                "SearchFeature",
                "CreateFeature",
                "StyleGuide",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "Dependencies", package: "swift-dependencies"),
            ],
            resources: [.process("Media.xcassets"), .process("en.lproj"), .process("fr.lproj")]
        ),
        .testTarget(
            name: "RootTests",
            dependencies: [
                "Root",
                .product(name: "DependenciesTestSupport", package: "swift-dependencies"),
            ]
        ),

        // MARK: - Features

        .target(
            name: "OnboardingFeature",
            dependencies: [
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "AnalyticsClient",
                "StyleGuide",
                "SharedViews"
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "OnboardingFeatureTests",
            dependencies: [
                "OnboardingFeature",
                .product(name: "DependenciesTestSupport", package: "swift-dependencies"),
            ]
        ),

        .target(
            name: "HomeFeature",
            dependencies: [
                "APIClient",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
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
                .product(name: "DependenciesTestSupport", package: "swift-dependencies"),
            ]
        ),

        .target(
            name: "ProfileFeature",
            dependencies: [
                "AuthenticationClient",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "StyleGuide",
                "APIClient",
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
                .product(name: "DependenciesTestSupport", package: "swift-dependencies"),
            ]
        ),

        .target(
            name: "SearchFeature",
            dependencies: [
                "HomeFeature",
                "APIClient",
                "SharedViews",
                "StyleGuide",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "SharedModels",
                .product(name: "Dependencies", package: "swift-dependencies"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "SearchFeatureTests",
            dependencies: ["SearchFeature"]
        ),

        .target(
            name: "CreateFeature",
            dependencies: [
                .product(name: "SQLiteData", package: "sqlite-data"),
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "SharedViews",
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
                .product(name: "DependenciesTestSupport", package: "swift-dependencies"),
            ]
        ),

        .target(
            name: "NotificationsFeature",
            dependencies: [
                "APIClient",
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
                .product(name: "DependenciesTestSupport", package: "swift-dependencies"),
            ]
        ),

        .target(
            name: "ConnectWalletFeature",
            dependencies: [
                "SharedViews",
                "APIClient",
                "AuthenticationClient",
                "StyleGuide",
                "AnalyticsClient",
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
                .product(name: "DependenciesTestSupport", package: "swift-dependencies"),
            ]
        ),

        // MARK: - Shared Utilities

        .target(
            name: "SharedModels",
            dependencies: [
                .product(name: "SQLiteData", package: "sqlite-data"),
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
            name: "AnalyticsClient",
            dependencies: [
                .product(name: "Dependencies", package: "swift-dependencies"),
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
            dependencies: [
                "APIClient",
                "AuthenticationClient",
                "SharedModels",
                .product(name: "Dependencies", package: "swift-dependencies"),
                .product(name: "SQLiteData", package: "sqlite-data"),
            ],
            resources: [.process("Resources")]
        ),

        .target(
            name: "AuthenticationClient",
            dependencies: [
                .product(name: "SQLiteData", package: "sqlite-data"),
                "SharedModels",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                .product(name: "Dependencies", package: "swift-dependencies")
            ]
        ),

        // MARK: - Testing

        .testTarget(
            name: "SnapshotsTests",
            dependencies: [
                "ConnectWalletFeature",
                "OnboardingFeature",
                "Root",
                .product(name: "SnapshotTesting", package: "swift-snapshot-testing"),
                .product(name: "DependenciesTestSupport", package: "swift-dependencies"),
            ],
            exclude: ["__Snapshots__"]
        ),
    ]
)
