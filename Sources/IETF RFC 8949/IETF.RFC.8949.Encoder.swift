extension IETF.RFC.`8949` {

    public enum Serialization: Sendable, Hashable {

        case preferred

        case deterministic
    }
}

extension IETF.RFC.`8949` {

    public static func encode(_ value: Value, serialization: Serialization = .preferred) -> [UInt8] {
        var bytes: [UInt8] = []
        append(value, to: &bytes, serialization: serialization)
        return bytes
    }

    public static func append(_ value: Value, to bytes: inout [UInt8], serialization: Serialization = .preferred) {
        switch value {
        case .unsigned(let n):
            append(head: .unsigned(Argument(n)), to: &bytes)

        case .negative(let n):
            append(head: .negative(Argument(n)), to: &bytes)

        case .bytes(let content):
            append(bytes: content, to: &bytes)

        case .text(let text):
            append(text: text, to: &bytes)

        case .array(let items):
            append(head: .array(.definite(Argument(UInt64(items.count)))), to: &bytes)
            for item in items {
                append(item, to: &bytes, serialization: serialization)
            }

        case .map(let pairs):
            append(head: .map(.definite(Argument(UInt64(pairs.count)))), to: &bytes)
            switch serialization {
            case .preferred:
                for pair in pairs {
                    append(pair.key, to: &bytes, serialization: serialization)
                    append(pair.value, to: &bytes, serialization: serialization)
                }

            case .deterministic:
                let encoded = pairs.map { pair in
                    (key: encode(pair.key, serialization: serialization), value: pair.value)
                }
                for pair in encoded.sorted(by: { $0.key.lexicographicallyPrecedes($1.key) }) {
                    bytes += pair.key
                    append(pair.value, to: &bytes, serialization: serialization)
                }
            }

        case .tagged(let tag, let item):
            append(head: .tag(Argument(tag)), to: &bytes)
            append(item, to: &bytes, serialization: serialization)

        case .bool(let flag):
            append(head: .simple(flag ? 21 : 20), to: &bytes)

        case .null:
            append(head: .simple(22), to: &bytes)

        case .undefined:
            append(head: .simple(23), to: &bytes)

        case .simple(let simple):
            append(head: .simple(simple), to: &bytes)

        case .float(let number):
            append(head: Token(shortest: number), to: &bytes)
        }
    }
}

extension IETF.RFC.`8949` {

    public static func append(head token: Token, to bytes: inout [UInt8]) {
        let (initial, argument) = token.head
        bytes.append(initial)
        let width = Token.width(of: initial)
        if width == 8 {
            bytes.append(UInt8(truncatingIfNeeded: argument >> 56))
            bytes.append(UInt8(truncatingIfNeeded: argument >> 48))
            bytes.append(UInt8(truncatingIfNeeded: argument >> 40))
            bytes.append(UInt8(truncatingIfNeeded: argument >> 32))
        }
        if width >= 4 {
            bytes.append(UInt8(truncatingIfNeeded: argument >> 24))
            bytes.append(UInt8(truncatingIfNeeded: argument >> 16))
        }
        if width >= 2 { bytes.append(UInt8(truncatingIfNeeded: argument >> 8)) }
        if width >= 1 { bytes.append(UInt8(truncatingIfNeeded: argument)) }
    }

    public static func append(bytes content: some Swift.Collection<UInt8>, to bytes: inout [UInt8]) {
        append(head: .bytes(.definite(Argument(UInt64(content.count)))), to: &bytes)
        bytes.append(contentsOf: content)
    }

    public static func append(text: some StringProtocol, to bytes: inout [UInt8]) {
        append(head: .text(.definite(Argument(UInt64(text.utf8.count)))), to: &bytes)
        bytes.append(contentsOf: text.utf8)
    }
}
