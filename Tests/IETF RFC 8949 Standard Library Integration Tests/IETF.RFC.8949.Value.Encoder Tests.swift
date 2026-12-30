import IETF_RFC_8949
import IETF_RFC_8949_Standard_Library_Integration
import Testing

@Suite struct `IETF.RFC.8949.Value.Encoder Tests` {

    private typealias CBOR = IETF.RFC.`8949`

    private class Animal: Codable {
        var name: String

        init(name: String) { self.name = name }
    }

    private final class Dog: Animal {
        var age: Int

        enum CodingKeys: CodingKey { case age }

        init(name: String, age: Int) {
            self.age = age
            super.init(name: name)
        }

        required init(from decoder: any Swift.Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            age = try container.decode(Int.self, forKey: .age)
            try super.init(from: container.superDecoder())
        }

        override func encode(to encoder: any Swift.Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(age, forKey: .age)
            try super.encode(to: container.superEncoder())
        }
    }

    private struct Tree: Codable, Equatable {
        var children: [Tree] = []
    }

    private struct Accents: Codable, Equatable {
        var precomposed: Int
        var decomposed: Int

        enum CodingKeys: String, CodingKey {
            case precomposed = "\u{e9}"
            case decomposed = "e\u{301}"
        }
    }

    @Test
    func `two keys that differ only in their bytes are written as two keys and read back`() throws {
        let value = Accents(precomposed: 1, decomposed: 2)
        let bytes = try CBOR.encode(value)
        #expect(try CBOR.decode(bytes).map?.count == 2)
        #expect(try CBOR.decode(Accents.self, from: bytes) == value)
    }

    @Test
    func `a superclass is written under its own key`() throws {
        let bytes = try CBOR.encode(Dog(name: "a", age: 2))
        #expect(try CBOR.decode(bytes) == ["age": 2, "super": ["name": "a"]])
        let dog = try CBOR.decode(Dog.self, from: bytes)
        #expect(dog.name == "a")
        #expect(dog.age == 2)
    }

    @Test
    func `nested containers of every kind are written`() throws {
        struct Nested: Encodable {
            func encode(to encoder: any Swift.Encoder) throws {
                var list = encoder.unkeyedContainer()
                try list.encodeNil()
                var map = list.nestedContainer(keyedBy: CBORKey.self)
                try map.encodeNil(forKey: .a)
                var inner = map.nestedUnkeyedContainer(forKey: .b)
                try inner.encode("x")
                try 1.encode(to: list.superEncoder())
            }

            enum CBORKey: CodingKey { case a, b }
        }
        #expect(try CBOR.decode(CBOR.encode(Nested())) == [.null, ["a": .null, "b": ["x"]], 1])
    }

