public import Coder

extension IETF.RFC.`8949`.Format {

    @frozen public struct Codec<Value: IETF.RFC.`8949`.Coded & ~Copyable> {
        public let nulls: Coder::Coder.Nulls

        @inlinable
        public init(nulls: Coder::Coder.Nulls = .written) { self.nulls = nulls }
    }
}

extension IETF.RFC.`8949`.Format.Codec: Coder::Coding where Value: ~Copyable {
    public typealias Input = IETF.RFC.`8949`.Stream
    public typealias Output = Value
    public typealias Buffer = IETF.RFC.`8949`.Writer
    public typealias Failure = IETF.RFC.`8949`.Error

    @inlinable
    public func omits(_ output: borrowing Value) -> Bool { nulls == .omitted && Value.isNull(output) }

    @inlinable
    public func parse(_ input: inout Input) throws(Failure) -> Value { try Value.parse(&input) }

    @inlinable
    public func serialize(_ output: borrowing Value, into buffer: inout Buffer) throws(Failure) { try Value.serialize(output, into: &buffer) }
}
