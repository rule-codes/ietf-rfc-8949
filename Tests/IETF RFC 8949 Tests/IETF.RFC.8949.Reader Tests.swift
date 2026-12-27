import IETF_RFC_8949
import Testing

enum Reading {

    static func steps(_ bytes: [UInt8], by size: Int) throws(IETF.RFC.`8949`.Error) -> (steps: [IETF.RFC.`8949`.Reader.Step], isAtEnd: Bool) {
        var reader = IETF.RFC.`8949`.Reader()
        var steps: [IETF.RFC.`8949`.Reader.Step] = []
        for start in stride(from: 0, to: bytes.count, by: size) {
            reader.append(bytes[start..<min(start + size, bytes.count)])
            while true {
                let step = try reader.next()
                if step == .more { break }
                if case .content(let piece) = step, case .content(let before)? = steps.last {
                    steps[steps.endIndex - 1] = .content(before + piece)
                } else {
                    steps.append(step)
                }
            }
        }
        return (steps, reader.isAtEnd)
    }

    static let unfinished = [
        "18", "19", "1a", "1b", "1901", "1a0102", "1b01020304050607", "38", "58", "78", "98", "9a01ff00", "b8", "d8", "f8", "f900", "fa0000", "fb000000",
        "41", "61", "5affffffff00", "5bffffffffffffffff010203", "7affffffff00", "7b7fffffffffffffff010203",
        "81", "818181818181818181", "8200", "a1", "a20102", "a100", "a2000000",
        "c0",
        "5f4100", "7f6100",
        "9f", "9f0102", "bf", "bf01020102", "819f", "9f8000", "9f9f9f9f9fffffffff", "9f819f819f9fffffff",
    ]

    static let malformed: [(String, IETF.RFC.`8949`.Error)] = [
        ("1c", .reservedAdditionalInformation(28, at: 0)), ("1d", .reservedAdditionalInformation(29, at: 0)), ("1e", .reservedAdditionalInformation(30, at: 0)),
        ("3c", .reservedAdditionalInformation(28, at: 0)), ("3d", .reservedAdditionalInformation(29, at: 0)), ("3e", .reservedAdditionalInformation(30, at: 0)),
        ("5c", .reservedAdditionalInformation(28, at: 0)), ("5d", .reservedAdditionalInformation(29, at: 0)), ("5e", .reservedAdditionalInformation(30, at: 0)),
        ("7c", .reservedAdditionalInformation(28, at: 0)), ("7d", .reservedAdditionalInformation(29, at: 0)), ("7e", .reservedAdditionalInformation(30, at: 0)),
        ("9c", .reservedAdditionalInformation(28, at: 0)), ("9d", .reservedAdditionalInformation(29, at: 0)), ("9e", .reservedAdditionalInformation(30, at: 0)),
        ("bc", .reservedAdditionalInformation(28, at: 0)), ("bd", .reservedAdditionalInformation(29, at: 0)), ("be", .reservedAdditionalInformation(30, at: 0)),
        ("dc", .reservedAdditionalInformation(28, at: 0)), ("dd", .reservedAdditionalInformation(29, at: 0)), ("de", .reservedAdditionalInformation(30, at: 0)),
        ("fc", .reservedAdditionalInformation(28, at: 0)), ("fd", .reservedAdditionalInformation(29, at: 0)), ("fe", .reservedAdditionalInformation(30, at: 0)),
        ("f800", .invalidSimple(0, at: 0)), ("f801", .invalidSimple(1, at: 0)), ("f818", .invalidSimple(24, at: 0)), ("f81f", .invalidSimple(31, at: 0)),
        ("5f00ff", .invalidChunk(at: 1)), ("5f21ff", .invalidChunk(at: 1)), ("5f6100ff", .invalidChunk(at: 1)), ("5f80ff", .invalidChunk(at: 1)),
        ("5fa0ff", .invalidChunk(at: 1)), ("5fc000ff", .invalidChunk(at: 1)), ("5fe0ff", .invalidChunk(at: 1)), ("7f4100ff", .invalidChunk(at: 1)),
        ("5f5f4100ffff", .invalidChunk(at: 1)), ("7f7f6100ffff", .invalidChunk(at: 1)),
        ("ff", .unexpectedIndefinite(at: 0)), ("81ff", .unexpectedIndefinite(at: 1)), ("8200ff", .unexpectedIndefinite(at: 2)), ("a1ff", .unexpectedIndefinite(at: 1)),
        ("a1ff00", .unexpectedIndefinite(at: 1)), ("a100ff", .unexpectedIndefinite(at: 2)), ("a20000ff", .unexpectedIndefinite(at: 3)), ("9f81ff", .unexpectedIndefinite(at: 2)),
        ("9f829f819f9fffffffff", .unexpectedIndefinite(at: 9)),
        ("bf00ff", .unexpectedIndefinite(at: 2)), ("bf000000ff", .unexpectedIndefinite(at: 4)),
        ("1f", .unexpectedIndefinite(at: 0)), ("3f", .unexpectedIndefinite(at: 0)), ("df", .unexpectedIndefinite(at: 0)),
    ]
}

