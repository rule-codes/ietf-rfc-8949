public import Cardinal
public import Ordinal

extension IETF.RFC.`8949` {

    public struct Reader: Sendable {

        public let depth: Cardinal

        private var buffer: [UInt8]

        private var cursor: Int

        private var dropped = 0

        private var frames: [Frame] = []

        private var chunked: Token?

        private var content: UInt64 = 0

        public init(_ bytes: [UInt8] = [], depth: Cardinal = 64) {
            self.init(bytes, cursor: 0, depth: depth)
        }

        init(_ bytes: [UInt8], cursor: Int, depth: Cardinal) {
            self.buffer = bytes
            self.cursor = cursor
            self.depth = depth
        }
    }
}

extension IETF.RFC.`8949`.Reader {

    public var position: Ordinal { Ordinal(UInt(offset)) }

    public var isBetweenItems: Bool { frames.isEmpty && chunked == nil && content == 0 }

    public var isAtEnd: Bool { isBetweenItems && unread == 0 }

    var offset: Int { dropped + cursor }

    var unread: Int { buffer.count - cursor }
}

extension IETF.RFC.`8949`.Reader {

    public mutating func append(_ bytes: some Swift.Sequence<UInt8>) {
        if cursor > unread {
            buffer.removeFirst(cursor)
            dropped += cursor
            cursor = 0
        }
        buffer.append(contentsOf: bytes)
    }

    public mutating func next() throws(IETF.RFC.`8949`.Error) -> Step {
        guard content == 0 else { return piece() }
        guard let (token, end) = try head() else { return .more }
        try enter(token)
        cursor = end
        return .token(token)
    }
}

extension IETF.RFC.`8949`.Reader {

    private mutating func piece() -> Step {
        guard unread > 0 else { return .more }
        let count = Int(min(UInt64(unread), content))
        let piece = buffer[cursor..<cursor + count]
        cursor += count
        content -= UInt64(count)
        if content == 0, chunked == nil { endItem() }
        return .content(piece)
    }

    private func head() throws(IETF.RFC.`8949`.Error) -> (token: IETF.RFC.`8949`.Token, end: Int)? {
        guard unread > 0 else { return nil }
        let initial = buffer[cursor]
        let information = initial & 0x1f
        var end = cursor + 1
        var argument = UInt64(information)
        switch information {
        case 0..<24:
            break

        case 24...27:
            let count = 1 << Int(information - 24)
            guard buffer.count - end >= count else { return nil }
            argument = 0
            for byte in buffer[end..<end + count] {
                argument = argument << 8 | UInt64(byte)
            }
            end += count
            if initial == 0xf8, argument < 32 { throw .invalidSimple(UInt8(argument), at: offset) }

        case 28...30:
            throw .reservedAdditionalInformation(Int(information), at: offset)

        default:
            if [0, 1, 6].contains(initial >> 5) { throw .unexpectedIndefinite(at: offset) }
        }
        return (IETF.RFC.`8949`.Token(initial: initial, argument: argument), end)
    }

    private mutating func enter(_ token: IETF.RFC.`8949`.Token) throws(IETF.RFC.`8949`.Error) {
        if let chunked {
            switch (chunked, token) {
            case (_, .break):
                self.chunked = nil
                endItem()

            case (.bytes, .bytes(.definite(let length))), (.text, .text(.definite(let length))):
                content = length.value

            default:
                throw .invalidChunk(at: offset)
            }
            return
        }
        switch token {
        case .unsigned, .negative, .simple, .half, .single, .double:
            endItem()

        case .bytes(.definite(let length)), .text(.definite(let length)):
            content = length.value
            if content == 0 { endItem() }

        case .bytes(.indefinite), .text(.indefinite):
            chunked = token

        case .array(.definite(let count)):
            try open(.array(remaining: count.value), isEmpty: count.value == 0)

        case .array(.indefinite):
            try open(.indefiniteArray)

        case .map(.definite(let count)):
            try open(.map(remaining: count.value, isAtValue: false), isEmpty: count.value == 0)

        case .map(.indefinite):
            try open(.indefiniteMap(isAtValue: false))

        case .tag:
            try open(.tag)

        case .break:
            guard frames.last?.isBreakable == true else { throw .unexpectedIndefinite(at: offset) }
            frames.removeLast()
            endItem()
        }
    }

    private mutating func open(_ frame: Frame, isEmpty: Bool = false) throws(IETF.RFC.`8949`.Error) {
        guard frames.count < Int(clamping: depth) else { throw .depth(at: offset) }
        if isEmpty { endItem() } else { frames.append(frame) }
    }

    private mutating func endItem() {
        while let index = frames.indices.last {
            if let next = frames[index].afterItem {
                frames[index] = next
                return
            }
            frames.removeLast()
        }
    }
}

extension IETF.RFC.`8949`.Reader: Swift.Equatable {}
extension IETF.RFC.`8949`.Reader: Swift.Hashable {}
