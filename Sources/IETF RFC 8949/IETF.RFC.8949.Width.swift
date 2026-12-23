extension IETF.RFC.`8949` {

    public enum Width: Sendable, Hashable {

        case immediate

        case one

        case two

        case four

        case eight
    }
}

extension IETF.RFC.`8949`.Width {

    init(shortest value: UInt64) {
        self =
            switch value {
            case 0..<24: .immediate
            case 24...0xff: .one
            case 0x100...0xffff: .two
            case 0x1_0000...0xffff_ffff: .four
            default: .eight
            }
    }

    var limit: UInt64 {
        switch self {
        case .immediate: 23
        case .one: 0xff
        case .two: 0xffff
        case .four: 0xffff_ffff
        case .eight: .max
        }
    }
}
