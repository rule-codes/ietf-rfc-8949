import IETF_RFC_8949
import IETF_RFC_8949_Standard_Library_Integration
import Testing

@Suite struct `IETF.RFC.8949.Representation Tests` {

    private typealias CBOR = IETF.RFC.`8949`

    private struct Moment: Codable, Equatable {
        var seconds: Int
    }

    private static let moment = CBOR.Representation(
        Moment.self,
        encode: { $0.seconds < 0 ? nil : .tagged(1, .unsigned(UInt64($0.seconds))) },
        decode: { item in
            guard case .tagged(1, let content) = item, let seconds = content.integer else { return nil }
            return Moment(seconds: Int(seconds))
        }
    )

    @Test
    func `a date is written as the caller says`() throws {
        let value = ["at": Moment(seconds: 1_363_896_240)]
        let bytes: [UInt8] = [0xa1, 0x62, 0x61, 0x74, 0xc1, 0x1a, 0x51, 0x4b, 0x67, 0xb0]
        #expect(try CBOR.encode(value, representations: [Self.moment]) == bytes)
        #expect(try CBOR.decode([String: Moment].self, from: bytes, representations: [Self.moment]) == value)
    }

    @Test
    func `a type is written in its own form under a tag and read only with it`() throws {
        let form = CBOR.Representation.tagged(Moment.self, 100)
        let bytes: [UInt8] = [0xd8, 0x64, 0xa1, 0x67, 0x73, 0x65, 0x63, 0x6f, 0x6e, 0x64, 0x73, 0x01]
        #expect(try CBOR.encode(Moment(seconds: 1), representations: [form]) == bytes)
        #expect(try CBOR.decode(Moment.self, from: bytes, representations: [form]) == Moment(seconds: 1))
        #expect(throws: DecodingError.self) { try CBOR.decode(Moment.self, from: bytes) }
        #expect(throws: DecodingError.self) { try CBOR.decode(Moment.self, from: bytes.dropFirst(2), representations: [form]) }
    }

    @Test
    func `bytes and scalars take a representation too`() throws {
        let forms: [CBOR.Representation] = [
            .tagged([UInt8].self, 24),
            CBOR.Representation(Bool.self, encode: { .unsigned($0 ? 1 : 0) }, decode: { $0.integer.map { $0 != 0 } }),
        ]
        #expect(try CBOR.encode([1, 2] as [UInt8], representations: forms) == [0xd8, 0x18, 0x42, 0x01, 0x02])
        #expect(try CBOR.encode([true, false], representations: forms) == [0x82, 0x01, 0x00])
        #expect(try CBOR.decode([Bool].self, from: [0x82, 0x01, 0x00], representations: forms) == [true, false])
    }

    @Test
    func `a value or an item the caller refuses is an error at its path`() {
        #expect {
            try CBOR.encode(["at": Moment(seconds: -1)], representations: [Self.moment])
        } throws: { error in
            guard case .invalidValue(_, let context) = error as? EncodingError else { return false }
            return context.codingPath.map(\.stringValue) == ["at"]
        }
        #expect {
            try CBOR.decode([Moment].self, from: [0x81, 0x01], representations: [Self.moment])
        } throws: { error in
            guard case .typeMismatch(_, let context) = error as? DecodingError else { return false }
            return context.codingPath.map(\.intValue) == [0]
        }
    }

    @Test
    func `the last representation of a type is the one used`() throws {
        let forms: [CBOR.Representation] = [.tagged(Int.self, 100), .tagged(Int.self, 101)]
        #expect(try CBOR.encode(1, representations: forms) == [0xd8, 0x65, 0x01])
        #expect(try CBOR.decode(Int.self, from: [0xd8, 0x65, 0x01], representations: forms) == 1)
        #expect(throws: DecodingError.self) { try CBOR.decode(Int.self, from: [0xd8, 0x64, 0x01], representations: forms) }
    }
}
