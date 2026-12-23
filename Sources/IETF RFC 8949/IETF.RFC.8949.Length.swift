extension IETF.RFC.`8949` {

    public enum Length: Sendable, Hashable {

        case definite(Argument)

        case indefinite
    }
}

extension IETF.RFC.`8949`.Length {

    var information: UInt8 {
        switch self {
        case .definite(let argument): argument.information
        case .indefinite: 31
        }
    }

    var value: UInt64 {
        switch self {
        case .definite(let argument): argument.value
        case .indefinite: 0
        }
    }
}
