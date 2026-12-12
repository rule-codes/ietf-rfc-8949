#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_8949
    import Testing

    extension Allocations {
        @Test
        func `IETF RFC 8949 maps counted by hand`() {
            let key: IETF.RFC.`8949`.Value = "key"
            let value: IETF.RFC.`8949`.Value = 1
            Self.record("IETF.RFC.`8949`.Value.init(dictionaryLiteral:)", expected: 1) {
                Benchmark.consume(IETF.RFC.`8949`.Value(dictionaryLiteral: (key, value)))
            }
        }
    }
#endif
