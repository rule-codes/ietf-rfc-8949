public import Byte
public import Cardinal

extension IETF.RFC.`8949`.Coded where Self: FixedWidthInteger {

    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Self {
        let start = input.offset
        let value: Self? =
            switch try input.token() {
            case .unsigned(let argument): Self(exactly: argument.value)
            case .negative(let argument): Self(exactly: ~Int128(argument.value))
            case .tag(let tag) where tag.value == 2: UInt128(digits: try input.bytestring()).flatMap(Self.init(exactly:))
            case .tag(let tag) where tag.value == 3: UInt128(digits: try input.bytestring()).flatMap(Int128.init(exactly:)).flatMap { Self(exactly: ~$0) }
            default: nil
            }
        guard let value else { throw .mismatch(expected: "\(Self.self)", at: start) }
        return value
    }

    public static func serialize(_ output: borrowing Self, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        let value = copy output
        let magnitude = UInt128(truncatingIfNeeded: value < 0 ? ~value : value)
        guard let argument = UInt64(exactly: magnitude) else {
            buffer.append(.tag(.init(value < 0 ? 3 : 2)))
            return buffer.append(bytes: magnitude.digits)
        }
        buffer.append(value < 0 ? .negative(.init(argument)) : .unsigned(.init(argument)))
    }
}

extension UInt128 {

    package init?(digits: [UInt8]) {
        let digits = digits.drop { $0 == 0 }
        guard digits.count <= Self.bitWidth / 8 else { return nil }
        self = digits.reduce(0) { $0 << 8 | Self($1) }
    }

    package var digits: [UInt8] {
        Array(stride(from: 120, through: 0, by: -8).lazy.map { UInt8(truncatingIfNeeded: self >> $0) }.drop { $0 == 0 })
    }
}

extension Int: IETF.RFC.`8949`.Coded {}
extension Int8: IETF.RFC.`8949`.Coded {}
extension Int16: IETF.RFC.`8949`.Coded {}
extension Int32: IETF.RFC.`8949`.Coded {}
extension Int64: IETF.RFC.`8949`.Coded {}
extension Int128: IETF.RFC.`8949`.Coded {}
extension UInt: IETF.RFC.`8949`.Coded {}
extension UInt8: IETF.RFC.`8949`.Coded {}
extension UInt16: IETF.RFC.`8949`.Coded {}
extension UInt32: IETF.RFC.`8949`.Coded {}
extension UInt64: IETF.RFC.`8949`.Coded {}
extension UInt128: IETF.RFC.`8949`.Coded {}

extension IETF.RFC.`8949`.Coded where Self: BinaryFloatingPoint {

    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Self {
        let start = input.offset
        let value: Self? =
            switch try input.token() {
            case .half(let half): Self(number: Double(half))
            case .single(let single): Self(number: Double(widening: single))
            case .double(let double): Self(number: double)
            case .unsigned(let argument): Self(exactly: argument.value)
            case .negative(let argument): Self(exactly: ~Int128(argument.value))
            default: nil
            }
        guard let value else { throw .mismatch(expected: "\(Self.self)", at: start) }
        return value
    }

    public static func serialize(_ output: borrowing Self, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        buffer.append(IETF.RFC.`8949`.Token(shortest: Double(copy output)))
    }
}

extension BinaryFloatingPoint {

    fileprivate init?(number: Double) {
        if number.isNaN { self.init(number) } else { self.init(exactly: number) }
    }
}

extension Double: IETF.RFC.`8949`.Coded {}
extension Float: IETF.RFC.`8949`.Coded {}
#if !((os(macOS) || targetEnvironment(macCatalyst)) && arch(x86_64))
    extension Float16: IETF.RFC.`8949`.Coded {}
#endif

extension Cardinal: IETF.RFC.`8949`.Coded {

    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Cardinal { Cardinal(try UInt.parse(&input)) }

    public static func serialize(_ output: borrowing Cardinal, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        try UInt.serialize(UInt(copy output), into: &buffer)
    }
}

extension IETF.RFC.`8949`.Coded where Self: RawRepresentable {

    @inlinable
    internal static func raw(_ value: Self) -> RawValue { value.rawValue }
}

extension IETF.RFC.`8949`.Coded where Self: RawRepresentable, RawValue: IETF.RFC.`8949`.Coded {

    @inlinable
    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Self {
        let start = input.offset
        guard let value = Self(rawValue: try RawValue.parse(&input)) else { throw .mismatch(expected: "\(Self.self)", at: start) }
        return value
    }

    @inlinable
    public static func serialize(_ output: borrowing Self, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        try RawValue.serialize(raw(copy output), into: &buffer)
    }
}

extension Bool: IETF.RFC.`8949`.Coded {

    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Bool {
        let start = input.offset
        switch try input.token() {
        case .simple(20): return false
        case .simple(21): return true
        default: throw .mismatch(expected: "Bool", at: start)
        }
    }

    public static func serialize(_ output: borrowing Bool, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        buffer.append(.simple(copy output ? 21 : 20))
    }
}

extension String: IETF.RFC.`8949`.Coded {

    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> String { try input.text() }

    public static func serialize(_ output: borrowing String, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        buffer.append(text: copy output)
    }
}

extension Byte: IETF.RFC.`8949`.Coded {

    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Byte { Byte(try UInt8.parse(&input)) }

