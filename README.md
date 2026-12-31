# SideDeck Companion

Mac companion for SideDeck. The iPhone and iPad app lives in the sibling `sidedeck` folder.

## Open and run

1. Open `mac/SideDeckCompanion.xcodeproj` in Xcode.
2. Choose the **SideDeckCompanion** scheme.
3. Press Run. If an older copy is already running, stop it first.

The app name is **SideDeck Companion**. A grid icon appears in the menu bar.

## Pair

1. Click the menu-bar icon, then **Pair…**.
2. Scan the QR with the SideDeck iPhone app, or pair from this folder with:

```bash
swift run --package-path tools/sidedeck-cli sidedeck-cli pair
swift run --package-path tools/sidedeck-cli sidedeck-cli mute
```

The development key is Debug-only:

```bash
swift run --package-path tools/sidedeck-cli sidedeck-cli mute --dev
```

## Architecture

See [docs/architecture.md](docs/architecture.md) and [mac/README.md](mac/README.md).
