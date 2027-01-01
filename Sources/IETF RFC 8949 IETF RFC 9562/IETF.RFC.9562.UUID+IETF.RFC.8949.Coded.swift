#if IETF_RFC_9562
    public import IETF_RFC_8949
    public import IETF_RFC_9562

    extension IETF.RFC.`9562`.UUID: IETF.RFC.`8949`.Coded {

        public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> IETF.RFC.`9562`.UUID {
            try input.pass(tag: 37)
            let start = input.offset
            let bytes = try input.bytestring()
            do throws(IETF.RFC.`9562`.UUID.Error) {
                return try IETF.RFC.`9562`.UUID(bytes)
            } catch {
                throw .mismatch(expected: "UUID of 16 bytes", at: start)
            }
        }

        public static func serialize(_ output: borrowing IETF.RFC.`9562`.UUID, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
            buffer.append(bytes: output.byteArray)
        }
    }
#endif
