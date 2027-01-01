import IETF_RFC_8949
import Random
import Standard_Library_Extensions_Test_Support
import Testing

extension Random.Splitmix64 {
    mutating func bytes(upTo limit: Int) -> [UInt8] {
        (0..<Int.random(in: 0...limit, using: &self)).map { _ in UInt8.random(in: .min ... .max, using: &self) }
    }
}

@Suite(.hang)
struct `Fuzz Tests` {
    @Test
    func `random bytes are decoded or refused, never crash`() {
        var random = Random.Splitmix64(seed: 0x5eed)
        for _ in 0..<50_000 {
            do throws(IETF.RFC.`8949`.Error) {
                _ = try IETF.RFC.`8949`.decode(random.bytes(upTo: 64))
            } catch {
                continue
            }
        }
    }

    @Test
    func `the stream passes over random bytes that the decoder reads, and refuses the rest`() {
        var random = Random.Splitmix64(seed: 0x5eed)
        for _ in 0..<50_000 {
            let bytes = random.bytes(upTo: 12)
            var refusal: IETF.RFC.`8949`.Error?
            do throws(IETF.RFC.`8949`.Error) { _ = try IETF.RFC.`8949`.decode(bytes) } catch { refusal = error }
            if case .duplicateKey = refusal { continue }
            var isPassed = false
            do throws(IETF.RFC.`8949`.Error) {
                var stream = IETF.RFC.`8949`.Stream(bytes.span)
                try stream.skip()
                isPassed = stream.isAtEnd
            } catch {}
            #expect(isPassed == (refusal == nil), "\(bytes)")
        }
    }

    @Test
    func `nesting past the limit is refused, not followed`() {
        let deep = [UInt8](repeating: 0x81, count: 100_000) + [0x00]
        #expect(throws: IETF.RFC.`8949`.Error.self) { try IETF.RFC.`8949`.decode(deep) }
        let tags = [UInt8](repeating: 0xc6, count: 100_000) + [0x00]
        #expect(throws: IETF.RFC.`8949`.Error.self) { try IETF.RFC.`8949`.decode(tags) }
    }

    @Test
    func `a length larger than the input is refused without reserving it`() {
        for head: UInt8 in [0x5b, 0x7b, 0x9b, 0xbb] {
            #expect(throws: IETF.RFC.`8949`.Error.self) { try IETF.RFC.`8949`.decode([head, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff]) }
            #expect(throws: IETF.RFC.`8949`.Error.self) { try IETF.RFC.`8949`.decode([head, 0x00, 0x00, 0x00, 0x00, 0x7f, 0xff, 0xff, 0xff, 0x01]) }
        }
    }
}
