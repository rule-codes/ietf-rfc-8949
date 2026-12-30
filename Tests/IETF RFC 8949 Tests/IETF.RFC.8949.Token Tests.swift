import IETF_RFC_8949
import Testing

@Suite
struct `IETF.RFC.8949.Token Tests` {

    private func written(_ token: IETF.RFC.`8949`.Token) -> [UInt8] {
        var bytes: [UInt8] = []
        IETF.RFC.`8949`.append(head: token, to: &bytes)
        return bytes
    }

    @Test
    func `an integer is written in the width asked for`() throws {
        #expect(written(.unsigned(try #require(IETF.RFC.`8949`.Argument(1, width: .immediate)))) == hex("01"))
        #expect(written(.unsigned(try #require(IETF.RFC.`8949`.Argument(1, width: .one)))) == hex("1801"))
        #expect(written(.unsigned(try #require(IETF.RFC.`8949`.Argument(1, width: .two)))) == hex("190001"))
        #expect(written(.unsigned(try #require(IETF.RFC.`8949`.Argument(1, width: .four)))) == hex("1a00000001"))
        #expect(written(.negative(try #require(IETF.RFC.`8949`.Argument(1, width: .eight)))) == hex("3b0000000000000001"))
    }

    @Test
    func `an argument takes the shortest width unless told, and none too narrow`() {
        let limits: [(UInt64, IETF.RFC.`8949`.Width, IETF.RFC.`8949`.Width)] = [
            (23, .immediate, .one), (0xff, .one, .two), (0xffff, .two, .four), (0xffff_ffff, .four, .eight),
        ]
        for (limit, width, next) in limits {
            #expect(IETF.RFC.`8949`.Argument(limit).width == width)
            #expect(IETF.RFC.`8949`.Argument(limit, width: width)?.value == limit)
            #expect(IETF.RFC.`8949`.Argument(limit + 1).width == next)
            #expect(IETF.RFC.`8949`.Argument(limit + 1, width: width) == nil)
        }
        #expect(IETF.RFC.`8949`.Argument(.max, width: .eight) == IETF.RFC.`8949`.Argument(.max))
    }

    @Test
    func `heads and strings are appended without a value`() throws {
        var bytes: [UInt8] = []
        IETF.RFC.`8949`.append(head: .array(.definite(.init(2))), to: &bytes)
        IETF.RFC.`8949`.append(head: .tag(.init(24)), to: &bytes)
        IETF.RFC.`8949`.append(bytes: [1, 2], to: &bytes)
        IETF.RFC.`8949`.append(head: .map(.definite(.init(1))), to: &bytes)
        IETF.RFC.`8949`.append(text: "\u{fc}", to: &bytes)
        IETF.RFC.`8949`.append(head: .simple(22), to: &bytes)
        #expect(bytes == hex("82d818420102a162c3bcf6"))
        #expect(try IETF.RFC.`8949`.decode(bytes) == [.tagged(24, .bytes([1, 2])), ["\u{fc}": .null]])
    }

    @Test
    func `an indefinite length item is written as its start, chunks and break`() throws {
        var bytes: [UInt8] = []
        IETF.RFC.`8949`.append(head: .array(.indefinite), to: &bytes)
        IETF.RFC.`8949`.append(head: .text(.indefinite), to: &bytes)
        IETF.RFC.`8949`.append(text: "strea", to: &bytes)
        IETF.RFC.`8949`.append(text: "ming", to: &bytes)
        IETF.RFC.`8949`.append(head: .break, to: &bytes)
        IETF.RFC.`8949`.append(head: .break, to: &bytes)
        #expect(bytes == hex("9f7f657374726561646d696e67ffff"))
        #expect(try IETF.RFC.`8949`.decode(bytes) == ["streaming"])
    }

    @Test
    func `a float keeps the width it is given`() {
        #expect(written(.half(.init(bitPattern: 0x3e00))) == hex("f93e00"))
        #expect(written(.single(1.5)) == hex("fa3fc00000"))
        #expect(written(.double(1.5)) == hex("fb3ff8000000000000"))
        #expect(IETF.RFC.`8949`.Token(shortest: 1.5) == .half(.init(bitPattern: 0x3e00)))
        #expect(IETF.RFC.`8949`.Token(shortest: 100_000) == .single(100_000))
        #expect(IETF.RFC.`8949`.Token(shortest: 1.1) == .double(1.1))
    }

    @Test
    func `a negative NaN that no half holds keeps its sign and payload as a single`() throws {
        let bytes = hex("faffc00001")
        let value = try IETF.RFC.`8949`.decode(bytes)
        #expect(try IETF.RFC.`8949`.encode(value) == bytes)
    }

    @Test
    func `every half that is a number is the same half after a double`() {
        for bits in UInt16.min ... .max {
            let half = IETF.RFC.`8949`.Half(bitPattern: bits)
            let number = Double(half)
            #expect(IETF.RFC.`8949`.Half(exactly: number) == (number.isNaN ? nil : half))
        }
    }

    @Test(arguments: IETF.RFC.`8949`.Test.appendixA)
    func `the first head of each Appendix A item is read alone as the reader reads it`(_ vector: IETF.RFC.`8949`.Test.Vector) throws {
        let bytes = hex(vector.hex)
        var reader = IETF.RFC.`8949`.Reader(bytes)
        let step = try reader.next()
        let end = Int(bitPattern: reader.position)
        #expect(try step == .token(IETF.RFC.`8949`.Token(initial: bytes[0], argument: bytes[1..<end])))
    }

    @Test
    func `a head alone refuses a wrong argument`() {
        let refused: [(UInt8, [UInt8], IETF.RFC.`8949`.Error)] = [
            (0x19, [1], .truncated(at: 2)),
            (0x00, [1], .trailingBytes(at: 1)),
            (0xf8, [31], .invalidSimple(31, at: 0)),
            (0x1c, [], .reservedAdditionalInformation(28, at: 0)),
            (0x1f, [], .unexpectedIndefinite(at: 0)),
        ]
        for (initial, argument, error) in refused {
            #expect(throws: error) { try IETF.RFC.`8949`.Token(initial: initial, argument: argument[...]) }
        }
    }

    @Test
    func `two tokens are equal when their bytes are`() {
        let tokens: Set<IETF.RFC.`8949`.Token> = [
            .single(.nan), .single(.nan), .double(0), .double(-0.0), .array(.indefinite), .array(.definite(.init(0))), .break, .simple(20), .unsigned(.init(20)),
        ]
        #expect(tokens.count == 8)
    }
}
