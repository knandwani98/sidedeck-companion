import Foundation
import Network
import Security

struct TLSKey: Sendable {
    var psk: Data
    var identity: String
}

enum TLSParameters {
    static func make(keys: [TLSKey]) -> NWParameters {
        let tls = NWProtocolTLS.Options()
        for key in keys {
            add(key, to: tls.securityProtocolOptions)
        }
        sec_protocol_options_append_tls_ciphersuite(
            tls.securityProtocolOptions,
            tls_ciphersuite_t(rawValue: UInt16(TLS_PSK_WITH_AES_128_GCM_SHA256))!
        )

        let parameters = NWParameters(tls: tls, tcp: NWProtocolTCP.Options())
        parameters.includePeerToPeer = true
        return parameters
    }

    static func make(psk: Data, identity: String) -> NWParameters {
        make(keys: [TLSKey(psk: psk, identity: identity)])
    }

    private static func add(_ key: TLSKey, to options: sec_protocol_options_t) {
        let pskData = key.psk.withUnsafeBytes { DispatchData(bytes: $0) }
        let identityData = Data(key.identity.utf8).withUnsafeBytes { DispatchData(bytes: $0) }
        sec_protocol_options_add_pre_shared_key(
            options,
            pskData as dispatch_data_t,
            identityData as dispatch_data_t
        )
    }
}
