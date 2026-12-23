import IETF_RFC_8949

extension IETF.RFC.`8949`.Representation {

    enum Form: Sendable {

        case item(
            encode: @Sendable (Any) -> IETF.RFC.`8949`.Value?,
            decode: @Sendable (IETF.RFC.`8949`.Value) -> Any?
        )

        case tag(UInt64)
    }
}
