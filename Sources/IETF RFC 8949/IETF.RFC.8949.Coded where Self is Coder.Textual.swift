public import Coder

extension IETF.RFC.`8949`.Coded where Self: Coder::Coder.Textual {

    @inlinable
    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Self { try input.textual() }

    @inlinable
    public static func serialize(_ output: borrowing Self, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        buffer.append(text: output.coded)
    }
}
