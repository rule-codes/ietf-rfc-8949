extension IETF.RFC.`8949` {

    public struct Argument: Sendable, Hashable {

        public let value: UInt64

        public let width: Width

        public init(_ value: UInt64) {
            self.value = value
            self.width = Width(shortest: value)
        }

        public init?(_ value: UInt64, width: Width) {
            guard value <= width.limit else { return nil }
            self.value = value
            self.width = width
        }
    }
}

extension IETF.RFC.`8949`.Argument {

    init(information: UInt8, value: UInt64) {
        self.value = value
        self.width =
            switch information {
            case 24: .one
            case 25: .two
            case 26: .four
            case 27: .eight
            default: .immediate
            }
    }

    var information: UInt8 {
        switch width {
        case .immediate: UInt8(truncatingIfNeeded: value)
        case .one: 24
        case .two: 25
        case .four: 26
        case .eight: 27
        }
    }
}
