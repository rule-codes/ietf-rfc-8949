import IETF_RFC_8949

extension IETF.RFC.`8949`.Value.Encoder {

    struct Keyed<Key: CodingKey> {

        let members: Node.Members

        let encoder: IETF.RFC.`8949`.Value.Encoder
    }
}

extension IETF.RFC.`8949`.Value.Encoder.Keyed {

    private func nested(_ key: some CodingKey) -> IETF.RFC.`8949`.Value.Encoder {
        encoder.nested(members.node(for: key), at: key)
    }
}

extension IETF.RFC.`8949`.Value.Encoder.Keyed: KeyedEncodingContainerProtocol {

    var codingPath: [any CodingKey] { encoder.codingPath }

    mutating func encodeNil(forKey key: Key) { nested(key).node.state = .item(.null) }

    mutating func encode(_ value: Int128, forKey key: Key) throws(EncodingError) { try nested(key).encoded(value) }

    mutating func encode(_ value: UInt128, forKey key: Key) throws(EncodingError) { try nested(key).encoded(value) }

    mutating func encode<T: Swift.Encodable>(_ value: T, forKey key: Key) throws(EncodingError) {
        try nested(key).encoded(value)
    }

    mutating func nestedContainer<Nested: CodingKey>(
        keyedBy type: Nested.Type,
        forKey key: Key
    ) -> KeyedEncodingContainer<Nested> {
        nested(key).container(keyedBy: type)
    }

    mutating func nestedUnkeyedContainer(forKey key: Key) -> any UnkeyedEncodingContainer {
        nested(key).unkeyedContainer()
    }

    mutating func superEncoder() -> any Swift.Encoder { nested(IETF.RFC.`8949`.Value.Step.super) }

    mutating func superEncoder(forKey key: Key) -> any Swift.Encoder { nested(key) }
}
