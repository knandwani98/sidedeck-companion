import Foundation
import Testing
@testable import SideDeckProtocol

struct PairingPayloadTests {
    @Test func roundTripsJSON() throws {
        let payload = PairingPayload(
            macId: "mac-1",
            keyId: "key-1",
            key: Data(repeating: 7, count: 32),
            port: 8742
        )

        let decoded = try PairingPayload.parse(try payload.jsonString())
        #expect(decoded == payload)
    }

    @Test func rejectsShortKey() {
        let json = """
        {"v":1,"macId":"mac-1","keyId":"key-1","key":"AQID","port":8742}
        """
        #expect(throws: ProtocolError.invalidJSON) {
            try PairingPayload.parse(json)
        }
    }

    @Test func rejectsUnsupportedVersion() throws {
        let payload = PairingPayload(
            v: 2,
            macId: "mac-1",
            keyId: "key-1",
            key: Data(repeating: 7, count: 32),
            port: 8742
        )
        #expect(throws: ProtocolError.invalidJSON) {
            try PairingPayload.parse(try payload.jsonString())
        }
    }
}
