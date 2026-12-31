import Byte
import Coder
import Coder_Test_Support
import IETF_RFC_8949
import Testing

private typealias CBOR = IETF.RFC.`8949`

private enum Step: String, IETF.RFC.`8949`.Coded {
    case first
    case second = "the second"
}

private func bytes<T: IETF.RFC.`8949`.Coded>(_ value: T) throws -> [UInt8] { try T.write(value) }

private func read<T: IETF.RFC.`8949`.Coded>(_ bytes: [UInt8], as type: T.Type = T.self) throws -> T { try T.read(bytes.span) }

@Suite struct `IETF.RFC.8949.Coded Tests` {

    private func check<T: IETF.RFC.`8949`.Coded>(_ sample: Coder::Coder.Sample<T>) throws {
        for value in sample.values {
            let written = try bytes(value)
            #expect(sample.isSame(try read(written), value), "\(T.self): \(value)")
            #expect(try CBOR.encode(CBOR.decode(written)) == written, "\(T.self): \(value)")
        }
    }

    private func check<each T: IETF.RFC.`8949`.Coded>(_ samples: Coder::Coder.Samples<repeat each T>) throws {
        repeat try check(each samples.types)
    }

    @Test func `each type of the shared list reads back what it wrote, in the preferred form`() throws {
        try check(Coder::Coder.members)
        try check(Coder::Coder.Sample([Step.first, .second]))
        try check(Coder::Coder.Sample([[Step.first: [1], .second: []]]))
    }

    @Test func `an integer past sixty-four bits is a bignum, and a value outside its type is refused`() throws {
        #expect(try bytes(UInt64.max) == [0x1b] + [UInt8](repeating: 0xff, count: 8))
        #expect(try bytes(UInt128(UInt64.max) + 1) == [0xc2, 0x49, 1, 0, 0, 0, 0, 0, 0, 0, 0])
        #expect(try bytes(-Int128(UInt64.max) - 2) == [0xc3, 0x49, 1, 0, 0, 0, 0, 0, 0, 0, 0])
        #expect(try read([0xc2, 0x42, 0, 7], as: Int8.self) == 7)
        #expect(throws: CBOR.Error.mismatch(expected: "Int8", at: 0)) { try read([0x18, 0x80], as: Int8.self) }
        #expect(throws: CBOR.Error.mismatch(expected: "UInt", at: 0)) { try read([0x20], as: UInt.self) }
        #expect(throws: CBOR.Error.mismatch(expected: "UInt128", at: 0)) { try read([0xc2, 0x51, 1] + [UInt8](repeating: 0, count: 16), as: UInt128.self) }
        #expect(throws: CBOR.Error.mismatch(expected: "Int", at: 0)) { try read([0x61, 0x61], as: Int.self) }
    }

    @Test func `a floating-point number keeps its value or is refused`() throws {
        #expect(try bytes(1.5) == [0xf9, 0x3e, 0])
        #expect(try read([0xf9, 0x3e, 0], as: Float.self) == 1.5)
        #expect(try read([0x20], as: Double.self) == -1)
        #expect(try read(bytes(Double.nan), as: Float.self).isNaN)
        #expect(try read(bytes(-Double.infinity), as: Float.self) == -.infinity)
        #expect(throws: CBOR.Error.mismatch(expected: "Float", at: 0)) { try read(bytes(0.1), as: Float.self) }
        #expect(throws: CBOR.Error.mismatch(expected: "Double", at: 0)) { try read([0xf5], as: Double.self) }
        #if !((os(macOS) || targetEnvironment(macCatalyst)) && arch(x86_64))
            #expect(try read(bytes(Float16.greatestFiniteMagnitude), as: Float16.self) == .greatestFiniteMagnitude)
        #endif
    }

    @Test func `bytes are a byte string and small numbers an array`() throws {
        let content: [Byte] = [1, 2].map { Byte($0) }
        #expect(try bytes(content) == [0x42, 1, 2])
        #expect(try read([0x5f, 0x41, 1, 0x41, 2, 0xff]) == content)
        #expect(try bytes([1, 2] as [UInt8]) == [0x82, 1, 2])
    }

