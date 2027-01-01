#if IETF_RFC_4648
    import IETF_RFC_8949
    import IETF_RFC_8949_IETF_RFC_4648
    import Byte
    import IETF_RFC_4648
    import Testing

    private typealias CBOR = IETF.RFC.`8949`

    @Suite struct `IETF.RFC.4648.Base64.Bytes+IETF.RFC.8949.Coded Tests` {

        private typealias Base64 = IETF.RFC.`4648`.Base64

        @Test func `bytes that are Base64 in a text format are a byte string`() throws {
            let bytes = [1, 2].map { Byte($0) }
            #expect(try Base64.Bytes.write(Base64.Bytes(bytes: bytes)) == [0x42, 1, 2])
            #expect(try Base64.URL.Bytes.write(Base64.URL.Bytes(bytes: bytes)) == [0x42, 1, 2])
            #expect(try Base64.URL.Unpadded.write(Base64.URL.Unpadded(bytes: bytes)) == [0x42, 1, 2])
        }

        @Test func `the tag of the later encoding is passed over where it names the same alphabet`() throws {
            let bytes = [1, 2].map { Byte($0) }
            #expect(try Base64.Bytes.read([0xd6, 0x42, 1, 2].span).bytes == bytes)
            #expect(try Base64.URL.Bytes.read([0xd5, 0x42, 1, 2].span).bytes == bytes)
            #expect(try Base64.URL.Unpadded.read([0xd5, 0x42, 1, 2].span).bytes == bytes)
            #expect(throws: CBOR.Error.mismatch(expected: "tag 22", at: 0)) { try Base64.Bytes.read([0xd5, 0x42, 1, 2].span) }
        }
    }
#endif
