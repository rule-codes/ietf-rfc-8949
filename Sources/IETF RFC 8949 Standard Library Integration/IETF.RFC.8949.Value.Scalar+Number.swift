import IETF_RFC_8949

extension FixedWidthInteger {

    var item: IETF.RFC.`8949`.Value {
        let isNegative = self < 0
        let magnitude = UInt128(truncatingIfNeeded: isNegative ? ~self : self)
        if let argument = UInt64(exactly: magnitude) {
            return isNegative ? .negative(argument) : .unsigned(argument)
        }
        return .tagged(isNegative ? 3 : 2, .bytes(magnitude.digits))
    }

    static func read(_ item: IETF.RFC.`8949`.Value) throws(IETF.RFC.`8949`.Value.Refusal) -> Self {
        let number: Self? =
            switch item {
            case .unsigned(let argument): Self(exactly: argument)
            case .negative(let argument): Self(exactly: ~Int128(argument))
            case .tagged(2, .bytes(let digits)): UInt128(digits: digits).flatMap(Self.init(exactly:))

            case .tagged(3, .bytes(let digits)):
                UInt128(digits: digits).flatMap(Int128.init(exactly:)).flatMap { Self(exactly: ~$0) }

            default: throw .kind
            }
        guard let number else { throw .range }
        return number
    }
}

extension BinaryFloatingPoint {

    static func read(_ item: IETF.RFC.`8949`.Value) throws(IETF.RFC.`8949`.Value.Refusal) -> Self {
        let number: Self? =
            switch item {
            case .float(let number): number.isNaN ? .nan : Self(exactly: number)
            case .unsigned(let argument): Self(exactly: argument)
            case .negative(let argument): Self(exactly: ~Int128(argument))
            default: throw .kind
            }
        guard let number else { throw .range }
        return number
    }
}

extension Double: IETF.RFC.`8949`.Value.Scalar {

    var item: IETF.RFC.`8949`.Value { .float(self) }
}

extension Float: IETF.RFC.`8949`.Value.Scalar {

    var item: IETF.RFC.`8949`.Value { .float(Double(self)) }
}

extension Int: IETF.RFC.`8949`.Value.Scalar {}
extension Int8: IETF.RFC.`8949`.Value.Scalar {}
extension Int16: IETF.RFC.`8949`.Value.Scalar {}
extension Int32: IETF.RFC.`8949`.Value.Scalar {}
extension Int64: IETF.RFC.`8949`.Value.Scalar {}
extension Int128: IETF.RFC.`8949`.Value.Scalar {}
extension UInt: IETF.RFC.`8949`.Value.Scalar {}
extension UInt8: IETF.RFC.`8949`.Value.Scalar {}
extension UInt16: IETF.RFC.`8949`.Value.Scalar {}
extension UInt32: IETF.RFC.`8949`.Value.Scalar {}
extension UInt64: IETF.RFC.`8949`.Value.Scalar {}
extension UInt128: IETF.RFC.`8949`.Value.Scalar {}
