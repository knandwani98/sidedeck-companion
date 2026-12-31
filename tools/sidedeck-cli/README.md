# sidedeck-cli

Command-line client for SideDeck protocol, pairing, and mute checks without a phone.

```bash
swift run --package-path tools/sidedeck-cli sidedeck-cli demo
swift run --package-path tools/sidedeck-cli sidedeck-cli pair
swift run --package-path tools/sidedeck-cli sidedeck-cli mute
swift run --package-path tools/sidedeck-cli sidedeck-cli mute --dev
```

`pair` needs SideDeck Companion running with the Pair window open.
