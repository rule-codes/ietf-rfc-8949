#if Text
    import IETF_RFC_8949
    import IETF_RFC_8949_Text
    import Text
    import Testing

    private typealias CBOR = IETF.RFC.`8949`

    @Suite struct `Text.Line.Number+IETF.RFC.8949.Coded Tests` {

        @Test func `a line number is an unsigned number`() throws {
            #expect(try Text.Line.Number.write(24) == [0x18, 0x18])
            #expect(try Text.Line.Number.read([0x18, 0x18].span) == 24)
            #expect(throws: CBOR.Error.self) { try Text.Line.Number.read([0x20].span) }
        }
    }
#endif
