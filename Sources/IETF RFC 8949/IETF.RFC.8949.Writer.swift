public import Cardinal

extension IETF.RFC.`8949` {

    public struct Writer: Sendable {

        public internal(set) var bytes: [UInt8] = []

        var open = 0

        let depth: Int

        public init(depth: Cardinal = 64) { self.depth = Int(clamping: depth) }
    }
}

extension IETF.RFC.`8949`.Writer {

    public mutating func append(_ token: IETF.RFC.`8949`.Token) { IETF.RFC.`8949`.append(head: token, to: &bytes) }

    public mutating func append(text: String) { IETF.RFC.`8949`.append(text: text, to: &bytes) }

    public mutating func append(bytes content: some Swift.Collection<UInt8>) { IETF.RFC.`8949`.append(bytes: content, to: &bytes) }

    public mutating func open(_ container: IETF.RFC.`8949`.Container, count: Cardinal) throws(IETF.RFC.`8949`.Error) {
        guard open < depth else { throw .depth(at: bytes.count) }
        open += 1
        let length = IETF.RFC.`8949`.Length.definite(IETF.RFC.`8949`.Argument(UInt64(clamping: Int(clamping: count))))
        append(container == .map ? .map(length) : .array(length))
    }

    public mutating func close() { open -= 1 }

    public mutating func append(integer value: Int64) {
        append(value >= 0 ? .unsigned(.init(UInt64(value))) : .negative(.init(UInt64(bitPattern: ~value))))
    }
}
