extension IETF.RFC.`8949` {

    @frozen public enum Container: Sendable, Hashable {
        case array
        case map
    }
}
