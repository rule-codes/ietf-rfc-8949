import Fuzz_Support
import IETF_RFC_8949
import Memory_Peak_Test_Support

/// Reads one item as a tree, within a fixed multiple of the input's size in memory. What was read is written in both
/// serializations, and reads back as the same value.
@c(LLVMFuzzerTestOneInput)
public func fuzz(_ data: UnsafePointer<UInt8>?, _ size: Int) -> CInt {
    let bytes = unsafe input(data, size)
    let value: IETF.RFC.`8949`.Value
    do throws(IETF.RFC.`8949`.Error) {
        value = try Memory.Peak.within(Cardinal(UInt(16_384 + bytes.count * 256))) { () throws(IETF.RFC.`8949`.Error) in
            try IETF.RFC.`8949`.decode(bytes)
        }
    } catch {
        return 0
    }

    do throws(IETF.RFC.`8949`.Error) {
        let written = try IETF.RFC.`8949`.encode(value)
        let again = try IETF.RFC.`8949`.decode(written)
        require(again == value, "a written value reads as another value")
    } catch {
        fatalError("a value that was read is not written and read again: \(error)")
    }

    let sorted: [UInt8]
    do throws(IETF.RFC.`8949`.Error) {
        sorted = try IETF.RFC.`8949`.encode(value, serialization: .deterministic)
    } catch .duplicateKey {
        // Two keys that are maps with the same pairs in another order are one key once sorted.
        return 0
    } catch {
        fatalError("a value that was read is not written sorted: \(error)")
    }
    do throws(IETF.RFC.`8949`.Error) {
        let again = try IETF.RFC.`8949`.decode(sorted)
        let resorted = try IETF.RFC.`8949`.encode(again, serialization: .deterministic)
        require(resorted == sorted, "a value has two deterministic serializations")
    } catch {
        fatalError("a value written sorted is refused: \(error)")
    }
    return 0
}
