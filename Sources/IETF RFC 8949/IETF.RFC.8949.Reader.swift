public import Cardinal
public import Ordinal

extension IETF.RFC.`8949` {

    public struct Reader: Sendable {

        public let depth: Cardinal

        private var buffer: [UInt8]

        private var cursor: UInt

        private var dropped: UInt = 0

        private var frames = Frames()

        private var chunked: Token?

        private var content: UInt64 = 0

        public init(_ bytes: [UInt8] = [], depth: Cardinal = 64) {
            self.init(bytes, from: 0, depth: depth)
        }

        init(_ bytes: [UInt8], from start: UInt, depth: Cardinal) {
            self.buffer = bytes
            self.cursor = start
            self.depth = depth
        }
    }
}

extension IETF.RFC.`8949`.Reader {

    public var position: Ordinal { Ordinal(dropped &+ cursor) }

    public var isBetweenItems: Bool { frames.isEmpty && chunked == nil && content == 0 }

    public var isAtEnd: Bool { isBetweenItems && unread == 0 }

    var offset: Int { Int(bitPattern: dropped &+ cursor) }

    var unread: Int { rest.count }

    private var rest: ArraySlice<UInt8> { cursor < UInt(buffer.count) ? buffer[Int(cursor)...] : [] }
}

extension IETF.RFC.`8949`.Reader {

    public mutating func append(_ bytes: some Swift.Sequence<UInt8>) {
        let count = UInt(buffer.count)
        if cursor >= count {
            buffer.removeAll(keepingCapacity: true)
            drop()
        } else if cursor > count - cursor {
            buffer.removeFirst(Int(cursor))
            drop()
        }
        buffer.append(contentsOf: bytes)
    }

    public mutating func next() throws(IETF.RFC.`8949`.Error) -> Step {
        guard content == 0 else { return piece() }
        guard let (token, width) = try head() else { return .more }
        try enter(token)
        cursor &+= 1 &+ UInt(width)
        return .token(token)
    }
}

extension IETF.RFC.`8949`.Reader {

    private mutating func piece() -> Step {
        let rest = rest
        guard !rest.isEmpty else { return .more }
        let piece = content < UInt64(rest.count) ? rest.prefix(Int(content)) : rest
        cursor &+= UInt(piece.count)
        content = content > UInt64(piece.count) ? content - UInt64(piece.count) : 0
        if content == 0, chunked == nil { endItem() }
        return .content(piece)
    }

    private mutating func drop() {
        dropped &+= cursor
        cursor = 0
    }

    private func head() throws(IETF.RFC.`8949`.Error) -> (token: IETF.RFC.`8949`.Token, width: UInt8)? {
        guard cursor < UInt(buffer.count) else { return nil }
        let initial = buffer[Int(cursor)]
        let width = IETF.RFC.`8949`.Token.width(of: initial)
        guard width > 0 else { return (try IETF.RFC.`8949`.Token(initial: initial, argument: [], at: offset), 0) }
        let argument = rest.dropFirst().prefix(Int(width))
        guard argument.count == Int(width) else { return nil }
        return (try IETF.RFC.`8949`.Token(initial: initial, argument: argument, at: offset), width)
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
            _ = frames.popLast()
            endItem()
        }
    }

    private mutating func open(_ frame: Frame, isEmpty: Bool = false) throws(IETF.RFC.`8949`.Error) {
        guard frames.count < Int(clamping: depth) else { throw .depth(at: offset) }
        if isEmpty { endItem() } else { frames.append(frame) }
    }

    private mutating func endItem() {
        while let frame = frames.popLast() {
            if let next = frame.afterItem {
                frames.append(next)
                return
            }
        }
    }
}

extension IETF.RFC.`8949`.Reader: Swift.Equatable {}
extension IETF.RFC.`8949`.Reader: Swift.Hashable {}
