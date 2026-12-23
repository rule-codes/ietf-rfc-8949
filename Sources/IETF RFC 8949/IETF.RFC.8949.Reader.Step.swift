extension IETF.RFC.`8949`.Reader {

    public enum Step: Sendable, Hashable {

        case token(IETF.RFC.`8949`.Token)

        case content(ArraySlice<UInt8>)

        case more
    }
}
