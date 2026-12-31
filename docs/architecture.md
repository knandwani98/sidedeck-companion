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
| Presentation | `SideDeckCompanion/Presentation` | Menu bar, Test Actions window, pairing QR and device list, placeholder Editor |
| Domain | `SideDeckCompanion/Domain` | Entities, use cases, and ports |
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
- `press` with button ID `mute` toggles Mac mute

## How to run

- Mac app: open `SideDeckCompanion.xcodeproj` and press Run.
- Protocol: `swift test --package-path Packages/SideDeckProtocol`
- Pair without a phone: open **Pair…**, then `swift run --package-path Tools/SideDeckCLI sidedeck-cli pair`
- Mute over the link: `swift run --package-path Tools/SideDeckCLI sidedeck-cli mute`
- iPhone app: sibling folder `../sidedeck`
