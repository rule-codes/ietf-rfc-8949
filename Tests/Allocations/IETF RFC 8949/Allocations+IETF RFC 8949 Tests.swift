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

        @Test
        func `IETF RFC 8949 heads counted by hand`() {
            let argument: ArraySlice<UInt8> = [1, 0]
            Self.record("IETF.RFC.`8949`.Token.init(initial:argument:)", expected: 0) {
                do throws(IETF.RFC.`8949`.Error) {
                    Benchmark.consume(try IETF.RFC.`8949`.Token(initial: 0x19, argument: argument))
                } catch {
                    Issue.record(error)
                }
            }
        }

        @Test
        func `IETF RFC 8949 half floats counted by hand`() {
            let half = IETF.RFC.`8949`.Half(bitPattern: 0x3e00)
            Self.record("Swift.Double.init(_:)", expected: 0) {
                Benchmark.consume(Double(half))
            }
        }
    }
#endif
