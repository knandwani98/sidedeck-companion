# SideDeckCLI

Command-line client for SideDeck protocol, pairing, and button checks without a phone.

```bash
swift run --package-path Tools/SideDeckCLI sidedeck-cli demo
swift run --package-path Tools/SideDeckCLI sidedeck-cli pair
swift run --package-path Tools/SideDeckCLI sidedeck-cli mute
swift run --package-path Tools/SideDeckCLI sidedeck-cli mute --dev
swift run --package-path Tools/SideDeckCLI sidedeck-cli press textedit --dev
```

`pair` needs SideDeck Companion running with the Pair window open.
