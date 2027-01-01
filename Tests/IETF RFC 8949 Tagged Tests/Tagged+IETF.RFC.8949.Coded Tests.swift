#if Tagged
    import IETF_RFC_8949
    import IETF_RFC_8949_Tagged
    import Byte
    import Tagged
    import Testing

    private typealias CBOR = IETF.RFC.`8949`

    @Suite struct `Tagged+IETF.RFC.8949.Coded Tests` {

        private enum Mark {}

        @Test func `a tagged value is coded as the value it holds`() throws {
            #expect(try Tagged<Mark, String>.write(Tagged("a")) == [0x61, 0x61])
            #expect(try Tagged<Mark, String>.read([0x61, 0x61].span) == Tagged("a"))
            #expect(Tagged<Mark, Int?>.isNull(Tagged(nil)))
        }

        @Test func `an array of tagged octets is a byte string`() throws {
            let octets: [Tagged<Mark, Byte>] = [1, 2].map { Tagged(Byte($0)) }
            #expect(try [Tagged<Mark, Byte>].write(octets) == [0x42, 1, 2])
            #expect(try [Tagged<Mark, Byte>].read([0x42, 1, 2].span) == octets)
        }
    }
#endif
