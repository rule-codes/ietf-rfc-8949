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

    private struct Widths: Decodable, Equatable {
        var signed: Int128
        var unsigned: UInt128
        var single: [Int128]
        var list: [UInt128]
        var paths: [[String]]

        enum CodingKeys: CodingKey { case signed, unsigned, single, list, parent }

        enum Nested: CodingKey { case value }

        init(signed: Int128, unsigned: UInt128, single: [Int128], list: [UInt128], paths: [[String]]) {
            self.signed = signed
            self.unsigned = unsigned
            self.single = single
            self.list = list
            self.paths = paths
        }

        init(from decoder: any Swift.Decoder) throws {
            #expect(decoder.userInfo.isEmpty)
            let container = try decoder.container(keyedBy: CodingKeys.self)
            signed = try container.decode(Int128.self, forKey: .signed)
            unsigned = try container.decode(UInt128.self, forKey: .unsigned)
            var values = try container.nestedUnkeyedContainer(forKey: .single)
            #expect(values.count == 2)
            let first = try values.superDecoder().singleValueContainer()
            let second = try values.superDecoder().singleValueContainer()
            single = [try first.decode(Int128.self), Int128(try second.decode(UInt128.self))]
            var items = try container.nestedUnkeyedContainer(forKey: .list)
            let direct = try items.decode(Int128.self)
            let large = try items.decode(UInt128.self)
            let map = try items.nestedContainer(keyedBy: Nested.self)
            var inner = try items.nestedUnkeyedContainer()
            list = [UInt128(direct), large, try map.decode(UInt128.self, forKey: .value), try inner.decode(UInt128.self)]
            let parent = try container.superDecoder(forKey: .parent)
            paths = [
                container.codingPath, first.codingPath, second.codingPath, map.codingPath, inner.codingPath,
                parent.codingPath, try parent.singleValueContainer().codingPath,
            ].map { $0.map(\.stringValue) }
        }
    }

    @Test
    func `every container reads both widest integers and names where it is`() throws {
        let item: CBOR.Value = ["signed": -1, "unsigned": 2, "single": [-3, 4], "list": [5, 6, ["value": 7], [8]], "parent": 9]
        #expect(
            try CBOR.decode(Widths.self, from: CBOR.encode(item))
                == Widths(
                    signed: -1,
                    unsigned: 2,
                    single: [-3, 4],
                    list: [5, 6, 7, 8],
                    paths: [[], ["single", "0"], ["single", "1"], ["list", "2"], ["list", "3"], ["parent"], ["parent"]]
                )
        )
    }

    @Test(
        arguments: [
            (["signed": "a"], ["signed"]),
            (["signed": 1, "unsigned": -1], ["unsigned"]),
            (["signed": 1, "unsigned": 1, "single": ["a", 1]], ["single", "0"]),
            (["signed": 1, "unsigned": 1, "single": [1, -1]], ["single", "1"]),
            (["signed": 1, "unsigned": 1, "single": [1, 1], "list": ["a"]], ["list", "0"]),
            (["signed": 1, "unsigned": 1, "single": [1, 1], "list": [1, -1]], ["list", "1"]),
            (["signed": 1, "unsigned": 1, "single": [1, 1], "list": [1, 1, 1]], ["list", "2"]),
            (["signed": 1, "unsigned": 1, "single": [1, 1], "list": [1, 1, ["value": -1], [1]]], ["list", "2", "value"]),
            (["signed": 1, "unsigned": 1, "single": [1, 1], "list": [1, 1, ["value": 1], 1]], ["list", "3"]),
        ] as [(CBOR.Value, [String])]
    )
    private func `an integer or a container of the wrong kind is an error at its path`(item: CBOR.Value, expected: [String]) {
        #expect { try CBOR.decode(Widths.self, from: CBOR.encode(item)) } throws: { path($0) == expected }
    }

    @Test
    func `a key of a coding path can be made again from its text or its index`() throws {
        #expect {
            try CBOR.decode([Int].self, from: [0x81, 0x61, 0x61])
        } throws: { error in
            guard case .typeMismatch(_, let context) = error as? DecodingError, let key = context.codingPath.first else {
                return false
            }
            let made = type(of: key)
            return made.init(stringValue: "a")?.stringValue == "a" && made.init(stringValue: "a")?.intValue == nil
                && made.init(intValue: 3)?.stringValue == "3" && made.init(intValue: 3)?.intValue == 3
        }
    }
}
