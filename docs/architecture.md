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
| App | `mac/SideDeckCompanion/App` | Starts the menu-bar app, wires dependencies, starts the link server |
| Presentation | `mac/SideDeckCompanion/Presentation` | Menu bar, Test Actions window, pairing QR and device list, placeholder Editor |
| Domain | `mac/SideDeckCompanion/Domain` | Entities, use cases, and ports |
| Data | `mac/SideDeckCompanion/Data` | Core Audio, DisplayServices, NSWorkspace, CGEvent, Shortcuts, TLS link, Keychain |
| Protocol | `packages/SideDeckProtocol` | Shared messages, deck JSON, framing, and pairing QR payload |
| CLI | `tools/sidedeck-cli` | Protocol, pairing, and mute checks without a phone |

Domain does not import SwiftUI, AppKit, Core Audio, or the file system.

## Link

- Bonjour type: `_sidedeck._tcp`
- Development port: `8742`
- Transport: TLS 1.2 PSK
- Pairing QR: Mac ID, key ID, 32-byte key, port. Expires after 120 seconds and works once.
- Paired device keys live in Keychain. Removing a device deletes its key and closes that session.
- Debug builds still accept a development key. It must not ship.
- First message must be `hello`
- Phase 3 `press` with button ID `mute` toggles Mac mute

## How to run

- Mac app: open `mac/SideDeckCompanion.xcodeproj` from `sd-companion` and press Run.
- Protocol: `swift test --package-path packages/SideDeckProtocol`
- Pair without a phone: open **Pair…**, then `swift run --package-path tools/sidedeck-cli sidedeck-cli pair`
- Mute over the link: `swift run --package-path tools/sidedeck-cli sidedeck-cli mute`
- iPhone app: sibling folder `../sidedeck`
