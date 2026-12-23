import IETF_RFC_8949

extension IETF.RFC.`8949`.Value.Encoder.Node {

    enum State {

        case empty

        case item(IETF.RFC.`8949`.Value)

        case tagged(UInt64, IETF.RFC.`8949`.Value.Encoder.Node)

        case array(Elements)

        case map(Members)
    }
}
