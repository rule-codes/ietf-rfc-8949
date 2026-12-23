extension IETF.RFC.`8949` {

    public enum Token: Sendable {

        case unsigned(Argument)

        case negative(Argument)

        case bytes(Length)

        case text(Length)

        case array(Length)

        case map(Length)

        case tag(Argument)

        case simple(UInt8)

        case half(Half)

        case single(Float)

        case double(Double)

        case `break`
    }
}

extension IETF.RFC.`8949`.Token {

    public init(shortest number: Double) {
        self =
            if number.isNaN {
                .half(IETF.RFC.`8949`.Half(bitPattern: 0x7e00))
            } else if let half = IETF.RFC.`8949`.Half(exactly: number) {
                .half(half)
            } else if Double(Float(number)).bitPattern == number.bitPattern {
                .single(Float(number))
            } else {
                .double(number)
            }
    }
}

extension IETF.RFC.`8949`.Token {

    init(initial: UInt8, argument value: UInt64) {
        let information = initial & 0x1f
        let argument = IETF.RFC.`8949`.Argument(information: information, value: value)
        let length: IETF.RFC.`8949`.Length = information == 31 ? .indefinite : .definite(argument)
        self =
            switch initial >> 5 {
            case 0: .unsigned(argument)
            case 1: .negative(argument)
            case 2: .bytes(length)
            case 3: .text(length)
            case 4: .array(length)
            case 5: .map(length)
            case 6: .tag(argument)

            default:
                switch information {
                case 25: .half(IETF.RFC.`8949`.Half(bitPattern: UInt16(value)))
                case 26: .single(Float(bitPattern: UInt32(value)))
                case 27: .double(Double(bitPattern: value))
                case 31: .break
                default: .simple(UInt8(value))
                }
            }
    }

    var head: (initial: UInt8, argument: UInt64) {
        switch self {
        case .unsigned(let argument): (argument.information, argument.value)
        case .negative(let argument): (1 << 5 | argument.information, argument.value)
        case .bytes(let length): (2 << 5 | length.information, length.value)
        case .text(let length): (3 << 5 | length.information, length.value)
        case .array(let length): (4 << 5 | length.information, length.value)
        case .map(let length): (5 << 5 | length.information, length.value)
        case .tag(let argument): (6 << 5 | argument.information, argument.value)
        case .simple(let simple): (7 << 5 | min(simple, 24), UInt64(simple))
        case .half(let half): (7 << 5 | 25, UInt64(half.bitPattern))
        case .single(let number): (7 << 5 | 26, UInt64(number.bitPattern))
        case .double(let number): (7 << 5 | 27, number.bitPattern)
        case .break: (0xff, 0)
        }
    }
}

extension IETF.RFC.`8949`.Token: Swift.Equatable {

    public static func == (lhs: Self, rhs: Self) -> Bool { lhs.head == rhs.head }
}

extension IETF.RFC.`8949`.Token: Swift.Hashable {

    public func hash(into hasher: inout Hasher) {
        let head = head
        hasher.combine(head.initial)
        hasher.combine(head.argument)
    }
}
