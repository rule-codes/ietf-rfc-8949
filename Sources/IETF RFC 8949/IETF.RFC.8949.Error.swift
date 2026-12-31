extension IETF.RFC.`8949` {

    public enum Error: Swift.Error, Equatable {

        case truncated(at: Int)

        case reservedAdditionalInformation(Int, at: Int)

        case unexpectedIndefinite(at: Int)

        case invalidChunk(at: Int)

        case invalidSimple(UInt8, at: Int)

        case invalidUTF8(at: Int)

        case duplicateKey(at: Int)

        case length(at: Int)

        case depth(at: Int)

        case trailingBytes(at: Int)

        case mismatch(expected: String, at: Int)

        case missingKey(String, at: Int)

        case unknownCase(String, at: Int)
    }
}

extension IETF.RFC.`8949`.Error: Swift.Hashable {}
