# Development notes

Short notes on problems that came up while building SideDeck Companion: what failed, what you tried, and what you chose.

## Phase 0

The App Intents / `linkd.autoShortcut` console lines on launch are system noise. SideDeck Companion does not use App Intents yet.

## Phase 1 action spike

Machine: MacBook, macOS 27.2.1, 31 December 2026.

### Volume and mute

- Worked with Core Audio on the default output device.
- Read and wrote `kAudioHardwareServiceDeviceProperty_VirtualMainVolume`.
- Read and wrote `kAudioDevicePropertyMute`.
- Verified set volume 0.50 → 0.35, mute on, then restored 0.50 / unmuted.
- The Test Actions window listens for volume and mute changes, including changes made outside the app.

### Brightness

- `DisplayServicesGetBrightness` and `DisplayServicesSetBrightness` loaded with `dlopen` / `dlsym`.
- Built-in display read `0.539`. Set to `0.439`, then restored `0.539`.
- If DisplayServices is missing or the display is not controllable, the brightness slider stays disabled.

### Keyboard shortcut

- Posting keys uses `CGEvent`.
- macOS requires Accessibility permission. The Test Actions window can prompt and open the Accessibility settings pane.
- The test key is F13, chosen because it is rarely bound.

### Open app and website

- Apps open through `NSWorkspace` by bundle ID. Phase 1 uses TextEdit (`com.apple.TextEdit`).
- Websites open through `NSWorkspace.open`.

### Apple Shortcuts

- `shortcuts list` works on this Mac and returns the user's shortcuts.
- The Test Actions window lists those names and runs the selected one with `shortcuts run`.
- Home shortcuts were not auto-run during the spike.

## Phase 2 protocol

- Framing uses a 4-byte big-endian length plus JSON, max 1 MB.
- Partial reads, two frames in one read, zero-length frames, oversized frames, version mismatch, and unknown deck schema versions are covered by unit tests and the CLI demo.
- TLS and Bonjour are not in this phase.

## Phase 3 link

- System Settings showed `SideDeckCompanion` because `CFBundleName` followed `PRODUCT_NAME`. Both `CFBundleName` and `CFBundleDisplayName` are now `SideDeck Companion`.
- TLS PSK with Network.framework worked on localhost using cipher `TLS_PSK_WITH_AES_128_GCM_SHA256`.
- CLI `mute` toggled mute on, then off, over the development key.
- The development key is Debug-only and must be removed before release.

## Phase 4 pairing

- Pairing QR payload is JSON: version, Mac ID, key ID, 32-byte key, and port.
- The Mac writes `~/Library/Application Support/SideDeck Companion/current-pairing.json` while a code is active so the CLI can pair without a camera.
- Each paired device gets its own TLS PSK identity. Unknown or removed keys are rejected after `hello`.
- The iPhone app is not in this phase. `sidedeck-cli pair` is the stand-in client.

## Phase 5 actions

- Button presses go through `ActionRouter`. The phone sends a button ID, never an action payload.
- A second press is ignored while that button is still running.
- Multi-actions run in order and stop at the first failure.
- The built-in deck has Mute, TextEdit, Apple, My Portfolio, and F13 until the editor saves a file.

## Phase 6 deck editor

- The editor writes `~/Library/Application Support/SideDeck Companion/deck.json` and keeps `deck.json.bak`.
- A corrupt deck file loads the backup. A missing file seeds the starter deck.
- Each button currently has one action. Multi-actions stay a Pro feature.
- After Save, the Mac sends the updated client deck to the connected phone.
- Core Audio now fans volume and mute changes out to every observer, so the Test Actions window and the phone can both listen.
- After `hello`, the Mac sends `welcome`, the client deck, and `state`. Later volume or mute changes are pushed as `state`.

