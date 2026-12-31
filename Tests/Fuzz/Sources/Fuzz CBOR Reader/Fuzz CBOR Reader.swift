import Fuzz_Support
import IETF_RFC_8949
import Memory_Peak_Test_Support

/// What a reader gives for a sequence of items: its tokens, with the pieces of one string joined.
struct Reading: Equatable {

    enum Part: Equatable {
        case token(IETF.RFC.`8949`.Token)
        case content([UInt8])
    }

    var parts: [Part] = []

    var error: IETF.RFC.`8949`.Error?

    var isAtEnd = false

    /// Reads `bytes`, which arrive `piece` at a time.
    init(_ bytes: [UInt8], piece: Int) {
        var reader = IETF.RFC.`8949`.Reader()
        var start = 0
        do throws(IETF.RFC.`8949`.Error) {
            while true {
                switch try reader.next() {
                case .token(let token):
                    parts.append(.token(token))

                case .content(let content):
                    require(!content.isEmpty, "the reader gives an empty piece of a string")
                    if case .content(let earlier) = parts.last {
                        parts[parts.count - 1] = .content(earlier + content)
                    } else {
                        parts.append(.content(Array(content)))
                    }

                case .more:
                    guard start < bytes.count else {
                        isAtEnd = reader.isAtEnd
                        return
                    }
                    let end = min(bytes.count, start + piece)
                    reader.append(bytes[start..<end])
                    start = end
                }
            }
        } catch {
            self.error = error
        }
    }

    /// The bytes of the tokens in their shortest form.
    var written: [UInt8] {
        var bytes: [UInt8] = []
        for part in parts {
            switch part {
            case .token(let token): IETF.RFC.`8949`.append(head: token, to: &bytes)
            case .content(let content): bytes += content
            }
        }
        return bytes
    }
}

/// Reads a sequence of items as tokens. The size of the pieces in which the bytes arrive, given by the first byte,
/// changes nothing, and what was read is written and read again as the same tokens.
@c(LLVMFuzzerTestOneInput)
public func fuzz(_ data: UnsafePointer<UInt8>?, _ size: Int) -> CInt {
    let given = unsafe input(data, size)
    guard let first = given.first else { return 0 }
    let bytes = Array(given.dropFirst())
    let whole = Memory.Peak.within(Cardinal(UInt(16_384 + bytes.count * 256))) { Reading(bytes, piece: max(bytes.count, 1)) }
    let pieces = Memory.Peak.within(Cardinal(UInt(16_384 + bytes.count * 256))) { Reading(bytes, piece: Int(first % 32) + 1) }
    require(pieces == whole, "bytes in pieces are read as other tokens: \(pieces) and \(whole)")

    let again = Reading(whole.written, piece: max(bytes.count, 1))
    require(again.parts == whole.parts, "written tokens are read as other tokens")
    require(!whole.isAtEnd || again.isAtEnd, "written items are read as unfinished")

    if whole.isAtEnd, !bytes.isEmpty {
        var decoder = IETF.RFC.`8949`.Decoder(bytes)
        do throws(IETF.RFC.`8949`.Error) {
            while !decoder.isAtEnd { _ = try decoder.decode() }
        } catch .duplicateKey, .invalidUTF8 {
            // The reader gives keys and text as they stand; only the tree has the pairs of a map.
        } catch {
            fatalError("the tree refuses what the reader accepts: \(error)")
        }
    }
    return 0
}
