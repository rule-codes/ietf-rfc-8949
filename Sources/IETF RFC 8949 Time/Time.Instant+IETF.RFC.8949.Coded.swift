#if Time
    public import IETF_RFC_8949
    public import Time

    extension Time.Instant: IETF.RFC.`8949`.Coded {

        public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Time.Instant {
            try input.pass(tag: 1)
            guard input.major == 7 else { return Time.Instant(secondsSinceUnixEpoch: try Int64.parse(&input)) }
            let start = input.offset
            let number = try Double.parse(&input)
            let whole = number.rounded(.down)
            guard let seconds = Int64(exactly: whole) else { throw .mismatch(expected: "seconds since 1970", at: start) }
            return Time.Instant(
                _unchecked: (),
                secondsSinceUnixEpoch: seconds,
                nanosecondFraction: Int32((number - whole) * 1_000_000_000)
            )
        }

        public static func serialize(_ output: borrowing Time.Instant, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
            buffer.append(.tag(.init(1)))
            buffer.append(integer: output.seconds)
        }
    }
#endif
