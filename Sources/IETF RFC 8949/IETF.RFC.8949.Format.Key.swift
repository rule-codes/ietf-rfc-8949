extension IETF.RFC.`8949`.Format {

    public enum Key: Sendable, Hashable {
        case text(String)
        case integer(Int64)
        case other
    }
}

extension IETF.RFC.`8949`.Format.Key: CustomStringConvertible {

    public var description: String {
        switch self {
        case .text(let text): text
        case .integer(let number): "\(number)"
        case .other: "a key that is no text or integer"
        }
    }
}
