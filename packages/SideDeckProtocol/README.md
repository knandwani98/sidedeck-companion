# SideDeckProtocol

Shared SideDeck message types, JSON encoding, and 4-byte length framing.

- Protocol version: 1
- Frame: 4-byte big-endian length, then UTF-8 JSON
- Max JSON size: 1 MB
- Pairing QR payload: `{v, macId, keyId, key, port}` with a 32-byte key

```bash
swift test --package-path packages/SideDeckProtocol
```
