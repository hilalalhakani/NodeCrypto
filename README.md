# NodeCrypto

NodeCrypto is a SwiftUI demo of an NFT marketplace. It includes onboarding, wallet selection, NFT discovery, search, profile editing, a collectible creation flow, and notifications. Wallet selection uses a demo account. Catalog artwork and video ship with the app, and new listings and uploaded images are stored on the device. English and French strings ship with the app.

The app uses The Composable Architecture. Feature modules in `Packages/Sources` own state, actions, and reducers. Tests in `Packages/Tests` cover reducer behavior and screen appearance.

## Screenshots

These examples come from the project's checked-in iOS snapshot references.

<!-- SNAPSHOT_GALLERY_START -->

| Onboarding | Choose a wallet | Marketplace |
| --- | --- | --- |
| <img src="Packages/Tests/SnapshotsTests/__Snapshots__/OnboardingSnapshotsTests/testStep1_welcome.testStep1_welcome.png" alt="Onboarding" width="230"> | <img src="Packages/Tests/SnapshotsTests/__Snapshots__/ConnectWalletSnapshotsTests/testConnectWalletView_empty.testConnectWalletView_empty.png" alt="Choose a wallet" width="230"> | <img src="Packages/Tests/SnapshotsTests/__Snapshots__/HomeTests/test_loadedState.test_loadedState.png" alt="Marketplace" width="230"> |

| Discover | Item details | Profile |
| --- | --- | --- |
| <img src="Packages/Tests/SnapshotsTests/__Snapshots__/SearchFeatureTests/testSearchingStateWithResults.testSearchingStateWithResults.png" alt="Discover" width="230"> | <img src="Packages/Tests/SnapshotsTests/__Snapshots__/CreateFeatureSnapshotsTests/test_itemDetailsView_fixedPrice.test_itemDetailsView_fixedPrice.png" alt="Item details" width="230"> | <img src="Packages/Tests/SnapshotsTests/__Snapshots__/ProfileSnapshotsTests/testLoadedState_onSaleTab.testLoadedState_onSaleTab.png" alt="Profile" width="230"> |

<!-- SNAPSHOT_GALLERY_END -->

## Run the app and tests

Open `NodeCrypto/NodeCrypto.xcodeproj` in Xcode, choose the **NodeCrypto** scheme and an iOS simulator, and run the app. Use **Product → Test** to run the aggregate test plan. To run the package unit tests on macOS, use `swift test --package-path Packages` from the repository root.

## Verify or update screenshots

CI uses Xcode 27.1 and an iPhone 17 simulator running iOS 27.0. The snapshot suite uses a 402 × 874 pt light appearance at 3× scale. Use the same iOS runtime for recording and comparison. To run only the screen tests on an installed iPhone 17 simulator, run the following command from the repository root.

```sh
xcodebuild test -project NodeCrypto/NodeCrypto.xcodeproj \
  -scheme NodeCrypto -only-testing:SnapshotsTests \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.0'
```

Normal runs compare the rendered screens with the PNGs in `Packages/Tests/SnapshotsTests/__Snapshots__`. For an intentional design change, set `TEST_RUNNER_SNAPSHOT_TESTING_RECORD=all` before the command and narrow `-only-testing` to the affected suite or test. Review the changed images, then run the same test again with recording disabled.

Refresh the gallery with `python3 scripts/update_readme_snapshots.py`. To check its links and generated markup, use `python3 scripts/update_readme_snapshots.py --check`.
