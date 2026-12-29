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
        func `boolean and floating point literals encode as their CBOR simple values and doubles`() throws {
            let value: Value = [true, 1.5]
            #expect(value == .array([.bool(true), .float(1.5)]))
            #expect(try IETF.RFC.`8949`.encode(value) == [0x82, 0xF5, 0xF9, 0x3E, 0x00])
        }

        @Test
        func `an indefinite length text string joins its chunks`() throws {
            let bytes: [UInt8] = [0x7F, 0x65, 0x73, 0x74, 0x72, 0x65, 0x61, 0x64, 0x6D, 0x69, 0x6E, 0x67, 0xFF]
            #expect(try IETF.RFC.`8949`.decode(bytes) == .text("streaming"))
        }

        @Test
        func `text is equal where its bytes are, so canonically equivalent spellings are two values`() {
            let precomposed = Value.text("\u{e9}")
            let decomposed = Value.text("e\u{301}")
            #expect(precomposed != decomposed)
            #expect(precomposed == .text("\u{e9}"))
            #expect(Set([precomposed, decomposed, .text("\u{e9}")]).count == 2)
        }

        @Test
        func `a map whose keys differ only in their bytes is decoded and each key is found`() throws {
            let bytes: [UInt8] = [0xA2, 0x62, 0xC3, 0xA9, 0x01, 0x63, 0x65, 0xCC, 0x81, 0x02]
            let map = try IETF.RFC.`8949`.decode(bytes)
            #expect(map.map?.count == 2)
            #expect(map[.text("\u{e9}")] == 1)
            #expect(map[.text("e\u{301}")] == 2)
            #expect(try IETF.RFC.`8949`.encode(map) == bytes)
        }

        @Test
        func `a key written twice with the same bytes is refused`() {
            #expect(throws: IETF.RFC.`8949`.Error.duplicateKey(at: 5)) {
                try IETF.RFC.`8949`.decode([0xA2, 0x62, 0xC3, 0xA9, 0x01, 0x62, 0xC3, 0xA9, 0x02])
            }
        }
    }
}
