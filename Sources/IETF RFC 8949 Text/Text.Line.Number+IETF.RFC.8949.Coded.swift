#if Text
    public import IETF_RFC_8949
    public import Text

    extension Text.Line.Number: IETF.RFC.`8949`.Coded {

        public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Text.Line.Number {
            Text.Line.Number(try UInt.parse(&input))
        }

        public static func serialize(_ output: borrowing Text.Line.Number, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
            try UInt.serialize(output.underlying, into: &buffer)
        }
    }
#endif
