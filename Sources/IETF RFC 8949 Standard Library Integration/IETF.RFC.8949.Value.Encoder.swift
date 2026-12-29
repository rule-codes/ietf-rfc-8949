public import IETF_RFC_8949

extension IETF.RFC.`8949` {

    public static func encode<T: Swift.Encodable>(
        _ value: T,
        keys: Keys = .text,
        representations: [Representation] = [],
        serialization: Serialization = .preferred,
        depth: Cardinal = 64
    ) throws(EncodingError) -> [UInt8] {
        let encoder = Value.Encoder(
            node: Value.Encoder.Node(),
            codingPath: [],
            rules: Value.Rules(keys: keys, representations: representations),
            depth: Int(clamping: depth)
        )
        try encoder.encoded(value)
        let item = try encoder.item()
        do throws(IETF.RFC.`8949`.Error) {
            return try encode(item, serialization: serialization, depth: depth)
        } catch {
            throw encoder.invalid(value, "The value would be written as CBOR that is not read back.", underlying: error)
        }
    }
}

extension IETF.RFC.`8949`.Value {

    struct Encoder {

        let node: Node

        let codingPath: [any CodingKey]

        let rules: Rules

        let depth: Int
    }
}

extension IETF.RFC.`8949`.Value.Encoder: Swift.Encoder {

    var userInfo: [CodingUserInfoKey: Any] { [:] }

    func container<Key: CodingKey>(keyedBy type: Key.Type) -> KeyedEncodingContainer<Key> {
        KeyedEncodingContainer(Keyed<Key>(members: node.map(), encoder: self))
    }

    func unkeyedContainer() -> any UnkeyedEncodingContainer {
        Unkeyed(elements: node.array(), encoder: self)
    }

    func singleValueContainer() -> any SingleValueEncodingContainer { Single(encoder: self) }
}

extension IETF.RFC.`8949`.Value.Encoder {

    func nested(_ node: Node, at key: some CodingKey) -> Self {
        Self(node: node, codingPath: codingPath + [key], rules: rules, depth: below)
    }

    private var below: Int { depth < 0 ? depth : depth - 1 }

    private func beneath(_ content: Node) -> Self {
        Self(node: content, codingPath: codingPath, rules: rules, depth: below)
    }

    func encoded<T: Swift.Encodable>(_ value: T) throws(EncodingError) {
        guard depth >= 0 else { throw tooDeep(value) }
        switch rules.forms[ObjectIdentifier(T.self)] {
        case .item(let encode, _):
            guard let item = encode(value) else { throw invalid(value, "The representation given for \(T.self) refused the value.") }
            node.state = .item(item)

        case .tag(let tag):
            let content = Node()
            node.state = .tagged(tag, content)
            try beneath(content).plain(value)

        case nil:
            try plain(value)
        }
    }

    private func plain<T: Swift.Encodable>(_ value: T) throws(EncodingError) {
        if let scalar = value as? any IETF.RFC.`8949`.Value.Scalar {
            node.state = .item(scalar.item)
            return
        }
        do {
            try value.encode(to: self)
        } catch let error as EncodingError {
            throw error
        } catch {
            throw invalid(value, "\(T.self) threw an error that was not an EncodingError.", underlying: error)
        }
    }
}

extension IETF.RFC.`8949`.Value.Encoder {

    func item() throws(EncodingError) -> IETF.RFC.`8949`.Value {
        switch node.state {
        case .empty:
            return try bounded(.map([]))

        case .item(let item):
            return try bounded(item)

        case .tagged(let tag, let content):
            return .tagged(tag, try beneath(content).item())

        case .array(let elements):
            var items: [IETF.RFC.`8949`.Value] = []
            items.reserveCapacity(elements.nodes.count)
            for (index, node) in elements.nodes.enumerated() {
                items.append(try nested(node, at: IETF.RFC.`8949`.Value.Step.index(index)).item())
            }
            return try bounded(.array([]), as: .array(items))

        case .map(let members):
            var pairs: [IETF.RFC.`8949`.Pair] = []
            var seen: Set<IETF.RFC.`8949`.Value> = []
            pairs.reserveCapacity(members.nodes.count)
            for (key, node) in members.nodes {
                let encoder = nested(node, at: key)
                let name = rules.keys.item(for: key)
                guard seen.insert(name).inserted else {
                    throw encoder.invalid(key, "Another key of this map is written as the same item.")
                }
                pairs.append(IETF.RFC.`8949`.Pair(key: name, value: try encoder.item()))
            }
            return try bounded(.map([]), as: .map(pairs))
        }
    }

    private func bounded(_ item: IETF.RFC.`8949`.Value, as whole: IETF.RFC.`8949`.Value? = nil) throws(EncodingError) -> IETF.RFC.`8949`.Value {
        guard item.fits(depth) else { throw tooDeep(item) }
        return whole ?? item
    }

    private func tooDeep(_ value: Any) -> EncodingError {
        invalid(value, "The value is nested deeper than the depth allowed.")
    }

    func invalid(_ value: Any, _ description: String, underlying error: (any Swift.Error)? = nil) -> EncodingError {
        .invalidValue(
            value,
            EncodingError.Context(codingPath: codingPath, debugDescription: description, underlyingError: error)
        )
    }
}

extension IETF.RFC.`8949`.Value {

    fileprivate func fits(_ depth: Int) -> Bool {
        switch self {
        case .array(let items): depth > 0 && items.allSatisfy { $0.fits(depth - 1) }
        case .map(let pairs): depth > 0 && pairs.allSatisfy { $0.key.fits(depth - 1) && $0.value.fits(depth - 1) }
        case .tagged(_, let content): depth > 0 && content.fits(depth - 1)
        default: depth >= 0
        }
    }
}
