import IETF_RFC_8949

extension IETF.RFC.`8949`.Value.Decoder {

    struct Keyed<Key: CodingKey> {

        let index: [IETF.RFC.`8949`.Value: IETF.RFC.`8949`.Value]

        let allKeys: [Key]

        let decoder: IETF.RFC.`8949`.Value.Decoder

        init(pairs: [IETF.RFC.`8949`.Pair], decoder: IETF.RFC.`8949`.Value.Decoder) {
            var index = [IETF.RFC.`8949`.Value: IETF.RFC.`8949`.Value](minimumCapacity: pairs.count)
            for pair in pairs { index[pair.key] = pair.value }
            self.index = index
            self.allKeys = pairs.compactMap { decoder.rules.keys.key(Key.self, for: $0.key) }
            self.decoder = decoder
        }
    }
}

extension IETF.RFC.`8949`.Value.Decoder.Keyed {

    private func find(_ key: some CodingKey) -> IETF.RFC.`8949`.Value? { index[decoder.rules.keys.item(for: key)] }

    private func nested(_ key: some CodingKey) throws(DecodingError) -> IETF.RFC.`8949`.Value.Decoder {
        guard let item = find(key) else { throw decoder.missing(key) }
        return decoder.nested(item, at: key)
    }
}

extension IETF.RFC.`8949`.Value.Decoder.Keyed: KeyedDecodingContainerProtocol {

    var codingPath: [any CodingKey] { decoder.codingPath }

    func contains(_ key: Key) -> Bool { find(key) != nil }

    func decodeNil(forKey key: Key) throws(DecodingError) -> Bool { try nested(key).isNull }

    func decode(_ type: Int128.Type, forKey key: Key) throws(DecodingError) -> Int128 { try nested(key).decoded(type) }

    func decode(_ type: UInt128.Type, forKey key: Key) throws(DecodingError) -> UInt128 { try nested(key).decoded(type) }

    func decode<T: Swift.Decodable>(_ type: T.Type, forKey key: Key) throws(DecodingError) -> T {
        try nested(key).decoded(type)
    }

    func nestedContainer<Nested: CodingKey>(
        keyedBy type: Nested.Type,
        forKey key: Key
    ) throws(DecodingError) -> KeyedDecodingContainer<Nested> {
        try nested(key).container(keyedBy: type)
    }

    func nestedUnkeyedContainer(forKey key: Key) throws(DecodingError) -> any UnkeyedDecodingContainer {
        try nested(key).unkeyedContainer()
    }

    func superDecoder() throws(DecodingError) -> any Swift.Decoder { try nested(IETF.RFC.`8949`.Value.Step.super) }

    func superDecoder(forKey key: Key) throws(DecodingError) -> any Swift.Decoder { try nested(key) }
}
