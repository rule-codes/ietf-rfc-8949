public import IETF_RFC_8949

extension IETF.RFC.`8949` {

    public static func decode<T: Swift.Decodable>(
        _ type: T.Type = T.self,
        from bytes: some Swift.Collection<UInt8>,
        keys: Keys = .text,
        representations: [Representation] = [],
        depth: Cardinal = 64
    ) throws(DecodingError) -> T {
        let rules = Value.Rules(keys: keys, representations: representations)
        let item: Value
        do throws(IETF.RFC.`8949`.Error) {
            item = try decode(Array(bytes), depth: depth)
        } catch {
            throw Value.Decoder(item: .undefined, codingPath: [], rules: rules)
                .corrupt("The given data was not valid CBOR.", underlying: error)
        }
        return try Value.Decoder(item: item, codingPath: [], rules: rules).decoded(type)
    }
}

extension IETF.RFC.`8949`.Value {

    struct Decoder {

        let item: IETF.RFC.`8949`.Value

        let codingPath: [any CodingKey]

        let rules: Rules
    }
}

extension IETF.RFC.`8949`.Value.Decoder: Swift.Decoder {

    var userInfo: [CodingUserInfoKey: Any] { [:] }

    func container<Key: CodingKey>(keyedBy type: Key.Type) throws(DecodingError) -> KeyedDecodingContainer<Key> {
        guard case .map(let pairs) = item else { throw mismatch(KeyedDecodingContainer<Key>.self) }
        return KeyedDecodingContainer(Keyed<Key>(pairs: pairs, decoder: self))
    }

    func unkeyedContainer() throws(DecodingError) -> any UnkeyedDecodingContainer {
        guard case .array(let items) = item else { throw mismatch((any UnkeyedDecodingContainer).self) }
        return Unkeyed(items: items, decoder: self)
    }

    func singleValueContainer() -> any SingleValueDecodingContainer { Single(decoder: self) }
}

extension IETF.RFC.`8949`.Value.Decoder {

    var isNull: Bool { item == .null || item == .undefined }

    func nested(_ item: IETF.RFC.`8949`.Value, at key: some CodingKey) -> Self {
        Self(item: item, codingPath: codingPath + [key], rules: rules)
    }

    func decoded<T: Swift.Decodable>(_ type: T.Type) throws(DecodingError) -> T {
        switch rules.forms[ObjectIdentifier(type)] {
        case .item(_, let decode):
            guard let value = decode(item) as? T else { throw mismatch(type) }
            return value

        case .tag(let tag):
            guard case .tagged(tag, let content) = item else { throw mismatch(type) }
            return try Self(item: content, codingPath: codingPath, rules: rules).plain(type)

        case nil:
            return try plain(type)
        }
    }

    private func plain<T: Swift.Decodable>(_ type: T.Type) throws(DecodingError) -> T {
        if let scalar = type as? any IETF.RFC.`8949`.Value.Scalar.Type, let value = try read(scalar) as? T { return value }
        do {
            return try T(from: self)
        } catch let error as DecodingError {
            throw error
        } catch {
            throw corrupt("\(type) threw an error that was not a DecodingError.", underlying: error)
        }
    }

    private func read<S: IETF.RFC.`8949`.Value.Scalar>(_ type: S.Type) throws(DecodingError) -> any IETF.RFC.`8949`.Value.Scalar {
        do throws(IETF.RFC.`8949`.Value.Refusal) {
            return try S.read(item)
        } catch {
            switch error {
            case .kind: throw mismatch(type)
            case .range: throw corrupt("The number does not fit in \(type) without loss.")
            }
        }
    }
}

extension IETF.RFC.`8949`.Value.Decoder {

    func missing(_ key: some CodingKey) -> DecodingError {
        .keyNotFound(
            key,
            DecodingError.Context(codingPath: codingPath, debugDescription: "No value associated with key \(key.stringValue).")
        )
    }

    func absent<T>(_ type: T.Type, _ description: String) -> DecodingError {
        .valueNotFound(type, DecodingError.Context(codingPath: codingPath, debugDescription: description))
    }

    private func mismatch<T>(_ type: T.Type) -> DecodingError {
        let description = "Expected to decode \(type) but found \(kind) instead."
        guard !isNull else { return absent(type, description) }
        return .typeMismatch(type, DecodingError.Context(codingPath: codingPath, debugDescription: description))
    }

    fileprivate func corrupt(_ description: String, underlying error: (any Swift.Error)? = nil) -> DecodingError {
        .dataCorrupted(
            DecodingError.Context(codingPath: codingPath, debugDescription: description, underlyingError: error)
        )
    }

    private var kind: String {
        switch item {
        case .unsigned, .negative: "an integer"
        case .bytes: "a byte string"
        case .text: "a text string"
        case .array: "an array"
        case .map: "a map"
        case .tagged(let tag, _): "an item with tag \(tag)"
        case .bool: "a boolean"
        case .null: "null"
        case .undefined: "undefined"
        case .simple(let simple): "simple value \(simple)"
        case .float: "a floating-point number"
        }
    }
}
