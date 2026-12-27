extension IETF.RFC.`8949` {

    public enum Value: Sendable {

        case unsigned(UInt64)

        case negative(UInt64)

        case bytes([UInt8])

        case text(String)

        case array([Value])

        case map([Pair])

        indirect case tagged(UInt64, Value)

        case bool(Bool)

        case null

        case undefined

        case simple(UInt8)

        case float(Double)
    }
}

extension IETF.RFC.`8949`.Value {

    public init(_ value: Int64) {
        self = value >= 0 ? .unsigned(UInt64(value)) : .negative(UInt64(-(value + 1)))
    }

    public var integer: Int64? {
        switch self {
        case .unsigned(let n): n <= UInt64(Int64.max) ? Int64(n) : nil
        case .negative(let n): n <= UInt64(Int64.max) ? -1 - Int64(n) : nil
        default: nil
        }
    }

    public var bytes: [UInt8]? {
        guard case .bytes(let bytes) = self else { return nil }
        return bytes
    }

    public var text: String? {
        guard case .text(let text) = self else { return nil }
        return text
    }

    public var array: [IETF.RFC.`8949`.Value]? {
        guard case .array(let items) = self else { return nil }
        return items
    }

    public var map: [IETF.RFC.`8949`.Pair]? {
        guard case .map(let pairs) = self else { return nil }
        return pairs
    }

    public subscript(key: IETF.RFC.`8949`.Value) -> IETF.RFC.`8949`.Value? {
        map?.first { $0.key == key }?.value
    }
}

extension IETF.RFC.`8949`.Value: Equatable {

    public static func == (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case (.unsigned(let a), .unsigned(let b)): a == b
        case (.negative(let a), .negative(let b)): a == b
        case (.bytes(let a), .bytes(let b)): a == b
        case (.text(let a), .text(let b)): a == b && a.utf8.elementsEqual(b.utf8)
        case (.array(let a), .array(let b)): a == b
        case (.map(let a), .map(let b)): a == b
        case (.tagged(let t, let a), .tagged(let u, let b)): t == u && a == b
        case (.bool(let a), .bool(let b)): a == b
        case (.null, .null), (.undefined, .undefined): true
        case (.simple(let a), .simple(let b)): a == b
        case (.float(let a), .float(let b)): a.bitPattern == b.bitPattern
        default: false
        }
    }
}

extension IETF.RFC.`8949`.Value: Hashable {

    public func hash(into hasher: inout Hasher) {
        switch self {
        case .unsigned(let n):
            hasher.combine(0)
            hasher.combine(n)

        case .negative(let n):
            hasher.combine(1)
            hasher.combine(n)

        case .bytes(let b):
            hasher.combine(2)
            hasher.combine(b)

        case .text(let t):
            hasher.combine(3)
            let bytes = t.utf8Span.span
            hasher.combine(bytes.count)
            bytes.withUnsafeBufferPointer { utf8 in
                unsafe hasher.combine(bytes: UnsafeRawBufferPointer(utf8))
            }

        case .array(let items):
            hasher.combine(4)
            hasher.combine(items)

        case .map(let pairs):
            hasher.combine(5)
            hasher.combine(pairs)

        case .tagged(let tag, let item):
            hasher.combine(6)
            hasher.combine(tag)
            hasher.combine(item)

        case .bool(let b):
            hasher.combine(7)
            hasher.combine(b)

        case .null: hasher.combine(8)
        case .undefined: hasher.combine(9)

        case .simple(let s):
            hasher.combine(10)
            hasher.combine(s)

        case .float(let f):
            hasher.combine(11)
            hasher.combine(f.bitPattern)
        }
    }
}

extension IETF.RFC.`8949`.Value: ExpressibleByIntegerLiteral {
    public init(integerLiteral value: Int64) { self.init(value) }
}

extension IETF.RFC.`8949`.Value: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) { self = .text(value) }
}

extension IETF.RFC.`8949`.Value: ExpressibleByBooleanLiteral {
    public init(booleanLiteral value: Bool) { self = .bool(value) }
}

extension IETF.RFC.`8949`.Value: ExpressibleByFloatLiteral {
    public init(floatLiteral value: Double) { self = .float(value) }
}

extension IETF.RFC.`8949`.Value: ExpressibleByArrayLiteral {
    public init(arrayLiteral elements: IETF.RFC.`8949`.Value...) { self = .array(elements) }
}

extension IETF.RFC.`8949`.Value: ExpressibleByDictionaryLiteral {
    public init(dictionaryLiteral elements: (IETF.RFC.`8949`.Value, IETF.RFC.`8949`.Value)...) {
        self = .map(elements.map { IETF.RFC.`8949`.Pair(key: $0.0, value: $0.1) })
    }
}
