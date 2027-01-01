public import Cardinal
public import Coder

extension IETF.RFC.`8949` {

    @safe
    public struct Stream: ~Copyable, ~Escapable {

        let bytes: Span<UInt8>

        public private(set) var offset: Int

        var open: Int

        let depth: Int

        @_lifetime(copy bytes)
        public init(_ bytes: Span<UInt8>, depth: Cardinal = 64) {
            self.bytes = bytes
            self.offset = 0
            self.open = 0
            self.depth = Int(clamping: depth)
        }
    }
}

extension IETF.RFC.`8949`.Stream {

    public var isAtEnd: Bool { offset == bytes.count }

    public var major: UInt8? { offset < bytes.count ? bytes[offset] >> 5 : nil }

    public var isNull: Bool { offset < bytes.count && bytes[offset] == 0xf6 }

    var isBreak: Bool { offset < bytes.count && bytes[offset] == 0xff }

    @_lifetime(self: copy self)
    mutating func head() throws(IETF.RFC.`8949`.Error) -> (initial: UInt8, argument: UInt64) {
        let start = offset
        guard start < bytes.count else { throw .truncated(at: start) }
        let initial = bytes[start]
        let information = initial & 0x1f
        let width = Int(IETF.RFC.`8949`.Token.width(of: initial))
        guard bytes.count - start > width else { throw .truncated(at: bytes.count) }
        var argument = UInt64(information)
        if width > 0 {
            argument = 0
            for index in 1...width { argument = argument << 8 | UInt64(bytes[start + index]) }
            if initial == 0xf8, argument < 32 { throw .invalidSimple(UInt8(argument), at: start) }
        } else if information > 27 {
            guard information == 31 else { throw .reservedAdditionalInformation(Int(information), at: start) }
            if [0, 1, 6].contains(initial >> 5) { throw .unexpectedIndefinite(at: start) }
        }
        offset = start + 1 + width
        return (initial, argument)
    }

    @_lifetime(self: copy self)
    public mutating func token() throws(IETF.RFC.`8949`.Error) -> IETF.RFC.`8949`.Token {
        let (initial, argument) = try head()
        return IETF.RFC.`8949`.Token(initial: initial, argument: argument)
    }

    @_lifetime(self: copy self)
    mutating func content(major: UInt8, expected: String) throws(IETF.RFC.`8949`.Error) -> [UInt8] {
        let start = offset
        let (initial, argument) = try head()
        guard initial >> 5 == major else { throw .mismatch(expected: expected, at: start) }
        var content: [UInt8] = []
        guard initial & 0x1f == 31 else {
            try append(argument, to: &content, at: start)
            return content
        }
        while !isBreak {
            let start = offset
            let (chunk, length) = try head()
            guard chunk >> 5 == major, chunk & 0x1f != 31 else { throw .invalidChunk(at: start) }
            try append(length, to: &content, at: start)
        }
        offset += 1
        return content
    }

    @_lifetime(self: copy self)
    private mutating func append(_ length: UInt64, to content: inout [UInt8], at start: Int) throws(IETF.RFC.`8949`.Error) {
        let range = try self.range(length, at: start)
        content.reserveCapacity(content.count + range.count)
        for index in range { content.append(bytes[index]) }
        offset = range.upperBound
    }

    private func range(_ length: UInt64, at start: Int) throws(IETF.RFC.`8949`.Error) -> Range<Int> {
        guard let count = Int(exactly: length) else { throw .length(at: start) }
        guard count <= bytes.count - offset else { throw .truncated(at: bytes.count) }
        return offset..<(offset + count)
    }

    @_lifetime(self: copy self)
    public mutating func text() throws(IETF.RFC.`8949`.Error) -> String {
        let start = offset
        guard major == 3 else { throw .mismatch(expected: "text", at: start) }
        guard bytes[start] & 0x1f != 31 else {
            guard let text = String(validating: try content(major: 3, expected: "text"), as: UTF8.self) else { throw .invalidUTF8(at: start) }
            return text
        }
        let range = try self.range(try head().argument, at: start)
        offset = range.upperBound
        do {
            return String(copying: try UTF8Span(validating: bytes.extracting(range)))
        } catch {
            throw .invalidUTF8(at: start)
        }
    }

    @_lifetime(self: copy self)
    public mutating func textual<Value: Coder::Coder.Textual>() throws(IETF.RFC.`8949`.Error) -> Value {
        let start = offset
        let text = try text()
        do throws(Coder::Coder.Refusal) {
            return try Value(coded: text)
        } catch {
            throw .mismatch(expected: error.expected, at: start)
        }
    }

    @_lifetime(self: copy self)
    public mutating func pass(tag number: UInt64) throws(IETF.RFC.`8949`.Error) {
        guard major == 6 else { return }
        let start = offset
        guard try head().argument == number else { throw .mismatch(expected: "tag \(number)", at: start) }
    }

    @_lifetime(self: copy self)
    public mutating func bytestring() throws(IETF.RFC.`8949`.Error) -> [UInt8] { try content(major: 2, expected: "bytes") }

    @_lifetime(self: copy self)
    public mutating func open(_ container: IETF.RFC.`8949`.Container) throws(IETF.RFC.`8949`.Error) -> UInt64? {
        let start = offset
        guard major == (container == .map ? 5 : 4) else { throw .mismatch(expected: "\(container)", at: start) }
        guard open < depth else { throw .depth(at: start) }
        let (initial, argument) = try head()
        open += 1
        guard initial & 0x1f != 31 else { return nil }
        guard argument <= UInt64(bytes.count - offset) / (container == .map ? 2 : 1) else { throw .truncated(at: bytes.count) }
        return argument
    }

    @_lifetime(self: copy self)
    public mutating func more(_ remaining: inout UInt64?) throws(IETF.RFC.`8949`.Error) -> Bool {
        if let count = remaining {
            guard count > 0 else {
                open -= 1
                return false
            }
            remaining = count - 1
            return true
        }
        guard offset < bytes.count else { throw .truncated(at: offset) }
        guard isBreak else { return true }
        offset += 1
        open -= 1
        return false
    }

    @_lifetime(self: copy self)
    public mutating func skip() throws(IETF.RFC.`8949`.Error) {
        var frames = IETF.RFC.`8949`.Reader.Frames()
        repeat {
            let start = offset
            var opened: IETF.RFC.`8949`.Reader.Frame?
            switch major {
            case nil: throw .truncated(at: start)
            case 2: _ = try content(major: 2, expected: "bytes")
            case 3: _ = try text()

            case 4, 5, 6:
                guard open + Int(frames.count) < depth else { throw .depth(at: start) }
                opened = try frame()

            case _ where isBreak:
                guard frames.popLast()?.isBreakable == true else { throw .unexpectedIndefinite(at: start) }
                offset += 1

            default: _ = try head()
            }
            if let opened { frames.append(opened) } else { frames.endItem() }
        } while !frames.isEmpty
    }

    @_lifetime(self: copy self)
    private mutating func frame() throws(IETF.RFC.`8949`.Error) -> IETF.RFC.`8949`.Reader.Frame? {
        let (initial, argument) = try head()
        switch (initial >> 5, initial & 0x1f == 31) {
        case (4, true): return .indefiniteArray
        case (5, true): return .indefiniteMap(isAtValue: false)
        case (4, _): return argument == 0 ? nil : .array(remaining: argument)
        case (5, _): return argument == 0 ? nil : .map(remaining: argument, isAtValue: false)
        default: return .tag
        }
    }
}
