import IETF_RFC
import IETF_RFC_8949
import Testing

enum `IETF.RFC.8949.Value Tests` {}

extension `IETF.RFC.8949.Value Tests` {
    @Suite struct `Reading and writing values` {
        private typealias Value = IETF.RFC.`8949`.Value

        @Test
        func `the typed readers answer only for their own case`() {
            let bytes = Value.bytes([1, 2])
            let text = Value.text("a")
            let array: Value = [1, 2]
            #expect(bytes.bytes == [1, 2])
            #expect(bytes.text == nil)
            #expect(text.text == "a")
            #expect(text.array == nil)
            #expect(array.array == [1, 2])
            #expect(array.bytes == nil)
            #expect(array.map == nil)
            #expect(text.integer == nil)
        }

        @Test
        func `boolean and floating point literals encode as their CBOR simple values and doubles`() {
            let value: Value = [true, 1.5]
            #expect(value == .array([.bool(true), .float(1.5)]))
            #expect(IETF.RFC.`8949`.encode(value) == [0x82, 0xF5, 0xF9, 0x3E, 0x00])
        }

        @Test
        func `an indefinite length text string joins its chunks`() throws {
            let bytes: [UInt8] = [0x7F, 0x65, 0x73, 0x74, 0x72, 0x65, 0x61, 0x64, 0x6D, 0x69, 0x6E, 0x67, 0xFF]
            #expect(try IETF.RFC.`8949`.decode(bytes) == .text("streaming"))
        }
    }
}
