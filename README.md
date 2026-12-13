# NodeCrypto

[![iOS Build and Test](https://github.com/hilalalhakani/NodeCrypto/actions/workflows/ios.yml/badge.svg?branch=main)](https://github.com/hilalalhakani/NodeCrypto/actions/workflows/ios.yml)

NodeCrypto is a SwiftUI demo of an NFT marketplace for iOS 17 and later. Browse artwork, play video previews, follow creators, and create collections and listings from your photos. The app supports English and French.

**Wallet selection opens a local demo account.** The app ships with sample artwork and video. It requires no backend, API keys, or real wallet and makes no blockchain transactions.

## Screenshots

<!-- SNAPSHOT_GALLERY_START -->

| Onboarding | Choose a wallet | Marketplace |
| --- | --- | --- |
| <img src="Packages/Tests/SnapshotsTests/__Snapshots__/OnboardingSnapshotsTests/welcome.en.png" alt="Onboarding" width="230"> | <img src="Packages/Tests/SnapshotsTests/__Snapshots__/ConnectWalletSnapshotsTests/chooseWallet.en.png" alt="Choose a wallet" width="230"> | <img src="Packages/Tests/SnapshotsTests/__Snapshots__/HomeSnapshotsTests/catalogLoaded.en.png" alt="Marketplace" width="230"> |

| Discover | Item details | Profile |
| --- | --- | --- |
| <img src="Packages/Tests/SnapshotsTests/__Snapshots__/SearchSnapshotsTests/results.en.png" alt="Discover" width="230"> | <img src="Packages/Tests/SnapshotsTests/__Snapshots__/CreateFeatureSnapshotsTests/fixedPrice.en.png" alt="Item details" width="230"> | <img src="Packages/Tests/SnapshotsTests/__Snapshots__/ProfileSnapshotsTests/onSale.en.png" alt="Profile" width="230"> |

<!-- SNAPSHOT_GALLERY_END -->

## Run the app

1. Open [NodeCrypto.xcodeproj](NodeCrypto/NodeCrypto.xcodeproj) in Xcode 27.1 and let Swift Package Manager resolve the pinned dependencies.
2. Select the **NodeCrypto** scheme and an iPhone simulator. For the same setup as CI, use **iPhone 17 with iOS 27.0**.
3. Choose **Product → Run**. Complete onboarding and select **MetaMask** to open the demo profile.

The scheme launches the app in French. To use English, open **Edit Scheme → Run → Options** and change **App Language**.

## Architecture and storage

The [feature modules](Packages/Sources) use [The Composable Architecture](https://github.com/pointfreeco/swift-composable-architecture) for state, actions, navigation, and effects. [AppFeature](Packages/Sources/AppFeature/AppView.swift) handles onboarding and sign-in. [RootFeature](Packages/Sources/Root/RootView.swift) coordinates the tabs and collectible creation.

[SQLiteData](https://github.com/pointfreeco/sqlite-data) stores the demo profile, sign-in state, followed creators, custom collections, listings, and image order. Photo files stay in Application Support. Search history lasts for the current session.

The [database migrations](Packages/Sources/SharedModels/Database/Schema.swift) import existing JSON files and the old demo account from Keychain once per database, leaving the originals intact. [Storage tests](Packages/Tests/AppFeatureTests/LocalStorageTests.swift) cover migration, reopening the database, and cleanup after failed saves.

## Tests and GitHub Actions

The [iOS workflow](.github/workflows/ios.yml) runs on pushes to `main`, pull requests targeting `main`, and [manual runs](https://github.com/hilalalhakani/NodeCrypto/actions/workflows/ios.yml). It uses GitHub's [standard `xcode-27` runner](https://docs.github.com/en/actions/reference/runners/github-hosted-runners#standard-github-hosted-runners-for-public-repositories), which is free for public repositories. Each run checks the screenshot gallery and dependency pins, builds the app, and runs the [Aggregated test plan](NodeCrypto/NodeCrypto/Aggregated.xctestplan). Failed runs keep the Xcode result bundle for one day when available.

Use **Product → Test** in Xcode or run the following from the repository root with Xcode 27.1 selected.

```sh
xcodebuild test -project NodeCrypto/NodeCrypto.xcodeproj \
  -scheme NodeCrypto -testPlan Aggregated \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0' \
  -onlyUsePackageVersionsFromResolvedFile -parallel-testing-enabled NO
```

For package unit tests on macOS, run `swift test --package-path Packages`. The iOS snapshot suite requires a simulator.

### Verify or update screenshots

The gallery above uses the [snapshot references](Packages/Tests/SnapshotsTests/__Snapshots__). The tests use a 402 × 874 pt viewport, 3× scale, light appearance, and disabled animations. Each test sets the language and text size. Use the same iOS runtime for recording and comparison. To run only the snapshots, use the following command.

```sh
xcodebuild test -project NodeCrypto/NodeCrypto.xcodeproj \
  -scheme NodeCrypto -only-testing:SnapshotsTests \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0'
```

The PNG references in `Packages/Tests/SnapshotsTests/__Snapshots__` use the test's name and a variant such as `en`, `fr`, or the wallet provider. To record a new reference, prefix the command with `TEST_RUNNER_SNAPSHOT_TESTING_RECORD=missing`. For an intentional change to an existing reference, use `TEST_RUNNER_SNAPSHOT_TESTING_RECORD=all` and narrow `-only-testing` to the affected suite or test. A recording run reports a test failure for each recorded reference. Review the images, then rerun the tests without the recording flag.

Refresh the gallery with `python3 scripts/update_readme_snapshots.py`. To check its links and generated markup, use `python3 scripts/update_readme_snapshots.py --check`.
