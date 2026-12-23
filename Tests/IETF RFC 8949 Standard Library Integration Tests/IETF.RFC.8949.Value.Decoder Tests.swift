import IETF_RFC_8949
import IETF_RFC_8949_Standard_Library_Integration
import Testing

@Suite struct `IETF.RFC.8949.Value.Decoder Tests` {

    private typealias CBOR = IETF.RFC.`8949`

    private struct Shape: Decodable, Equatable {
        var name: String
        var corner: [Int]
        var note: String?

        enum CodingKeys: CodingKey { case name, at, note }

        enum Nested: CodingKey { case corner }

        init(name: String, corner: [Int], note: String?) {
            self.name = name
            self.corner = corner
            self.note = note
        }

        init(from decoder: any Swift.Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            name = try container.decode(String.self, forKey: .name)
            note = try container.decodeIfPresent(String.self, forKey: .note)
            let nested = try container.nestedContainer(keyedBy: Nested.self, forKey: .at)
            var list = try nested.nestedUnkeyedContainer(forKey: .corner)
            corner = []
            while !list.isAtEnd {
                if try !list.decodeNil() { corner.append(try list.decode(Int.self)) }
            }
        }
    }

    private static let shape: CBOR.Value = ["name": "a", "at": ["corner": [1, .array([]), 2]], "note": .undefined]

    private func path(_ error: any Swift.Error) -> [String]? {
        switch error as? DecodingError {
        case .typeMismatch(_, let context), .valueNotFound(_, let context), .keyNotFound(_, let context), .dataCorrupted(let context):
            context.codingPath.map(\.stringValue)

        default: nil
        }
    }

    @Test
    func `nested containers are read and null and undefined are no value`() throws {
        let item: CBOR.Value = ["name": "a", "at": ["corner": [1, .null, 2]], "note": .undefined]
        #expect(try CBOR.decode(Shape.self, from: CBOR.encode(item)) == Shape(name: "a", corner: [1, 2], note: nil))
    }

    @Test
    func `an error names the path of the item`() {
        #expect {
            try CBOR.decode(Shape.self, from: CBOR.encode(Self.shape))
        } throws: { path($0) == ["at", "corner", "1"] }
        #expect {
            try CBOR.decode([[String: Int]].self, from: [0x81, 0xa1, 0x61, 0x61, 0x61, 0x62])
        } throws: { path($0) == ["0", "a"] }
        #expect {
            try CBOR.decode(Shape.self, from: [0xa0])
        } throws: { error in
            guard case .keyNotFound(let key, _) = error as? DecodingError else { return false }
            return key.stringValue == "name"
        }
        #expect {
            try CBOR.decode(Int.self, from: [0xf6])
        } throws: { error in
            guard case .valueNotFound = error as? DecodingError else { return false }
            return true
        }
    }

    @Test
    func `bytes that are not one well formed item are corrupted data`() {
        for (bytes, cause) in [
            ([0x82, 0x01], .truncated(at: 2)),
            ([0x01, 0x01], .trailingBytes(at: 1)),
            ([0xa2, 0x61, 0x61, 0x01, 0x61, 0x61, 0x02], .duplicateKey(at: 4)),
        ] as [([UInt8], CBOR.Error)] {
            #expect {
                try CBOR.decode([String: Int].self, from: bytes)
            } throws: { error in
                guard case .dataCorrupted(let context) = error as? DecodingError else { return false }
                return context.underlyingError as? CBOR.Error == cause
            }
        }
    }

    @Test
    func `the depth allowed is the number of containers`() throws {
        #expect(try CBOR.decode([[Int]].self, from: [0x81, 0x81, 0x01], depth: 2) == [[1]])
        #expect(throws: DecodingError.self) { try CBOR.decode([[Int]].self, from: [0x81, 0x81, 0x01], depth: 1) }
    }

    @Test
    func `indefinite lengths are read`() throws {
        #expect(try CBOR.decode([String: [Int]].self, from: [0xbf, 0x61, 0x61, 0x9f, 0x01, 0x02, 0xff, 0xff]) == ["a": [1, 2]])
    }

    @Test
    func `reading past the end of an array is an error at that index`() {
        struct Two: Decodable {
            init(from decoder: any Swift.Decoder) throws {
                var list = try decoder.unkeyedContainer()
                _ = try list.decode(Int.self)
                _ = try list.decode(Int.self)
            }
        }
        #expect { try CBOR.decode(Two.self, from: [0x81, 0x01]) } throws: { path($0) == ["1"] }
    }
}
