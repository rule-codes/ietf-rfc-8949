#if IETF_RFC_3986
    public import IETF_RFC_8949
    import Coder
    public import IETF_RFC_3986

    extension IETF.RFC.`3986`.URI: IETF.RFC.`8949`.Coded {

        public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> IETF.RFC.`3986`.URI {
            try input.pass(tag: 32)
            return try input.textual()
        }

        public static func serialize(_ output: borrowing IETF.RFC.`3986`.URI, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
            buffer.append(.tag(.init(32)))
            buffer.append(text: output.coded)
        }
    }
#endif
