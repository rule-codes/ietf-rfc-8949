extension IETF.RFC.`8949`.Format {

    public enum Key: Sendable, Hashable {
        case text(String)
        case integer(Int64)
        case other
    }
}
