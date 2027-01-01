#if Macros
    import Byte
    import Coder
    import Coder_Format_Macros
    import Coder_Macros
    import Coder_Test_Support
    import IETF_RFC_8949
    import Testing

    private typealias CBOR = IETF.RFC.`8949`

    @Coded(CBOR.Format.self)
    private struct Box<Value: IETF.RFC.`8949`.Coded>: CBOR.Coded {
        var value: Value
        var optional: Value?
        var list: [Value]
    }

    @Coded(CBOR.Format.self, nulls: .omitted)
    private struct Key: CBOR.Coded, Equatable {
        @Named("kty", number: 1) var type: Int
        @Named("crv", number: -1) var curve: Int?
        @Named("x", number: -2) var x: [Byte]?
    }

    private struct Token: ~Copyable, CBOR.Coded {
        var number: Int

        static func parse(_ input: inout CBOR.Stream) throws(CBOR.Error) -> Token { Token(number: try Int.parse(&input)) }

        static func serialize(_ output: borrowing Token, into buffer: inout CBOR.Writer) throws(CBOR.Error) {
            try Int.serialize(output.number, into: &buffer)
        }
    }

    @Coded(CBOR.Format.self)
    private struct Ticket: ~Copyable, CBOR.Coded {
        var name: String
        var token: Token
    }

    @Coded(CBOR.Format.self)
    private enum Figure: CBOR.Coded, Coder::Coder.Figure {
        case circle(radius: Double)
        case label(String, at: [Int])
        case weight(Int?)
        case nothing
    }

    @Coded(CBOR.Format.self)
    private enum Signal: CBOR.Coded, Coder::Coder.Signal {
        case red, green
    }

    @Coded(CBOR.Format.self)
    private enum Word: String, CBOR.Coded, Coder::Coder.Ranked {
        case low
        case high = "the highest"
    }

    @Coded(CBOR.Format.self)
    private enum Number: Int, CBOR.Coded, Coder::Coder.Ranked {
        case low
        case high = 9
    }

    @Coded(CBOR.Format.self)
    private enum Algorithm: CBOR.Coded, Equatable {
        @Named("ES256", number: -7) case es256
        @Named("other", number: 1) case other(name: String)
    }

    @Coded(CBOR.Format.self)
    private struct Wide: CBOR.Coded, Equatable {
        var a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11: Int
        var b0, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11: Int
        var c0, c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11: Int
    }

    @Suite struct `IETF.RFC.8949.Format Tests` {

        private func read<T: IETF.RFC.`8949`.Coded>(_ bytes: [UInt8], as type: T.Type) throws -> T { try T.read(bytes.span) }

        private func check<T: IETF.RFC.`8949`.Coded>(_ sample: Coder::Coder.Sample<T>) throws {
            for value in sample.values {
                for optional in [value, nil] {
                    let written = try Box.write(Box(value: value, optional: optional, list: [value, value]))
                    let box = try Box<T>.read(written.span)
                    #expect(sample.isSame(box.value, value), "\(T.self): \(value)")
                    #expect(box.list.count == 2 && box.list.allSatisfy { sample.isSame($0, value) }, "\(T.self): \(value)")
                    #expect(try Box.write(box) == written, "\(T.self): \(value)")
                }
            }
        }

        private func check<each T: IETF.RFC.`8949`.Coded>(_ samples: Coder::Coder.Samples<repeat each T>) throws {
            repeat try check(each samples.types)
        }

        @Test func `each type of the shared list is a member of a derived record`() throws { try check(Coder::Coder.members) }

        @Test func `a member with a number is keyed by it, and an absent one is left out`() throws {
            let key = Key(type: 1, curve: 6, x: [1, 2, 3].map { Byte($0) })
            #expect(try Key.write(key) == [0xa3, 0x01, 0x01, 0x20, 0x06, 0x21, 0x43, 1, 2, 3])
            #expect(try read(Key.write(key), as: Key.self) == key)
            #expect(try Key.write(Key(type: 1, curve: nil, x: nil)) == [0xa1, 0x01, 0x01])
            #expect(try read([0xa1, 0x01, 0x01], as: Key.self) == Key(type: 1, curve: nil, x: nil))
        }

        @Test func `each kind of enum of the shared list is a member of a derived record`() throws {
            try check(Coder::Coder.cases(Figure.self, Signal.self, Word.self, Number.self))
        }

        @Test func `a case with values is a map from its name to its values, and one without is its name`() throws {
            #expect(try CBOR.decode(Figure.write(.label("x", at: [1]))) == ["label": ["_0": "x", "at": [1]]])
            #expect(try CBOR.decode(Figure.write(.nothing)) == "nothing")
            #expect(try CBOR.decode(Signal.write(.green)) == "green")
            #expect(try CBOR.decode(Word.write(.high)) == "the highest")
            #expect(try Number.write(.high) == [9])
        }

        @Test func `a case with a number is that number`() throws {
            #expect(try Algorithm.write(.es256) == [0x26])
            #expect(try read([0x26], as: Algorithm.self) == .es256)
            #expect(try CBOR.decode(Algorithm.write(.other(name: "x"))) == [1: ["name": "x"]])
            #expect(try read(Algorithm.write(.other(name: "x")), as: Algorithm.self) == .other(name: "x"))
        }

        @Test func `an unknown case is an error that names it`() throws {
            #expect(throws: CBOR.Error.unknownCase("blue", at: 5)) { try read(String.write("blue"), as: Signal.self) }
            #expect(throws: CBOR.Error.unknownCase("middle", at: 7)) { try read(String.write("middle"), as: Word.self) }
            #expect(throws: CBOR.Error.unknownCase("4", at: 1)) { try read([4], as: Number.self) }
            #expect(throws: CBOR.Error.unknownCase("-8", at: 1)) { try read([0x27], as: Algorithm.self) }
            #expect(throws: CBOR.Error.unknownCase("square", at: 8)) { try read(CBOR.encode(["square": [:]]), as: Figure.self) }
            #expect(throws: CBOR.Error.unknownCase("a key that is no text or integer", at: 2)) { try read([0xa1, 0xf6, 0xf6], as: Figure.self) }
            #expect(throws: CBOR.Error.unknownCase("no case", at: 0)) { try read([0xf6], as: Signal.self) }
        }

        @Test func `an unknown member of any form is passed over, a missing and a repeated one are refused`() throws {
            let long: CBOR.Value = [0: 1, "kty": 2, .array([1]): .map([]), 1: 4]
            #expect(try read(CBOR.encode(long), as: Key.self) == Key(type: 4, curve: nil, x: nil))
            #expect(throws: CBOR.Error.missingKey("kty", at: 1)) { try read([0xa0], as: Key.self) }
            #expect(throws: CBOR.Error.duplicateKey(at: 4)) { try read([0xa2, 1, 1, 1, 2], as: Key.self) }
        }

        @Test func `an indefinite map with chunked text is read`() throws {
            let bytes: [UInt8] = [0xbf, 0x01, 0x07, 0x7f, 0x61, 0x6b, 0x61, 0x6b, 0xff, 0xf6, 0xff]
            #expect(try Key.read(bytes.span) == Key(type: 7, curve: nil, x: nil))
        }

        @Test func `a value that cannot be copied is coded`() throws {
            let bytes = try Ticket.write(Ticket(name: "a", token: Token(number: 3)))
            let ticket = try Ticket.read(bytes.span)
            #expect(ticket.name == "a")
            #expect(ticket.token.number == 3)
        }

        @Test func `a record of more than thirty-two members is read and written`() throws {
            let wide = Wide(
                a0: 0,
                a1: 1,
                a2: 2,
                a3: 3,
                a4: 4,
                a5: 5,
                a6: 6,
                a7: 7,
                a8: 8,
                a9: 9,
                a10: 10,
                a11: 11,
                b0: 0,
                b1: 1,
                b2: 2,
                b3: 3,
                b4: 4,
                b5: 5,
                b6: 6,
                b7: 7,
                b8: 8,
                b9: 9,
                b10: 10,
                b11: 11,
                c0: 0,
                c1: 1,
                c2: 2,
                c3: 3,
                c4: 4,
                c5: 5,
                c6: 6,
                c7: 7,
                c8: 8,
                c9: 9,
                c10: 10,
                c11: 99
            )
            let written = try Wide.write(wide)
            #expect(try CBOR.decode(written).map?.count == 36)
            #expect(try Wide.read(written.span) == wide)
        }
    }
#endif