    @Test
    func `the deterministic order is that of the encoded keys`() throws {
        struct Keys: Encodable {
            var aa = 1
            var b = 2
            var z = 3
            var c = ["b": 1]
        }
        #expect(
            try CBOR.encode(Keys(), serialization: .deterministic) == [
                0xa4, 0x61, 0x62, 0x02, 0x61, 0x63, 0xa1, 0x61, 0x62, 0x01, 0x61, 0x7a, 0x03, 0x62, 0x61, 0x61, 0x01,
            ]
        )
        #expect(
            try CBOR.encode(Keys()) == [
                0xa4, 0x62, 0x61, 0x61, 0x01, 0x61, 0x62, 0x02, 0x61, 0x7a, 0x03, 0x61, 0x63, 0xa1, 0x61, 0x62, 0x01,
            ]
        )
    }

    @Test
    func `two keys written as one item are refused`() {
        struct Clash: Encodable {
            var a = 1
            var b = 2

            enum CodingKeys: String, CodingKey {
                case a, b

                var intValue: Int? { 1 }
            }
        }
        #expect(throws: Never.self) { try CBOR.encode(Clash()) }
        #expect {
            try CBOR.encode(Clash(), keys: .integers)
        } throws: { error in
            guard case .invalidValue(_, let context) = error as? EncodingError else { return false }
            return context.codingPath.map(\.stringValue) == ["b"]
        }
    }

    @Test
    func `what is written within a depth is read within it`() throws {
        let tree = Tree(children: [Tree()])
        let bytes = try CBOR.encode(tree, depth: 4)
        #expect(try CBOR.decode(Tree.self, from: bytes, depth: 4) == tree)
        #expect(throws: DecodingError.self) { try CBOR.decode(Tree.self, from: bytes, depth: 3) }
        #expect(throws: EncodingError.self) { try CBOR.encode(tree, depth: 3) }
        #expect(throws: EncodingError.self) { try CBOR.encode(1, representations: [.tagged(Int.self, 1)], depth: 0) }
    }

    @Test
    func `an endless value is refused at the depth allowed`() {
        struct Endless: Encodable {
            func encode(to encoder: any Swift.Encoder) throws {
                var list = encoder.unkeyedContainer()
                try list.encode(Self())
            }
        }
        #expect {
            try CBOR.encode(Endless(), depth: 3)
        } throws: { error in
            guard case .invalidValue(_, let context) = error as? EncodingError else { return false }
            return context.codingPath.count == 4
        }
    }

    @Test
    func `an error of the value itself is kept beneath an encoding error`() {
        struct Failing: Encodable {
            struct Cause: Swift.Error {}

            func encode(to encoder: any Swift.Encoder) throws { throw Cause() }
        }
        #expect {
            try CBOR.encode(["a": Failing()])
        } throws: { error in
            guard case .invalidValue(_, let context) = error as? EncodingError else { return false }
            return context.underlyingError is Failing.Cause && context.codingPath.map(\.stringValue) == ["a"]
        }
    }

    private struct Widths: Encodable {
        enum CodingKeys: CodingKey { case signed, unsigned, single, list, map, parent }

        func encode(to encoder: any Swift.Encoder) throws {
            #expect(encoder.userInfo.isEmpty)
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(-1 as Int128, forKey: .signed)
            try container.encode(2 as UInt128, forKey: .unsigned)
            var values = container.nestedUnkeyedContainer(forKey: .single)
            var first = values.superEncoder().singleValueContainer()
            var second = values.superEncoder().singleValueContainer()
            try first.encode(-3 as Int128)
            try second.encode(4 as UInt128)
            var list = container.nestedUnkeyedContainer(forKey: .list)
            try list.encode(5 as Int128)
            try list.encode(6 as UInt128)
            var inner = list.nestedUnkeyedContainer()
            try inner.encode(7 as UInt128)
            var map = container.nestedContainer(keyedBy: CodingKeys.self, forKey: .map)
            try map.encode(8 as UInt128, forKey: .unsigned)
            let parent = container.superEncoder(forKey: .parent)
            var single = parent.singleValueContainer()
            try single.encode(9 as UInt128)
            #expect(
                [
                    container.codingPath, first.codingPath, second.codingPath, list.codingPath, inner.codingPath,
                    map.codingPath, parent.codingPath, single.codingPath,
                ].map { $0.map(\.stringValue) } == [
                    [], ["single", "0"], ["single", "1"], ["list"], ["list", "2"], ["map"], ["parent"], ["parent"],
                ]
            )
        }
    }

    @Test
    func `every container writes both widest integers and names where it is`() throws {
        #expect(
            try CBOR.decode(CBOR.encode(Widths()))
                == ["signed": -1, "unsigned": 2, "single": [-3, 4], "list": [5, 6, [7]], "map": ["unsigned": 8], "parent": 9]
        )
    }

    @Test
    func `the depth allowed counts the containers a representation gives`() throws {
        let form = CBOR.Representation(Bool.self, encode: { _ in [["a": [1]]] }, decode: { _ in nil })
        #expect(try CBOR.decode(CBOR.encode(true, representations: [form], depth: 3)) == [["a": [1]]])
        #expect(throws: EncodingError.self) { try CBOR.encode(true, representations: [form], depth: 2) }
    }

    @Test
    func `a value that a representation gives and no reader takes back is refused`() {
        let form = CBOR.Representation(Bool.self, encode: { _ in .simple(24) }, decode: { _ in nil })
        #expect {
            try CBOR.encode(true, representations: [form])
        } throws: { error in
            guard case .invalidValue(_, let context) = error as? EncodingError else { return false }
            return context.underlyingError as? CBOR.Error == .invalidSimple(24, at: 0)
        }
    }

    private struct Silent: Encodable {
        func encode(to encoder: any Swift.Encoder) {}
    }

    private struct Twice: Encodable {
        enum CodingKeys: CodingKey { case list, map, name }

        func encode(to encoder: any Swift.Encoder) throws {
            var first = encoder.container(keyedBy: CodingKeys.self)
            var second = encoder.container(keyedBy: CodingKeys.self)
            try first.encode("a", forKey: .name)
            try second.encode("b", forKey: .name)
            var list = first.nestedUnkeyedContainer(forKey: .list)
            try list.encode(1)
            var more = second.nestedUnkeyedContainer(forKey: .list)
            try more.encode(2)
        }
    }

    private struct Nested: Encodable {
        let levels: Int

        func encode(to encoder: any Swift.Encoder) throws {
            var list = encoder.unkeyedContainer()
            for _ in 1..<levels { list = list.nestedUnkeyedContainer() }
        }
    }

    @Test
    func `a type that writes nothing is an empty map`() throws {
        #expect(try CBOR.encode(Silent()) == [0xa0])
        #expect(throws: EncodingError.self) { try CBOR.encode(Silent(), depth: 0) }
    }

    @Test
    func `a container asked for twice is the same one, and a key written twice keeps the last value`() throws {
        #expect(try CBOR.decode(CBOR.encode(Twice())) == ["name": "b", "list": [1, 2]])
    }

    @Test
    func `empty containers count toward the depth`() throws {
        #expect(try CBOR.encode(Nested(levels: 3), depth: 3) == [0x81, 0x81, 0x80])
        for depth: Cardinal in [0, 1, 2] {
            #expect(throws: EncodingError.self) { try CBOR.encode(Nested(levels: 3), depth: depth) }
        }
    }
}