    @Test func `a value of the wrong count, order, case or key is refused at its place`() throws {
        #expect(throws: CBOR.Error.mismatch(expected: "an array of 3 elements", at: 0)) { try read([0x81, 1], as: InlineArray<3, Int>.self) }
        #expect(throws: CBOR.Error.mismatch(expected: "a lower bound not above the upper bound", at: 0)) { try read([0x82, 2, 1], as: Range<Int>.self) }
        #expect(throws: CBOR.Error.mismatch(expected: "Step", at: 0)) { try read([0x61, 0x61], as: Step.self) }
        #expect(throws: CBOR.Error.duplicateKey(at: 3)) { try read([0xa2, 1, 1, 1, 2], as: [Int: Int].self) }
        #expect(throws: CBOR.Error.mismatch(expected: "Bool", at: 0)) { try read([0], as: Bool.self) }
        #expect(throws: CBOR.Error.mismatch(expected: "map", at: 0)) { try read([0x80], as: [Int: Int].self) }
        #expect(throws: CBOR.Error.trailingBytes(at: 1)) { try read([1, 1], as: Int.self) }
    }

    @Test(arguments: [("12", 12), ("-3", -3), ("1.2e1", 12), ("007", nil), ("+5", nil), ("1.", nil), (".5", nil), ("1.5", nil), ("nan", nil), ("", nil)] as [(String, Int?)])
    func `text that holds a number gives the number`(text: String, value: Int?) throws {
        let read = try read(bytes(text), as: Coder::Coder.Text<Int>.self)
        #expect(read.text == text)
        #expect(read.value == value)
        #expect(try bytes(read) == bytes(text))
    }

    @Test func `text that holds text or a wide number gives it`() throws {
        #expect(try read(bytes("7"), as: Coder::Coder.Text<String>.self).value == "7")
        #expect(try read(bytes("0.25"), as: Coder::Coder.Text<Double>.self).value == 0.25)
        #expect(try read(bytes("\(UInt128.max)"), as: Coder::Coder.Text<UInt128>.self).value == .max)
        #expect(try read(bytes("1e999"), as: Coder::Coder.Text<Double>.self).value == nil)
    }

    @Test func `an item is passed over as the reader passes over it`() throws {
        let items: [[UInt8]] = [
            [0x9f, 1, 0x9f, 0xff, 0xff], [0xbf, 1, 0x80, 2, 0xa1, 3, 4, 0xff], [0xc1, 0x82, 1, 2], [0x7f, 0x61, 0x61, 0xff], [0x5f, 0xff],
            [0xf6], [0xfb, 0, 0, 0, 0, 0, 0, 0, 0], [0xa0], [0x80],
        ]
        for item in items {
            var stream = CBOR.Stream(item.span)
            try stream.skip()
            let isAtEnd = stream.isAtEnd
            #expect(isAtEnd, "\(item)")
        }
        let refused: [([UInt8], CBOR.Error)] = [
            ([0xff], .unexpectedIndefinite(at: 0)), ([0xbf, 1, 0xff], .unexpectedIndefinite(at: 2)), ([0x82, 1], .truncated(at: 2)),
            ([0xc1, 0xff], .unexpectedIndefinite(at: 1)), ([0x61, 0xff], .invalidUTF8(at: 0)), ([], .truncated(at: 0)),
            ([UInt8](repeating: 0x81, count: 65) + [1], .depth(at: 64)),
        ]
        for (item, error) in refused {
            #expect(throws: error, "\(item)") {
                var stream = CBOR.Stream(item.span)
                try stream.skip()
            }
        }
    }

    @Test func `nesting ends at the depth, reading and writing`() throws {
        let nested: [[Int]] = [[1]]
        let written = try bytes(nested)
        var stream = CBOR.Stream(written.span, depth: 1)
        #expect(throws: CBOR.Error.depth(at: 1)) { try [[Int]].parse(&stream) }
        var writer = CBOR.Writer(depth: 1)
        #expect(throws: CBOR.Error.depth(at: 1)) { try [[Int]].serialize(nested, into: &writer) }
    }
}
