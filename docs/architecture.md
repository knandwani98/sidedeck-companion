# SideDeck Companion architecture

Classic clean architecture. Dependencies point inward.

```text
Presentation  -->  Domain  <--  Data
       \            ^
        \           |
         --> App composition root
```

## Layers

| Layer | Folder | Responsibility |
| --- | --- | --- |
| App | `SideDeckCompanion/App` | Starts the menu-bar app, wires dependencies, starts the link server |
| Presentation | `SideDeckCompanion/Presentation` | Menu bar, Test Actions window, pairing QR and device list, 5 × 3 Deck Editor |
| Domain | `SideDeckCompanion/Domain` | Entities, use cases, ports, action router, and executors |
| Data | `SideDeckCompanion/Data` | Core Audio, DisplayServices, NSWorkspace, CGEvent, Shortcuts, TLS link, Keychain |
| Protocol | `Packages/SideDeckProtocol` | Shared messages, deck JSON, framing, and pairing QR payload |
| CLI | `Tools/SideDeckCLI` | Protocol, pairing, and mute checks without a phone |

Domain does not import SwiftUI, AppKit, Core Audio, or the file system.

## Link

- Bonjour type: `_sidedeck._tcp`
- Development port: `8742`
- Transport: TLS 1.2 PSK
- Pairing QR: Mac ID, key ID, 32-byte key, port. Expires after 120 seconds and works once.
- Paired device keys live in Keychain. Removing a device deletes its key and closes that session.
- Debug builds still accept a development key. It must not ship.
- First message must be `hello`
- After `welcome`, the Mac sends the client deck and current state
- `press` looks up the button ID and runs its actions
- Volume and mute changes are pushed to the connected phone as `state`
- Saving the editor writes `deck.json` and pushes a new `deck` to the connected phone

## How to run

- Mac app: open `SideDeckCompanion.xcodeproj` and press Run.
- Protocol: `swift test --package-path Packages/SideDeckProtocol`
- Pair without a phone: open **Pair…**, then `swift run --package-path Tools/SideDeckCLI sidedeck-cli pair`
- Mute over the link: `swift run --package-path Tools/SideDeckCLI sidedeck-cli mute`
- Press a button: `swift run --package-path Tools/SideDeckCLI sidedeck-cli press textedit --dev`
- iPhone app: sibling folder `../sidedeck`
