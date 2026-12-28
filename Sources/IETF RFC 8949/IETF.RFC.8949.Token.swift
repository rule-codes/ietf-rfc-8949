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
        let payload = number.significandBitPattern
        self =
            if number.isNaN, payload & (1 << 42 - 1) == 0 {
                .half(IETF.RFC.`8949`.Half(bitPattern: (number.sign == .minus ? 0xfc00 : 0x7c00) | UInt16(payload >> 42)))
            } else if number.isNaN, payload & (1 << 29 - 1) == 0 {
                .single(Float(bitPattern: (number.sign == .minus ? 0xff80_0000 : 0x7f80_0000) | UInt32(payload >> 29)))
            } else if number.isNaN {
                .double(number)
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

    static func width(of initial: UInt8) -> UInt8 {
        switch initial & 0x1f {
        case 24: 1
        case 25: 2
        case 26: 4
        case 27: 8
        default: 0
        }
    }

    public init(initial: UInt8, argument bytes: ArraySlice<UInt8>) throws(IETF.RFC.`8949`.Error) {
        try self.init(initial: initial, argument: bytes, at: 0)
    }

    init(initial: UInt8, argument bytes: ArraySlice<UInt8>, at offset: Int) throws(IETF.RFC.`8949`.Error) {
        let information = initial & 0x1f
        let width = Int(Self.width(of: initial))
        guard bytes.count >= width else { throw .truncated(at: offset &+ 1 &+ bytes.count) }
        guard bytes.count == width else { throw .trailingBytes(at: offset &+ 1 &+ width) }
        var argument = UInt64(information)
        switch information {
        case 0..<24:
            break

        case 24...27:
            argument = 0
            for byte in bytes {
                argument = argument << 8 | UInt64(byte)
            }
            if initial == 0xf8, argument < 32 { throw .invalidSimple(UInt8(argument), at: offset) }

        case 28...30:
            throw .reservedAdditionalInformation(Int(information), at: offset)

        default:
            if [0, 1, 6].contains(initial >> 5) { throw .unexpectedIndefinite(at: offset) }
        }
        self.init(initial: initial, argument: argument)
    }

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
                case 25: .half(IETF.RFC.`8949`.Half(bitPattern: UInt16(truncatingIfNeeded: value)))
                case 26: .single(Float(bitPattern: UInt32(truncatingIfNeeded: value)))
                case 27: .double(Double(bitPattern: value))
                case 31: .break
                default: .simple(UInt8(truncatingIfNeeded: value))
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
