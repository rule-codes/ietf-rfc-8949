public import Coder

extension Coder::Coder.Text: IETF.RFC.`8949`.Coded where Value: IETF.RFC.`8949`.Coded {

    public static func parse(_ input: inout IETF.RFC.`8949`.Stream) throws(IETF.RFC.`8949`.Error) -> Coder::Coder.Text<Value> {
        Coder::Coder.Text(try input.text(), read: value)
    }

    private static func value(_ text: String) throws(IETF.RFC.`8949`.Error) -> Value {
        let item = try String.write(text)
        do throws(IETF.RFC.`8949`.Error) {
            return try Value.read(item.span)
        } catch {
            guard let number = try number(text) else { throw error }
            return try Value.read(number.span)
        }
    }

    public static func serialize(_ output: borrowing Coder::Coder.Text<Value>, into buffer: inout IETF.RFC.`8949`.Writer) throws(IETF.RFC.`8949`.Error) {
        buffer.append(text: output.text)
    }

    private static func number(_ text: String) throws(IETF.RFC.`8949`.Error) -> [UInt8]? {
        let digits = text.utf8.first == UInt8(ascii: "-") ? text.utf8.dropFirst() : text.utf8[...]
        let isDigit = { (byte: UInt8) in (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte) }
        let whole = digits.prefix(while: isDigit)
        guard !whole.isEmpty, whole.count == 1 || whole.first != UInt8(ascii: "0"), digits.last.map(isDigit) == true,
            digits.dropFirst(whole.count).allSatisfy({ isDigit($0) || ".eE+-".utf8.contains($0) }),
            !text.utf8.contains(UInt8(ascii: ".")) || digits.split(separator: UInt8(ascii: "."), omittingEmptySubsequences: false).dropFirst().allSatisfy({ $0.first.map(isDigit) == true })
        else { return nil }
        if let integer = Int128(text) { return try Int128.write(integer) }
        if let integer = UInt128(text) { return try UInt128.write(integer) }
        guard let double = Double(text), double.isFinite else { return nil }
        if let integer = Int128(exactly: double) { return try Int128.write(integer) }
        return try Double.write(double)
    }
}
