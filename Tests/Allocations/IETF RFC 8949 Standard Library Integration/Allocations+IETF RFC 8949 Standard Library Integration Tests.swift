#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_8949
    import IETF_RFC_8949_Standard_Library_Integration
    import Testing

    extension Allocations {
        // CEILING: A representation erases its type behind two closures, each with a context of its own.
        @Test
        func `IETF RFC 8949 representations counted by hand`() {
            Self.record("IETF.RFC.`8949`.Representation.init(_:encode:decode:)", expected: 2) {
                Benchmark.consume(IETF.RFC.`8949`.Representation(Int.self, encode: { _ in nil }, decode: { _ in nil }))
            }
        }

        @Test
        func `IETF RFC 8949 scalar decoding counted by hand`() {
            let bytes: [UInt8] = [1]
            Self.record("IETF.RFC.`8949`.decode(_:from:keys:representations:depth:)", expected: 0) {
                do throws(DecodingError) {
                    Benchmark.consume(try IETF.RFC.`8949`.decode(Int.self, from: bytes))
                } catch {
                    Issue.record(error)
                }
            }
        }

        // CEILING: A Swift.Encoder writes into a node that its containers share, one allocation beside the bytes.
        @Test
        func `IETF RFC 8949 scalar encoding counted by hand`() {
            Self.record("IETF.RFC.`8949`.encode(_:keys:representations:serialization:depth:)", expected: 2) {
                do throws(EncodingError) {
                    Benchmark.consume(try IETF.RFC.`8949`.encode(1))
                } catch {
                    Issue.record(error)
                }
            }
        }
    }
#endif
