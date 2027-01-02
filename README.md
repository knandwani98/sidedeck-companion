# SideDeck Companion

Menu-bar Mac app for SideDeck. It pairs with the iPhone and iPad app, then runs Mac actions over the local network.

The iPhone and iPad app lives in the sibling `sidedeck` folder.

## Requirements

- macOS 14 or later
- Xcode 16 or later
- A Mac and an iPhone or iPad on the same Wi-Fi network

## Open and run

1. Open `SideDeckCompanion.xcodeproj` in Xcode.
2. Choose the **SideDeckCompanion** scheme.
3. Press Run. If an older copy is already running, stop it first.

The app name is **SideDeck Companion**. A grid icon appears in the menu bar. There is no Dock icon.

To edit buttons, click the menu-bar icon, then **Open SideDeck**. Click a slot, set the name, icon, color, and action, or drag a button to another slot, then **Save**.

## Pair

1. Click the menu-bar icon, then **Pair…**.
2. Scan the QR code with the SideDeck iPhone app.

The pairing code expires after 120 seconds and works once.

To pair without a phone, keep the Pair window open and run:

```bash
swift run --package-path Tools/SideDeckCLI sidedeck-cli pair
swift run --package-path Tools/SideDeckCLI sidedeck-cli mute
```

The development key is Debug-only:

```bash
swift run --package-path Tools/SideDeckCLI sidedeck-cli mute --dev
swift run --package-path Tools/SideDeckCLI sidedeck-cli press textedit --dev
```

## Test

```bash
swift test --package-path Packages/SideDeckProtocol
xcodebuild test -project SideDeckCompanion.xcodeproj -scheme SideDeckCompanion -destination 'platform=macOS'
```

## Project layout

```text
SideDeckCompanion.xcodeproj   Mac app project
SideDeckCompanion/            App, domain, data, and UI
SideDeckCompanionTests/       Mac app unit tests
Configuration/                Info.plist and entitlements
Packages/SideDeckProtocol/    Shared messages, framing, and pairing payload
Tools/SideDeckCLI/            Command-line client for pairing and mute checks
docs/                         Architecture and development notes
```

## Architecture

See [docs/architecture.md](docs/architecture.md).
