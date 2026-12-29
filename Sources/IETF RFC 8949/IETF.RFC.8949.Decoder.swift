public import Cardinal
public import Ordinal

extension IETF.RFC.`8949` {

    public struct Decoder: Sendable {

        public let bytes: [UInt8]

        public private(set) var position: Ordinal

        public let depth: Cardinal

        public init(_ bytes: [UInt8], position: Ordinal = .zero, depth: Cardinal = 64) {
            self.bytes = bytes
            self.position = position
            self.depth = depth
        }
    }
}

extension IETF.RFC.`8949`.Decoder {

    public var isAtEnd: Bool { Int(exactly: position) == bytes.count }
}

extension IETF.RFC.`8949` {

    public static func decode(_ bytes: [UInt8], depth: Cardinal = 64) throws(IETF.RFC.`8949`.Error) -> Value {
        var decoder = Decoder(bytes, depth: depth)
        let value = try decoder.decode()
        guard decoder.isAtEnd else { throw .trailingBytes(at: Int(bitPattern: decoder.position)) }
        return value
    }
}

extension IETF.RFC.`8949`.Decoder {

    public mutating func decode() throws(IETF.RFC.`8949`.Error) -> IETF.RFC.`8949`.Value {
        var reader = IETF.RFC.`8949`.Reader(bytes, from: UInt(bitPattern: Int(bitPattern: position)), depth: depth)
        var budget = reader.unread
        let value = try item(from: &reader, budget: &budget)
        position = reader.position
        return value
    }
}

extension IETF.RFC.`8949`.Decoder {

    private func token(from reader: inout IETF.RFC.`8949`.Reader) throws(IETF.RFC.`8949`.Error) -> IETF.RFC.`8949`.Token {
        guard case .token(let token) = try reader.next() else { throw .truncated(at: bytes.count) }
        return token
    }

    private func item(
        from reader: inout IETF.RFC.`8949`.Reader,
        budget: inout Int
    ) throws(IETF.RFC.`8949`.Error) -> IETF.RFC.`8949`.Value {
        let start = reader.offset
        return try item(try token(from: &reader), at: start, from: &reader, budget: &budget)
    }

    private func item(
        _ token: IETF.RFC.`8949`.Token,
        at start: Int,
        from reader: inout IETF.RFC.`8949`.Reader,
        budget: inout Int
    ) throws(IETF.RFC.`8949`.Error) -> IETF.RFC.`8949`.Value {
        switch token {
        case .unsigned(let argument): return .unsigned(argument.value)
        case .negative(let argument): return .negative(argument.value)
        case .bytes(let length): return .bytes(Array(try string(length, at: start, from: &reader)))

        case .text(let length):
            guard let text = String(validating: try string(length, at: start, from: &reader), as: UTF8.self) else {
                throw .invalidUTF8(at: start)
            }
            return .text(text)

        case .array(let length): return .array(try items(length, at: start, from: &reader, budget: &budget))
        case .map(let length): return .map(try pairs(length, at: start, from: &reader, budget: &budget))
        case .tag(let argument): return .tagged(argument.value, try item(from: &reader, budget: &budget))
        case .simple(20): return .bool(false)
        case .simple(21): return .bool(true)
        case .simple(22): return .null
        case .simple(23): return .undefined
        case .simple(let simple): return .simple(simple)
        case .half(let half): return .float(Double(half))
        case .single(let number): return .float(Double(widening: number))
        case .double(let number): return .float(number)
        case .break: throw .unexpectedIndefinite(at: start)
        }
    }

    private func count(
        _ argument: IETF.RFC.`8949`.Argument,
        of size: Int,
        at start: Int,
        in reader: borrowing IETF.RFC.`8949`.Reader
    ) throws(IETF.RFC.`8949`.Error) -> Int {
        guard let count = Int(exactly: argument.value) else { throw .length(at: start) }
        guard count <= reader.unread / size else { throw .truncated(at: bytes.count) }
        return count
    }

    private func string(
        _ length: IETF.RFC.`8949`.Length,
        at start: Int,
        from reader: inout IETF.RFC.`8949`.Reader
    ) throws(IETF.RFC.`8949`.Error) -> ArraySlice<UInt8> {
        guard case .indefinite = length else { return try content(length, at: start, from: &reader) }
        var joined: ArraySlice<UInt8> = []
        while true {
            let start = reader.offset
            switch try token(from: &reader) {
            case .bytes(let length), .text(let length): joined += try content(length, at: start, from: &reader)
            default: return joined
            }
        }
    }

    private func content(
        _ length: IETF.RFC.`8949`.Length,
        at start: Int,
        from reader: inout IETF.RFC.`8949`.Reader
    ) throws(IETF.RFC.`8949`.Error) -> ArraySlice<UInt8> {
        guard case .definite(let argument) = length, try count(argument, of: 1, at: start, in: reader) > 0,
            case .content(let content) = try reader.next()
        else { return [] }
        return content
    }

    private func items(
        _ length: IETF.RFC.`8949`.Length,
        at start: Int,
        from reader: inout IETF.RFC.`8949`.Reader,
        budget: inout Int
    ) throws(IETF.RFC.`8949`.Error) -> [IETF.RFC.`8949`.Value] {
        var items: [IETF.RFC.`8949`.Value] = []
        var remaining = Int.max
        if case .definite(let argument) = length {
            remaining = try count(argument, of: 1, at: start, in: reader)
            reserve(&items, for: remaining, budget: &budget)
        }
        while remaining > 0 {
            let start = reader.offset
            let token = try token(from: &reader)
            if case .break = token { break }
            items.append(try item(token, at: start, from: &reader, budget: &budget))
            remaining -= 1
        }
        return items
    }

    private func pairs(
        _ length: IETF.RFC.`8949`.Length,
        at start: Int,
        from reader: inout IETF.RFC.`8949`.Reader,
        budget: inout Int
    ) throws(IETF.RFC.`8949`.Error) -> [IETF.RFC.`8949`.Pair] {
        var pairs: [IETF.RFC.`8949`.Pair] = []
        var keys: Set<IETF.RFC.`8949`.Value> = []
        var remaining = Int.max
        if case .definite(let argument) = length {
            remaining = try count(argument, of: 2, at: start, in: reader)
            reserve(&pairs, for: remaining, budget: &budget)
        }
        while remaining > 0 {
            let start = reader.offset
            let token = try token(from: &reader)
            if case .break = token { break }
            let key = try item(token, at: start, from: &reader, budget: &budget)
            guard keys.insert(key).inserted else { throw .duplicateKey(at: start) }
            pairs.append(IETF.RFC.`8949`.Pair(key: key, value: try item(from: &reader, budget: &budget)))
            remaining -= 1
        }
        return pairs
    }

    private func reserve<Element>(_ elements: inout [Element], for count: Int, budget: inout Int) {
        let capacity = min(count, budget)
        budget -= capacity
        elements.reserveCapacity(capacity)
    }
}

extension IETF.RFC.`8949`.Decoder: Swift.Equatable {}
extension IETF.RFC.`8949`.Decoder: Swift.Hashable {}
