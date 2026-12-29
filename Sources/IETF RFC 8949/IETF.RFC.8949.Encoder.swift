extension IETF.RFC.`8949` {

    public enum Serialization: Sendable, Hashable {

        case preferred

        case deterministic
    }
}

extension IETF.RFC.`8949` {

    public static func encode(
        _ value: Value,
        serialization: Serialization = .preferred,
        depth: Cardinal = 64
    ) throws(IETF.RFC.`8949`.Error) -> [UInt8] {
        var bytes: [UInt8] = []
        try append(value, to: &bytes, serialization: serialization, depth: depth)
        return bytes
    }

    public static func append(
        _ value: Value,
        to bytes: inout [UInt8],
        serialization: Serialization = .preferred,
        depth: Cardinal = 64
    ) throws(IETF.RFC.`8949`.Error) {
        let start = bytes.count
        do throws(IETF.RFC.`8949`.Error) {
            try write(value, to: &bytes, serialization: serialization, depth: Int(clamping: depth))
        } catch {
            bytes.removeSubrange(start...)
            throw error
        }
    }
}

extension IETF.RFC.`8949` {

    private static func write(
        _ value: Value,
        to bytes: inout [UInt8],
        serialization: Serialization,
        depth: Int
    ) throws(IETF.RFC.`8949`.Error) {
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
            guard depth > 0 else { throw .depth(at: bytes.count) }
            append(head: .array(.definite(Argument(UInt64(items.count)))), to: &bytes)
            for item in items {
                try write(item, to: &bytes, serialization: serialization, depth: depth - 1)
            }

        case .map(let pairs):
            guard depth > 0 else { throw .depth(at: bytes.count) }
            append(head: .map(.definite(Argument(UInt64(pairs.count)))), to: &bytes)
            switch serialization {
            case .preferred:
                try write(pairs, to: &bytes, depth: depth - 1)

            case .deterministic:
                try write(sorted: pairs, to: &bytes, depth: depth - 1)
            }

        case .tagged(let tag, let item):
            guard depth > 0 else { throw .depth(at: bytes.count) }
            append(head: .tag(Argument(tag)), to: &bytes)
            try write(item, to: &bytes, serialization: serialization, depth: depth - 1)

        case .bool(let flag):
            append(head: .simple(flag ? 21 : 20), to: &bytes)

        case .null:
            append(head: .simple(22), to: &bytes)

        case .undefined:
            append(head: .simple(23), to: &bytes)

        case .simple(let simple):
            guard !(20..<32).contains(simple) else { throw .invalidSimple(simple, at: bytes.count) }
            append(head: .simple(simple), to: &bytes)

        case .float(let number):
            append(head: Token(shortest: number), to: &bytes)
        }
    }

    private static func write(
        _ pairs: [Pair],
        to bytes: inout [UInt8],
        depth: Int
    ) throws(IETF.RFC.`8949`.Error) {
        var keys: Set<Value> = []
        for pair in pairs {
            let start = bytes.count
            try write(pair.key, to: &bytes, serialization: .preferred, depth: depth)
            guard keys.insert(pair.key).inserted else { throw .duplicateKey(at: start) }
            try write(pair.value, to: &bytes, serialization: .preferred, depth: depth)
        }
    }

    private static func write(
        sorted pairs: [Pair],
        to bytes: inout [UInt8],
        depth: Int
    ) throws(IETF.RFC.`8949`.Error) {
        var encoded: [(key: [UInt8], value: Value)] = []
        encoded.reserveCapacity(pairs.count)
        for pair in pairs {
            let start = bytes.count
            try write(pair.key, to: &bytes, serialization: .deterministic, depth: depth)
            encoded.append((key: Array(bytes[start...]), value: pair.value))
            bytes.removeSubrange(start...)
        }
        encoded.sort { $0.key.lexicographicallyPrecedes($1.key) }
        var previous: [UInt8]?
        for pair in encoded {
            guard pair.key != previous else { throw .duplicateKey(at: bytes.count) }
            previous = pair.key
            bytes += pair.key
            try write(pair.value, to: &bytes, serialization: .deterministic, depth: depth)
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
