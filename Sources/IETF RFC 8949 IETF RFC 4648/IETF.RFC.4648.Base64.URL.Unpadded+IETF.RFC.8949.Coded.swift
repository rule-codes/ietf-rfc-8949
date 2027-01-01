#if IETF_RFC_4648
    public import IETF_RFC_8949
    import Byte
    public import IETF_RFC_4648

    extension IETF.RFC.`4648`.Base64.URL.Unpadded: IETF.RFC.`8949`.Coded {

        public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> IETF.RFC.`4648`.Base64.URL.Unpadded {
            try input.pass(tag: 21)
            return IETF.RFC.`4648`.Base64.URL.Unpadded(bytes: try [Byte].parse(&input))
        }

        public static func serialize(_ output: borrowing IETF.RFC.`4648`.Base64.URL.Unpadded, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
            try [Byte].serialize(output.bytes, into: &buffer)
        }
    }
#endif
