import IETF_RFC_8949
import Testing

@Suite
struct `IETF.RFC.8949.Half Tests` {

    @Test
    func `every half comes back from its double, and the doubles beside it are no half`() {
        for bitPattern in UInt16.min ... .max {
            let half = IETF.RFC.`8949`.Half(bitPattern: bitPattern)
            let number = Double(half)
            guard !number.isNaN else {
                #expect(IETF.RFC.`8949`.Half(exactly: number) == nil)
                continue
            }
            #expect(IETF.RFC.`8949`.Half(exactly: number) == half)
            if number.isFinite {
                #expect(IETF.RFC.`8949`.Half(exactly: number.nextUp) == nil)
                #expect(IETF.RFC.`8949`.Half(exactly: number.nextDown) == nil)
            }
        }
    }

    @Test(arguments: [65_520, 65_536, 0x1p-25, 0x1.8p-24, .leastNonzeroMagnitude, .greatestFiniteMagnitude] as [Double])
    func `a number a half cannot hold is refused`(_ number: Double) {
        #expect(IETF.RFC.`8949`.Half(exactly: number) == nil)
        #expect(IETF.RFC.`8949`.Half(exactly: -number) == nil)
    }
}
