extension IETF.RFC.`8949` {

    public struct Half: Sendable, Hashable {

        public let bitPattern: UInt16

        public init(bitPattern: UInt16) {
            self.bitPattern = bitPattern
        }
    }
}

extension IETF.RFC.`8949`.Half {

    public init?(exactly value: Double) {
        let sign: UInt16 = value.sign == .minus ? 0x8000 : 0
        let magnitude = value.magnitude
        let candidate: UInt16
        if magnitude == 0 {
            candidate = sign
        } else if magnitude == .infinity {
            candidate = sign | 0x7c00
        } else if value.isNaN || magnitude.exponent > 15 {
            return nil
        } else if magnitude.exponent >= -14 {
            guard let mantissa = UInt16(exactly: (magnitude.significand - 1) * 1024) else { return nil }
            candidate = sign | UInt16(magnitude.exponent + 15) << 10 | mantissa
        } else {
            guard let mantissa = UInt16(exactly: magnitude * 0x1p24) else { return nil }
            candidate = sign | mantissa
        }
        self.init(bitPattern: candidate)
    }
}

extension Swift.Double {

    public init(_ half: IETF.RFC.`8949`.Half) {
        let exponent = Int(half.bitPattern >> 10 & 0x1f)
        let mantissa = half.bitPattern & 0x3ff
        let sign: FloatingPointSign = half.bitPattern & 0x8000 == 0 ? .plus : .minus
        self =
            switch exponent {
            case 0:
                Double(sign: sign, exponent: -24, significand: Double(mantissa))

            case 31:
                Double(bitPattern: (sign == .minus ? 1 << 63 : 0) | 0x7ff0_0000_0000_0000 | UInt64(mantissa) << 42)

            default:
                Double(sign: sign, exponent: exponent - 25, significand: Double(mantissa) + 1024)
            }
    }
}

extension Swift.Double {

    init(widening single: Float) {
        guard single.isNaN else {
            self = Double(single)
            return
        }
        let sign: UInt64 = single.sign == .minus ? 1 << 63 : 0
        self = Double(bitPattern: sign | 0x7ff0_0000_0000_0000 | UInt64(single.significandBitPattern) << 29)
    }
}
