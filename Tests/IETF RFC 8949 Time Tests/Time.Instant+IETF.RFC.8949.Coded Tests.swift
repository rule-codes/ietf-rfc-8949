#if Time
    import IETF_RFC_8949
    import IETF_RFC_8949_Time
    import Time
    import Testing

    private typealias CBOR = IETF.RFC.`8949`

    @Suite struct `Time.Instant+IETF.RFC.8949.Coded Tests` {

        @Test func `an instant is whole seconds since 1970 under tag 1, and is read without the tag too`() throws {
            let instant = Time.Instant(secondsSinceUnixEpoch: 1_363_896_240)
            let item: [UInt8] = [0xc1, 0x1a, 0x51, 0x4b, 0x67, 0xb0]
            #expect(try Time.Instant.write(instant) == item)
            #expect(try Time.Instant.read(item.span) == instant)
            #expect(try Time.Instant.read(item.span.extracting(1...)) == instant)
            #expect(try Time.Instant.read([0xc1, 0x20].span) == Time.Instant(secondsSinceUnixEpoch: -1))
        }

        @Test func `an instant written as a number with a fraction keeps the fraction`() throws {
            let after = try Time.Instant.read([0xc1, 0xfb, 0x41, 0xd4, 0x52, 0xd9, 0xec, 0x20, 0, 0].span)
            #expect(after == (try Time.Instant(secondsSinceUnixEpoch: 1_363_896_240, nanosecondFraction: 500_000_000)))
            #expect(try Time.Instant.read([0xc1, 0xf9, 0xb8, 0].span) == Time.Instant(secondsSinceUnixEpoch: -1, nanosecondFraction: 500_000_000))
            #expect(throws: CBOR.Error.mismatch(expected: "seconds since 1970", at: 1)) { try Time.Instant.read([0xc1, 0xf9, 0x7c, 0].span) }
        }
    }
#endif
