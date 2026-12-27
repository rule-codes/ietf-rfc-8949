import IETF_RFC_8949
import Testing

@Suite
struct `IETF.RFC.8949.Decoder Tests` {

    @Test(arguments: [3, Ordinal(UInt(Int.max)), Ordinal(UInt.max)])
    func `a decoder past the end of its bytes has nothing to read and stays there`(_ position: Ordinal) {
        var decoder = IETF.RFC.`8949`.Decoder([0x01, 0x02], position: position)
        #expect(!decoder.isAtEnd)
        #expect(throws: IETF.RFC.`8949`.Error.truncated(at: 2)) { try decoder.decode() }
        #expect(decoder.position == position)
    }

    @Test
    func `a decoder starts at the position it is given, and counts from the first byte`() throws {
        var decoder = IETF.RFC.`8949`.Decoder([0xff, 0x01, 0x18], position: 1)
        #expect(try decoder.decode() == 1)
        #expect(decoder.position == 2)
        #expect(throws: IETF.RFC.`8949`.Error.truncated(at: 3)) { try decoder.decode() }
        let end = IETF.RFC.`8949`.Decoder([0x01], position: 1)
        #expect(end.isAtEnd)
    }
}