@Suite
struct `IETF.RFC.8949.Reader Tests` {

    @Test(arguments: IETF.RFC.`8949`.Test.appendixA)
    func `Appendix A is read in any pieces and written back to the same bytes`(_ vector: IETF.RFC.`8949`.Test.Vector) throws {
        let bytes = hex(vector.hex)
        let whole = try Reading.steps(bytes, by: bytes.count)
        #expect(whole.isAtEnd)
        for size in 1..<max(bytes.count, 2) {
            let pieces = try Reading.steps(bytes, by: size)
            #expect(pieces.isAtEnd)
            #expect(pieces.steps == whole.steps)
        }
        var written: [UInt8] = []
        for step in whole.steps {
            switch step {
            case .token(let token): IETF.RFC.`8949`.append(head: token, to: &written)
            case .content(let content): written += content
            case .more: Issue.record("more bytes are needed inside an item")
            }
        }
        #expect(written == bytes)
    }

    @Test(arguments: Reading.unfinished)
    func `input of Appendix F that ends too early needs more bytes`(_ input: String) throws {
        let bytes = hex(input)
        #expect(try !Reading.steps(bytes, by: 1).isAtEnd)
        #expect(try !Reading.steps(bytes, by: bytes.count).isAtEnd)
        #expect(throws: IETF.RFC.`8949`.Error.self) { try IETF.RFC.`8949`.decode(bytes) }
    }

    @Test(arguments: Reading.malformed)
    func `input of Appendix F that no byte can repair is refused`(_ input: String, _ error: IETF.RFC.`8949`.Error) {
        let bytes = hex(input)
        #expect(throws: error) { try Reading.steps(bytes, by: 1) }
        #expect(throws: error) { try Reading.steps(bytes, by: bytes.count) }
        #expect(throws: IETF.RFC.`8949`.Error.self) { try IETF.RFC.`8949`.decode(bytes) }
    }

    @Test
    func `each kind of item is its own token`() throws {
        let bytes = hex("1817" + "3900ff" + "d81802" + "f4" + "f8ff" + "f93c00" + "fa3f800000" + "fb3ff0000000000000")
        let one = IETF.RFC.`8949`.Argument(23, width: .one)
        let two = IETF.RFC.`8949`.Argument(255, width: .two)
        let steps = try Reading.steps(bytes, by: 1).steps
        #expect(
            steps == [
                .token(.unsigned(try #require(one))), .token(.negative(try #require(two))),
                .token(.tag(.init(24))), .token(.unsigned(.init(2))),
                .token(.simple(20)), .token(.simple(255)),
                .token(.half(.init(bitPattern: 0x3c00))), .token(.single(1)), .token(.double(1)),
            ]
        )
    }

    @Test
    func `an indefinite length item gives its start, its chunks and its break`() throws {
        let steps = try Reading.steps(hex("bf615f5f42010240ffff"), by: 3).steps
        #expect(
            steps == [
                .token(.map(.indefinite)), .token(.text(.definite(.init(1)))), .content([0x5f]),
                .token(.bytes(.indefinite)), .token(.bytes(.definite(.init(2)))), .content([1, 2]), .token(.bytes(.definite(.init(0)))), .token(.break),
                .token(.break),
            ]
        )
    }

    @Test
    func `content is given as it comes, before its string is whole`() throws {
        var reader = IETF.RFC.`8949`.Reader(hex("5bffffffffffffffff"))
        #expect(try reader.next() == .token(.bytes(.definite(.init(.max)))))
        #expect(try reader.next() == .more)
        for byte: UInt8 in 0..<100 {
            reader.append([byte, byte])
            #expect(try reader.next() == .content([byte, byte]))
            #expect(try reader.next() == .more)
        }
        #expect(reader.position == 209)
        #expect(!reader.isBetweenItems)
    }

