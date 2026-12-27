import IETF_RFC_8949
import IETF_RFC_8949_Standard_Library_Integration
import Testing

@Suite struct `IETF.RFC.8949.Value.Scalar Tests` {

    private typealias CBOR = IETF.RFC.`8949`

    @Test
    func `bytes are a byte string in every collection of bytes`() throws {
        let bytes: [UInt8] = [0x43, 0x01, 0x02, 0x03]
        #expect(try CBOR.encode([1, 2, 3] as [UInt8]) == bytes)
        #expect(try CBOR.encode([1, 2, 3] as ContiguousArray<UInt8>) == bytes)
        #expect(try CBOR.decode([UInt8].self, from: bytes) == [1, 2, 3])
        #expect(try CBOR.encode([] as [UInt8]) == [0x40])
        #expect(try CBOR.encode([] as [Int]) == [0x80])
        #expect(try CBOR.encode([1, 2] as [Int8]) == [0x82, 0x01, 0x02])
    }

    @Test
    func `an array of numbers is not read as bytes`() {
        #expect(throws: DecodingError.self) { try CBOR.decode([UInt8].self, from: [0x82, 0x01, 0x02]) }
    }

    @Test(
        arguments: [
            (0, [0x00]), (-1, [0x20]), (1000, [0x19, 0x03, 0xe8]),
            (Int128(UInt64.max), [0x1b, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff]),
            (-1 - Int128(UInt64.max), [0x3b, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff]),
            (Int128(UInt64.max) + 1, [0xc2, 0x49, 0x01, 0, 0, 0, 0, 0, 0, 0, 0]),
            (-2 - Int128(UInt64.max), [0xc3, 0x49, 0x01, 0, 0, 0, 0, 0, 0, 0, 0]),
        ] as [(Int128, [UInt8])]
    )
    func `integers are the examples of Appendix A in both directions`(number: Int128, bytes: [UInt8]) throws {
        #expect(try CBOR.encode(number) == bytes)
        #expect(try CBOR.decode(Int128.self, from: bytes) == number)
        #expect(try CBOR.decode([Int128].self, from: CBOR.encode([number])) == [number])
        #expect(try CBOR.decode([String: Int128].self, from: CBOR.encode(["n": number])) == ["n": number])
    }

    @Test
    func `a number beyond 64 bits is written in as many bytes as it needs`() throws {
        for bits in 65...128 {
            let least = UInt128(1) << (bits - 1)
            for number in [least, least | (least - 1)] {
                let count = (bits + 7) / 8
                let digits = (0..<count).reversed().map { UInt8(truncatingIfNeeded: number >> (8 * $0)) }
                #expect(try CBOR.encode(number) == [0xc2, 0x40 | UInt8(count)] + digits)
                #expect(try CBOR.decode(UInt128.self, from: CBOR.encode(number)) == number)
            }
        }
    }

    @Test
    func `the ends of every integer type come back`() throws {
        func check<T: FixedWidthInteger & Codable>(_ type: T.Type) throws {
            for number in [T.min, T.max] {
                #expect(try CBOR.decode(type, from: CBOR.encode(number)) == number)
                #expect(try CBOR.decode([T?].self, from: CBOR.encode([number, nil])) == [number, nil])
                #expect(try CBOR.decode([String: T].self, from: CBOR.encode(["n": number])) == ["n": number])
            }
        }
        try check(Int.self)
        try check(Int8.self)
        try check(Int16.self)
        try check(Int32.self)
        try check(Int64.self)
        try check(Int128.self)
        try check(UInt.self)
        try check(UInt8.self)
        try check(UInt16.self)
        try check(UInt32.self)
        try check(UInt64.self)
        try check(UInt128.self)
    }

    @Test
    func `a number that does not fit is refused`() {
        #expect(throws: DecodingError.self) { try CBOR.decode(UInt8.self, from: [0x19, 0x01, 0x00]) }
        #expect(throws: DecodingError.self) { try CBOR.decode(UInt.self, from: [0x20]) }
        #expect(throws: DecodingError.self) { try CBOR.decode(Int.self, from: [0xf9, 0x3c, 0x00]) }
        #expect(throws: DecodingError.self) {
            try CBOR.decode(UInt128.self, from: [0xc2, 0x51, 0x01] + [UInt8](repeating: 0, count: 16))
        }
        #expect(throws: DecodingError.self) {
            try CBOR.decode(Int128.self, from: [0xc3, 0x50, 0x80] + [UInt8](repeating: 0, count: 15))
        }
    }

    @Test
    func `floats take the shortest form that loses nothing`() throws {
        #expect(try CBOR.encode(1.5) == [0xf9, 0x3e, 0x00])
        #expect(try CBOR.encode(100_000.0) == [0xfa, 0x47, 0xc3, 0x50, 0x00])
        #expect(try CBOR.encode(1.1) == [0xfb, 0x3f, 0xf1, 0x99, 0x99, 0x99, 0x99, 0x99, 0x9a])
        for number in [0, -0.0, 0.1, .pi, .infinity, -.infinity, .leastNonzeroMagnitude, .greatestFiniteMagnitude] as [Double] {
            #expect(try CBOR.decode(Double.self, from: CBOR.encode(number)).bitPattern == number.bitPattern)
        }
        for number in [-0.0, 0.1, .infinity, .leastNonzeroMagnitude, .greatestFiniteMagnitude] as [Float] {
            #expect(try CBOR.decode(Float.self, from: CBOR.encode(number)).bitPattern == number.bitPattern)
        }
        #expect(try CBOR.decode(Double.self, from: CBOR.encode(Double.nan)).isNaN)
        #expect(try CBOR.decode(Float.self, from: CBOR.encode(Float.nan)).isNaN)
    }

    @Test
    func `a float is read from a number only when it holds it exactly`() throws {
        #expect(try CBOR.decode(Double.self, from: [0x01]) == 1)
        #expect(try CBOR.decode(Double.self, from: [0x20]) == -1)
        #expect(throws: DecodingError.self) { try CBOR.decode(Float.self, from: CBOR.encode(0.1)) }
        #expect(throws: DecodingError.self) { try CBOR.decode(Double.self, from: CBOR.encode(UInt64.max)) }
    }

    @Test
    func `a value of another kind is refused as a mismatch`() {
        func isMismatch(_ error: any Swift.Error) -> Bool {
            guard case .typeMismatch = error as? DecodingError else { return false }
            return true
        }
        #expect { try CBOR.decode(Bool.self, from: [0x01]) } throws: { isMismatch($0) }
        #expect { try CBOR.decode(String.self, from: [0x01]) } throws: { isMismatch($0) }
        #expect { try CBOR.decode(Double.self, from: [0x61, 0x61]) } throws: { isMismatch($0) }
        #expect { try CBOR.decode([UInt8].self, from: [0x01]) } throws: { isMismatch($0) }
    }
}
