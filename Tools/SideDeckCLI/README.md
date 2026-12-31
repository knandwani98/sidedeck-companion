# SideDeckCLI

Command-line client for SideDeck protocol, pairing, and mute checks without a phone.

```bash
swift run --package-path Tools/SideDeckCLI sidedeck-cli demo
swift run --package-path Tools/SideDeckCLI sidedeck-cli pair
swift run --package-path Tools/SideDeckCLI sidedeck-cli mute
swift run --package-path Tools/SideDeckCLI sidedeck-cli mute --dev
```

`pair` needs SideDeck Companion running with the Pair window open.
