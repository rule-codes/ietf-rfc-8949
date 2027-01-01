#if IETF_RFC_9562
    import IETF_RFC_8949
    import IETF_RFC_8949_IETF_RFC_9562
    import IETF_RFC_9562
    import Testing

    private typealias CBOR = IETF.RFC.`8949`

    @Suite struct `IETF.RFC.9562.UUID+IETF.RFC.8949.Coded Tests` {

        private typealias UUID = IETF.RFC.`9562`.UUID

        @Test func `a UUID is its sixteen bytes, with or without tag 37`() throws {
            let uuid = try UUID("f81d4fae-7dec-11d0-a765-00a0c91e6bf6")
            let item = [0x50] + uuid.byteArray
            #expect(try UUID.write(uuid) == item)
            #expect(try UUID.read(item.span) == uuid)
            let tagged = [0xd8, 0x25] + item
            #expect(try UUID.read(tagged.span) == uuid)
        }

        @Test func `another count of bytes is refused`() {
            #expect(throws: CBOR.Error.mismatch(expected: "UUID of 16 bytes", at: 0)) { try UUID.read([0x42, 1, 2].span) }
        }
    }
#endif
