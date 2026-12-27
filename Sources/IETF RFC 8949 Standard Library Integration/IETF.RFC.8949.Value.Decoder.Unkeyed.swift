import IETF_RFC_8949

extension IETF.RFC.`8949`.Value.Decoder {

    struct Unkeyed {

        let items: [IETF.RFC.`8949`.Value]

        let decoder: IETF.RFC.`8949`.Value.Decoder

        private var position: UInt = 0

        init(items: [IETF.RFC.`8949`.Value], decoder: IETF.RFC.`8949`.Value.Decoder) {
            self.items = items
            self.decoder = decoder
        }
    }
}

extension IETF.RFC.`8949`.Value.Decoder.Unkeyed {

    private func current<Item>(_ type: Item.Type) throws(DecodingError) -> IETF.RFC.`8949`.Value.Decoder {
        let key = IETF.RFC.`8949`.Value.Step.index(currentIndex)
        guard position < UInt(items.count) else {
            throw decoder.nested(.undefined, at: key).absent(type, "The array is at its end: it holds \(items.count) item(s).")
        }
        return decoder.nested(items[Int(position)], at: key)
    }

    private mutating func next<Item, T>(
        _ type: Item.Type,
        _ read: (IETF.RFC.`8949`.Value.Decoder) throws(DecodingError) -> T
    ) throws(DecodingError) -> T {
        let value = try read(current(type))
        position += 1
        return value
    }
}

extension IETF.RFC.`8949`.Value.Decoder.Unkeyed: UnkeyedDecodingContainer {

    var codingPath: [any CodingKey] { decoder.codingPath }

    var count: Int? { items.count }

    var currentIndex: Int { Int(clamping: position) }

    var isAtEnd: Bool { currentIndex == items.count }

    mutating func decodeNil() throws(DecodingError) -> Bool {
        let isNull = try current(Any?.self).isNull
        if isNull { position += 1 }
        return isNull
    }

    mutating func decode(_ type: Int128.Type) throws(DecodingError) -> Int128 {
        try next(type) { decoder throws(DecodingError) in try decoder.decoded(type) }
    }

    mutating func decode(_ type: UInt128.Type) throws(DecodingError) -> UInt128 {
        try next(type) { decoder throws(DecodingError) in try decoder.decoded(type) }
    }

    mutating func decode<T: Swift.Decodable>(_ type: T.Type) throws(DecodingError) -> T {
        try next(type) { decoder throws(DecodingError) in try decoder.decoded(type) }
    }

    mutating func nestedContainer<Nested: CodingKey>(
        keyedBy type: Nested.Type
    ) throws(DecodingError) -> KeyedDecodingContainer<Nested> {
        try next(KeyedDecodingContainer<Nested>.self) { decoder throws(DecodingError) in
            try decoder.container(keyedBy: type)
        }
    }

    mutating func nestedUnkeyedContainer() throws(DecodingError) -> any UnkeyedDecodingContainer {
        try next((any UnkeyedDecodingContainer).self) { decoder throws(DecodingError) in try decoder.unkeyedContainer() }
    }

    mutating func superDecoder() throws(DecodingError) -> any Swift.Decoder {
        try next((any Swift.Decoder).self) { decoder throws(DecodingError) in decoder }
    }
}
