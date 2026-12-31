# SideDeck Companion

Menu-bar Mac app for SideDeck.

## Open and run

1. Open `mac/SideDeckCompanion.xcodeproj` from the `sd-companion` folder in Xcode.
2. Choose the **SideDeckCompanion** scheme.
3. Press Run. If an older copy is already running, stop it first.

The app name is **SideDeck Companion**. A grid icon appears in the menu bar. There is no Dock icon.

## Phase 4: pair without a phone

1. Stop any old run, then Run from Xcode.
2. Click the menu-bar icon, then **Pair…**. A QR code appears and expires after 120 seconds.
3. From the repo root:

```bash
swift run --package-path tools/sidedeck-cli sidedeck-cli pair
swift run --package-path tools/sidedeck-cli sidedeck-cli mute
```

`pair` reads the current Pair window code, connects with that key, and saves it for later. `mute` then uses the saved pairing key. The Pair window should list `sidedeck-cli`. **Remove** deletes that key and the next `mute` with the saved pairing should fail.

To keep using the Debug development key:

```bash
swift run --package-path tools/sidedeck-cli sidedeck-cli mute --dev
```

The development key is for Debug only and must not ship.

## Earlier checks

- Phase 1: **Test Actions…** for volume, brightness, TextEdit, apple.com, F13, Shortcuts.
- Phase 2: `swift test --package-path packages/SideDeckProtocol`
- Phase 3: `sidedeck-cli mute --dev` over the development key.

Editor is still a placeholder.

## Architecture

See [docs/architecture.md](../docs/architecture.md). The iPhone app is in `../../sidedeck`.
