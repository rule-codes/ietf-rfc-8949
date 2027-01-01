import IETF_RFC_8949
import Random
import Standard_Library_Extensions_Test_Support
import Testing

extension Random.Splitmix64 {
    fileprivate mutating func value(depth: Int) -> IETF.RFC.`8949`.Value {
        switch Int.random(in: 0..<(depth > 0 ? 11 : 8), using: &self) {
        case 0: .unsigned(.random(in: 0...30, using: &self))
        case 1: .negative(.random(in: .min ... .max, using: &self))
        case 2: .bytes((0..<Int.random(in: 0...2, using: &self)).map { _ in UInt8.random(in: 0...1, using: &self) })
        case 3: .text(["", "a", "\u{e9}", "e\u{301}"].randomElement(using: &self) ?? "")
        case 4: .simple(.random(in: .min ... .max, using: &self))
        case 5: .float(Double(bitPattern: .random(in: .min ... .max, using: &self)))
        case 6: [.null, .undefined, .float(.nan)].randomElement(using: &self) ?? .null
        case 7: .bool(.random(using: &self))
        case 8: .array((0..<Int.random(in: 0...3, using: &self)).map { _ in value(depth: depth - 1) })
        case 9: .tagged(.random(in: 0...30, using: &self), value(depth: depth - 1))

        default:
            .map(
                (0..<Int.random(in: 0...3, using: &self)).map { _ in
                    IETF.RFC.`8949`.Pair(key: value(depth: depth - 1), value: value(depth: depth - 1))
                }
            )
        }
    }
}

private func nested(_ levels: Int, _ wrap: (IETF.RFC.`8949`.Value) -> IETF.RFC.`8949`.Value) -> IETF.RFC.`8949`.Value {
    var value: IETF.RFC.`8949`.Value = 0
    for _ in 0..<levels { value = wrap(value) }
    return value
}

@Suite(.hang)
struct `IETF.RFC.8949.Encoder Tests` {
    private typealias CBOR = IETF.RFC.`8949`

    @Test(arguments: [IETF.RFC.`8949`.Serialization.preferred, .deterministic])
    func `random values that are written without an error are read back`(_ serialization: IETF.RFC.`8949`.Serialization) throws {
        var random = Random.Splitmix64(seed: 0x5eed)
        var written = 0
        var refused = 0
        for _ in 0..<20_000 {
            let value = random.value(depth: 4)
            let bytes: [UInt8]
            do throws(CBOR.Error) {
                bytes = try CBOR.encode(value, serialization: serialization)
            } catch {
                refused += 1
                continue
            }
            written += 1
            let read = try CBOR.decode(bytes)
            if serialization == .preferred {
                #expect(read == value)
            } else {
                let again = try CBOR.encode(read, serialization: serialization)
                #expect(again == bytes)
            }
        }
        #expect(written > 1_000)
        #expect(refused > 100)
    }

    @Test(arguments: [IETF.RFC.`8949`.Serialization.preferred, .deterministic])
    func `a map with a repeated key is refused`(_ serialization: IETF.RFC.`8949`.Serialization) {
        #expect(throws: CBOR.Error.duplicateKey(at: 3)) {
            try CBOR.encode(.map([.init(key: 1, value: 2), .init(key: 1, value: 3)]), serialization: serialization)
        }
    }

    @Test
    func `keys that deterministic serialization writes alike are refused by it`() throws {
        let value: CBOR.Value = .map([
            .init(key: [1: 0, 2: 0], value: 0),
            .init(key: [2: 0, 1: 0], value: 0),
        ])
        let read = try CBOR.decode(CBOR.encode(value))
        #expect(read == value)
        #expect(throws: CBOR.Error.self) { try CBOR.encode(value, serialization: .deterministic) }
    }

    @Test(arguments: [20, 21, 22, 23, 24, 31] as [UInt8])
    func `a simple value that would not be read back is refused`(_ simple: UInt8) {
        #expect(throws: CBOR.Error.invalidSimple(simple, at: 1)) { try CBOR.encode([.simple(simple)]) }
    }

    @Test
    func `nesting is refused where the reader refuses it`() throws {
        let allowed = nested(64) { [$0] }
        let read = try CBOR.decode(CBOR.encode(allowed))
        #expect(read == allowed)
        #expect(throws: CBOR.Error.depth(at: 64)) { try CBOR.encode([allowed]) }
        #expect(throws: CBOR.Error.depth(at: 64)) { try CBOR.encode(.tagged(0, allowed)) }
        #expect(throws: CBOR.Error.depth(at: 2)) { try CBOR.encode([[[]]], depth: 2) }
    }

    @Test(arguments: [IETF.RFC.`8949`.Serialization.preferred, .deterministic])
    func `a deep value is refused without overflowing the stack`(_ serialization: IETF.RFC.`8949`.Serialization) {
        for value in [nested(10_000) { [$0] }, nested(10_000) { [$0: 0] }, nested(10_000) { .tagged(0, $0) }] {
            #expect(throws: CBOR.Error.self) { try CBOR.encode(value, serialization: serialization) }
        }
    }

    @Test
    func `a refused value leaves the bytes it was appended to as they were`() {
        var bytes: [UInt8] = [0x00]
        #expect(throws: CBOR.Error.self) { try CBOR.append([1, .simple(24)], to: &bytes) }
        #expect(bytes == [0x00])
    }
}
