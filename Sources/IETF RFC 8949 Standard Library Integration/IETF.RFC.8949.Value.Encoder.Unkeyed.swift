import IETF_RFC_8949

extension IETF.RFC.`8949`.Value.Encoder {

    struct Unkeyed {

        let elements: Node.Elements

        let encoder: IETF.RFC.`8949`.Value.Encoder
    }
}

extension IETF.RFC.`8949`.Value.Encoder.Unkeyed {

    private func next() -> IETF.RFC.`8949`.Value.Encoder {
        let node = IETF.RFC.`8949`.Value.Encoder.Node()
        let key = IETF.RFC.`8949`.Value.Step.index(count)
        elements.nodes.append(node)
        return encoder.nested(node, at: key)
    }
}

extension IETF.RFC.`8949`.Value.Encoder.Unkeyed: UnkeyedEncodingContainer {

    var codingPath: [any CodingKey] { encoder.codingPath }

    var count: Int { elements.nodes.count }

    mutating func encodeNil() { next().node.state = .item(.null) }

    mutating func encode(_ value: Int128) throws(EncodingError) { try next().encoded(value) }

    mutating func encode(_ value: UInt128) throws(EncodingError) { try next().encoded(value) }

    mutating func encode<T: Swift.Encodable>(_ value: T) throws(EncodingError) { try next().encoded(value) }

    mutating func nestedContainer<Nested: CodingKey>(keyedBy type: Nested.Type) -> KeyedEncodingContainer<Nested> {
        next().container(keyedBy: type)
    }

    mutating func nestedUnkeyedContainer() -> any UnkeyedEncodingContainer { next().unkeyedContainer() }

    mutating func superEncoder() -> any Swift.Encoder { next() }
}
