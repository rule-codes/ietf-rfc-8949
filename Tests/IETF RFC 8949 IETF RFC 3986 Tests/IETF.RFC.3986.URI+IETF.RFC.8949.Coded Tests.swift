#if IETF_RFC_3986
    import IETF_RFC_8949
    import IETF_RFC_8949_IETF_RFC_3986
    import IETF_RFC_3986
    import Testing

    private typealias CBOR = IETF.RFC.`8949`

    @Suite struct `IETF.RFC.3986.URI+IETF.RFC.8949.Coded Tests` {

        private typealias URI = IETF.RFC.`3986`.URI

        @Test func `a URI is text under tag 32, and is read without the tag too`() throws {
            let uri = try URI("a:b")
            #expect(try URI.write(uri) == [0xd8, 0x20, 0x63, 0x61, 0x3a, 0x62])
            #expect(try URI.read([0xd8, 0x20, 0x63, 0x61, 0x3a, 0x62].span) == uri)
            #expect(try URI.read([0x63, 0x61, 0x3a, 0x62].span) == uri)
        }

        @Test func `another tag, and a text that is no URI, are refused`() {
            #expect(throws: CBOR.Error.mismatch(expected: "tag 32", at: 0)) { try URI.read([0xc0, 0x63, 0x61, 0x3a, 0x62].span) }
            #expect(throws: CBOR.Error.mismatch(expected: "RFC 3986 URI", at: 2)) { try URI.read([0xd8, 0x20, 0x63, 0x61, 0x20, 0x62].span) }
        }
    }
#endif
