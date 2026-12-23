import IETF_RFC_8949

extension IETF.RFC.`8949`.Value.Encoder {

    struct Single {

        let encoder: IETF.RFC.`8949`.Value.Encoder
    }
}

extension IETF.RFC.`8949`.Value.Encoder.Single: SingleValueEncodingContainer {

    var codingPath: [any CodingKey] { encoder.codingPath }

    mutating func encodeNil() { encoder.node.state = .item(.null) }

    mutating func encode(_ value: Int128) throws(EncodingError) { try encoder.encoded(value) }

    mutating func encode(_ value: UInt128) throws(EncodingError) { try encoder.encoded(value) }

    mutating func encode<T: Swift.Encodable>(_ value: T) throws(EncodingError) { try encoder.encoded(value) }
}
