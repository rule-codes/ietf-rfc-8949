import IETF_RFC_8949
import Standard_Library_Extensions_Test_Support
import Testing

#if os(Linux)
    import Glibc

    private func peak() -> Int {
        guard let status = unsafe fopen("/proc/self/status", "r") else { return 0 }
        defer { unsafe fclose(status) }
        var line = [CChar](repeating: 0, count: 256)
        while unsafe line.withUnsafeMutableBufferPointer({ unsafe fgets($0.baseAddress, Int32($0.count), status) }) != nil {
            let text = String(decoding: line.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
            guard text.hasPrefix("VmPeak:") else { continue }
            return (Int(text.split(whereSeparator: \.isWhitespace)[1]) ?? 0) * 1024
        }
        return 0
    }
#endif

@Suite(.hang)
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

    #if os(Linux)
        @Test
        func `nested headers that each claim a million items reserve a fixed multiple of the input`() async {
            await #expect(processExitsWith: .success) {
                for head in [[0x9a, 0x00, 0x0f, 0x42, 0x40], [0xba, 0x00, 0x07, 0xa1, 0x20]] as [[UInt8]] {
                    var input: [UInt8] = []
                    for _ in 0..<60 { input += head }
                    input += repeatElement(0, count: 1_000_000)
                    let before = peak()
                    #expect(before > 0)
                    #expect(throws: IETF.RFC.`8949`.Error.self) { try IETF.RFC.`8949`.decode(input) }
                    #expect(peak() - before < input.count * 8 * MemoryLayout<IETF.RFC.`8949`.Value>.stride)
                }
            }
        }
    #endif
}
