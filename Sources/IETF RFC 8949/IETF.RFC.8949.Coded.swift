extension IETF.RFC.`8949` {

    public protocol Coded: ~Copyable {
        static func parse(_ input: inout Stream) throws(IETF.RFC.`8949`.Error) -> Self

        static func serialize(_ output: borrowing Self, into buffer: inout Writer) throws(IETF.RFC.`8949`.Error)

        static func isNull(_ output: borrowing Self) -> Bool

        static var octet: Octet<Self>? { get }
    }
}

extension IETF.RFC.`8949`.Coded where Self: ~Copyable {

    @inlinable
    public static func isNull(_ output: borrowing Self) -> Bool { false }

    @inlinable
    public static var octet: IETF.RFC.`8949`.Octet<Self>? { nil }

    public static func read(_ bytes: Span<UInt8>) throws(IETF.RFC.`8949`.Error) -> Self {
        var input = IETF.RFC.`8949`.Stream(bytes)
        let value = try Self.parse(&input)
        guard input.isAtEnd else { throw .trailingBytes(at: input.offset) }
        return value
    }

    public static func write(_ output: borrowing Self) throws(IETF.RFC.`8949`.Error) -> [UInt8] {
        var buffer = IETF.RFC.`8949`.Writer()
        try Self.serialize(output, into: &buffer)
        return buffer.bytes
    }
}