    @Test(arguments: 1...12)
    func `bytes appended before the last are read come after them, and positions go on`(_ size: Int) throws {
        let bytes = (0..<40).map { UInt8($0 % 24) }
        var reader = IETF.RFC.`8949`.Reader()
        var read: [IETF.RFC.`8949`.Reader.Step] = []
        for start in stride(from: 0, to: bytes.count, by: size) {
            reader.append(bytes[start..<min(start + size, bytes.count)])
            for _ in 0..<max(size - 1, 1) {
                let step = try reader.next()
                if step != .more { read.append(step) }
            }
            #expect(reader.position == Ordinal(UInt(read.count)))
        }
        while !reader.isAtEnd { read.append(try reader.next()) }
        #expect(read == bytes.map { .token(.unsigned(.init(UInt64($0)))) })
        #expect(reader.position == 40)
    }

    @Test
    func `the reader knows where one item ends and the next begins`() throws {
        var reader = IETF.RFC.`8949`.Reader(hex("820102" + "19"))
        _ = try reader.next()
        #expect(!reader.isBetweenItems)
        _ = try reader.next()
        _ = try reader.next()
        #expect(reader.isBetweenItems)
        #expect(!reader.isAtEnd)
        #expect(try reader.next() == .more)
        #expect(reader.position == 3)
        reader.append([0, 1])
        #expect(try reader.next() == .token(.unsigned(try #require(IETF.RFC.`8949`.Argument(1, width: .two)))))
        #expect(reader.isAtEnd)
        #expect(reader.position == 6)
    }

    @Test
    func `a refused byte stays refused and unread`() throws {
        var reader = IETF.RFC.`8949`.Reader(hex("00ff"))
        _ = try reader.next()
        for _ in 0..<2 {
            #expect(throws: IETF.RFC.`8949`.Error.unexpectedIndefinite(at: 1)) { try reader.next() }
            #expect(reader.position == 1)
        }
    }

    @Test
    func `items nested deeper than the depth are refused`() throws {
        for head: UInt8 in [0x81, 0x9f, 0xa1, 0xbf, 0xc1] {
            var reader = IETF.RFC.`8949`.Reader([head, head, head], depth: 2)
            _ = try reader.next()
            _ = try reader.next()
            #expect(throws: IETF.RFC.`8949`.Error.depth(at: 2)) { try reader.next() }
        }
    }

    @Test
    func `items nested nine deep end where they close and leave the reader between items`() throws {
        let bytes: [UInt8] = [0x82, 0x81, 0x9f, 0xa1, 0x00, 0x81, 0x81, 0xc1, 0x81, 0x81, 0x00, 0xff, 0x00]
        var reader = IETF.RFC.`8949`.Reader(bytes)
        var same = IETF.RFC.`8949`.Reader(bytes)
        for _ in 0..<10 {
            _ = try reader.next()
            _ = try same.next()
        }
        #expect(reader == same)
        #expect(reader.hashValue == same.hashValue)
        #expect(!reader.isBetweenItems)
        _ = try reader.next()
        #expect(reader != same)
        _ = try reader.next()
        #expect(!reader.isAtEnd)
        _ = try reader.next()
        #expect(reader.isAtEnd)
    }

    @Test
    func `readers at the same place with the same bytes to come are equal, whatever they read before`() throws {
        func reader(after bytes: [UInt8]) throws -> IETF.RFC.`8949`.Reader {
            var reader = IETF.RFC.`8949`.Reader(bytes)
            while !reader.isAtEnd { _ = try reader.next() }
            reader.append([0x81, 0x00])
            _ = try reader.next()
            return reader
        }
        let one = try reader(after: [0x82, 0x81, 0x01, 0x02])
        let other = try reader(after: [0xc1, 0xc1, 0xc1, 0x03])
        #expect(one == other)
        #expect(one.hashValue == other.hashValue)
        #expect(try one != reader(after: [0x00]))
    }

    @Test
    func `readers at the same place inside different items are not equal`() throws {
        func reader(inside heads: [UInt8]) throws -> IETF.RFC.`8949`.Reader {
            var reader = IETF.RFC.`8949`.Reader(heads)
            while try reader.next() != .more {}
            reader.append([0x00])
            return reader
        }
        let nested = try reader(inside: [0x81, 0x81])
        #expect(try nested == reader(inside: [0x81, 0x81]))
        #expect(try nested != reader(inside: [0x81, 0x82]))
        #expect(try nested != reader(inside: [0x00, 0x81]))
        let deep = try reader(inside: [0x81, 0x81, 0x81, 0x81, 0x81])
        #expect(try deep != reader(inside: [0x81, 0x81, 0x81, 0x81, 0x82]))
    }
}
