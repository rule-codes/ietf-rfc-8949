import IETF_RFC_8949

extension IETF.RFC.`8949`.Value.Decoder {

    struct Single {

        let decoder: IETF.RFC.`8949`.Value.Decoder
    }
}

extension IETF.RFC.`8949`.Value.Decoder.Single: SingleValueDecodingContainer {

    var codingPath: [any CodingKey] { decoder.codingPath }

    func decodeNil() -> Bool { decoder.isNull }

    func decode(_ type: Int128.Type) throws(DecodingError) -> Int128 { try decoder.decoded(type) }

    func decode(_ type: UInt128.Type) throws(DecodingError) -> UInt128 { try decoder.decoded(type) }

    func decode<T: Swift.Decodable>(_ type: T.Type) throws(DecodingError) -> T { try decoder.decoded(type) }
}
