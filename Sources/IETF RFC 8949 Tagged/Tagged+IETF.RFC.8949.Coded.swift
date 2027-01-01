#if Tagged
    public import IETF_RFC_8949
    public import Tagged

    extension Tagged: IETF.RFC.`8949`.Coded where Tag: ~Copyable & ~Escapable, Underlying: IETF.RFC.`8949`.Coded {

        @inlinable
        public static func isNull(_ output: borrowing Tagged<Tag, Underlying>) -> Bool { Underlying.isNull(output.underlying) }

        @inlinable
        public static var octet: IETF.RFC.`8949`.Octet<Tagged<Tag, Underlying>>? {
            guard let octet = Underlying.octet else { return nil }
            return IETF.RFC.`8949`.Octet(value: { Tagged(octet.value($0)) }, octet: { octet.octet($0.underlying) })
        }

        @inlinable
        public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Tagged<Tag, Underlying> {
            Tagged(try Underlying.parse(&input))
        }

        @inlinable
        public static func serialize(
            _ output: borrowing Tagged<Tag, Underlying>,
            into buffer: inout IETF.RFC.`8949`.Writer
        ) throws(IETF.RFC.`8949`.Error) {
            try Underlying.serialize(output.underlying, into: &buffer)
        }
    }
#endif