    public static func serialize(_ output: borrowing Byte, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        try UInt8.serialize((copy output).underlying, into: &buffer)
    }

    @inlinable
    public static var octet: IETF.RFC.`8949`.Octet<Byte>? { .init(value: { Byte($0) }, octet: { (copy $0).underlying }) }
}

extension Array: IETF.RFC.`8949`.Coded where Element: IETF.RFC.`8949`.Coded {

    @inlinable
    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> [Element] {
        if let octet = Element.octet { return try input.bytestring().map(octet.value) }
        var elements: [Element] = []
        var remaining = try input.open(.array)
        while try input.more(&remaining) { elements.append(try Element.parse(&input)) }
        return elements
    }

    @inlinable
    public static func serialize(_ output: borrowing [Element], into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        if let octet = Element.octet { return buffer.append(bytes: (copy output).map { octet.octet($0) }) }
        try buffer.open(.array, count: .init(UInt(output.count)))
        for element in copy output { try Element.serialize(element, into: &buffer) }
        buffer.close()
    }
}

extension Optional: IETF.RFC.`8949`.Coded where Wrapped: IETF.RFC.`8949`.Coded {

    @inlinable
    public static func isNull(_ output: borrowing Wrapped?) -> Bool { copy output == nil }

    @inlinable
    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Wrapped? {
        guard input.isNull else { return try Wrapped.parse(&input) }
        try input.skip()
        return nil
    }

    @inlinable
    public static func serialize(_ output: borrowing Wrapped?, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        guard let value = copy output else { return buffer.append(.simple(22)) }
        try Wrapped.serialize(value, into: &buffer)
    }
}

extension Dictionary: IETF.RFC.`8949`.Coded where Key: IETF.RFC.`8949`.Coded, Value: IETF.RFC.`8949`.Coded {

    @inlinable
    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> [Key: Value] {
        var members: [Key: Value] = [:]
        var remaining = try input.open(.map)
        while try input.more(&remaining) {
            let start = input.offset
            let key = try Key.parse(&input)
            guard members.updateValue(try Value.parse(&input), forKey: key) == nil else { throw .duplicateKey(at: start) }
        }
        return members
    }

    @inlinable
    public static func serialize(_ output: borrowing [Key: Value], into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        var members: [(name: [UInt8], key: Key, value: Value)] = []
        members.reserveCapacity(output.count)
        for (key, value) in copy output { members.append((try Key.write(key), key, value)) }
        members.sort { $0.name.lexicographicallyPrecedes($1.name) }
        try buffer.open(.map, count: .init(UInt(output.count)))
        for (_, key, value) in members {
            try Key.serialize(key, into: &buffer)
            try Value.serialize(value, into: &buffer)
        }
        buffer.close()
    }
}

extension ContiguousArray: IETF.RFC.`8949`.Coded where Element: IETF.RFC.`8949`.Coded {

    @inlinable
    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> ContiguousArray<Element> {
        ContiguousArray(try [Element].parse(&input))
    }

    @inlinable
    public static func serialize(_ output: borrowing ContiguousArray<Element>, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        try [Element].serialize(Array(copy output), into: &buffer)
    }
}

extension Set: IETF.RFC.`8949`.Coded where Element: IETF.RFC.`8949`.Coded {

    @inlinable
    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Set<Element> { Set(try [Element].parse(&input)) }

    @inlinable
    public static func serialize(_ output: borrowing Set<Element>, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        var elements: [(bytes: [UInt8], element: Element)] = []
        elements.reserveCapacity(output.count)
        for element in copy output { elements.append((try Element.write(element), element)) }
        elements.sort { $0.bytes.lexicographicallyPrecedes($1.bytes) }
        try [Element].serialize(elements.map { $0.element }, into: &buffer)
    }
}

extension InlineArray: IETF.RFC.`8949`.Coded where Element: IETF.RFC.`8949`.Coded {

    @inlinable
    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> InlineArray<count, Element> {
        let start = input.offset
        let elements = try [Element].parse(&input)
        guard elements.count == count else { throw .mismatch(expected: "an array of \(count) elements", at: start) }
        return InlineArray { elements[$0] }
    }

    @inlinable
    public static func serialize(_ output: borrowing InlineArray<count, Element>, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        var elements: [Element] = []
        elements.reserveCapacity(count)
        for index in output.indices { elements.append(output[index]) }
        try [Element].serialize(elements, into: &buffer)
    }
}

extension Range: IETF.RFC.`8949`.Coded where Bound: IETF.RFC.`8949`.Coded {

    @inlinable
    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Range<Bound> {
        let start = input.offset
        let ends = try InlineArray<2, Bound>.parse(&input)
        guard ends[0] <= ends[1] else { throw .mismatch(expected: "a lower bound not above the upper bound", at: start) }
        return ends[0]..<ends[1]
    }

    @inlinable
    public static func serialize(_ output: borrowing Range<Bound>, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        try [Bound].serialize([output.lowerBound, output.upperBound], into: &buffer)
    }
}

extension PartialRangeUpTo: IETF.RFC.`8949`.Coded where Bound: IETF.RFC.`8949`.Coded {

    @inlinable
    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> PartialRangeUpTo<Bound> {
        ..<(try InlineArray<1, Bound>.parse(&input))[0]
    }

    @inlinable
    public static func serialize(_ output: borrowing PartialRangeUpTo<Bound>, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        try [Bound].serialize([output.upperBound], into: &buffer)
    }
}
