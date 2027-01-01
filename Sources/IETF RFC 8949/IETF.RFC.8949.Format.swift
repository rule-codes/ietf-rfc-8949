public import Cardinal
public import Coder

extension IETF.RFC.`8949` {

    public enum Format {}
}

extension IETF.RFC.`8949`.Format: Coder::Coder.Format {
    public typealias Input = IETF.RFC.`8949`.Stream
    public typealias Buffer = IETF.RFC.`8949`.Writer
    public typealias Failure = IETF.RFC.`8949`.Error
    public typealias Writing = Void

    @inlinable
    public static func reading(_ input: inout Input) throws(Failure) -> Reading { Reading(remaining: try input.open(.map)) }

    @inlinable
    public static func key(_ reading: inout Reading, from input: inout Input) throws(Failure) -> Key? {
        guard try input.more(&reading.remaining) else { return nil }
        return try key(from: &input)
    }

    public static func name(_ input: inout Input) throws(Failure) -> Key? {
        switch input.major {
        case 0, 1, 3: try key(from: &input)
        default: nil
        }
    }

    public static func key(from input: inout Input) throws(Failure) -> Key {
        switch input.major {
        case 3: return .text(try input.text())

        case 0, 1:
            let (initial, argument) = try input.head()
            guard let value = Int64(exactly: argument) else { return .other }
            return .integer(initial >> 5 == 0 ? value : ~value)

        default:
            try input.skip()
            return .other
        }
    }

    @inlinable
    public static func matches(_ key: borrowing Key, _ name: borrowing Coder::Coder.Name) -> Bool {
        switch copy key {
        case .text(let text): name.number == nil && text.utf8.elementsEqual(name.text.utf8)
        case .integer(let number): name.number == number
        case .other: false
        }
    }

    @inlinable
    public static func skip(_ input: inout Input) throws(Failure) { try input.skip() }

    public static func unknown(_ name: String, at input: borrowing Input) -> Failure { .unknownCase(name, at: input.offset) }

    public static func missing(_ name: borrowing Coder::Coder.Name, at input: borrowing Input) -> Failure { .missingKey(name.text, at: input.offset) }

    public static func repeated(_ name: borrowing Coder::Coder.Name, at input: borrowing Input) -> Failure? { .duplicateKey(at: input.offset) }

    @inlinable
    public static func failure(_ failure: Failure, under name: borrowing Coder::Coder.Name, at input: borrowing Input) -> Failure { failure }

    @inlinable
    public static var isCounted: Bool { true }

    @inlinable
    public static func writing(count: Cardinal, into buffer: inout Buffer) throws(Failure) { try buffer.open(.map, count: count) }

    @inlinable
    public static func write(_ name: borrowing Coder::Coder.Name, _ writing: inout Void, into buffer: inout Buffer) throws(Failure) {
        try write(name, into: &buffer)
    }

    @inlinable
    public static func write(_ name: borrowing Coder::Coder.Name, into buffer: inout Buffer) throws(Failure) {
        if let number = name.number { buffer.append(integer: number) } else { buffer.append(text: name.text) }
    }

    @inlinable
    public static func end(_ writing: consuming Void, into buffer: inout Buffer) throws(Failure) { buffer.close() }
}
