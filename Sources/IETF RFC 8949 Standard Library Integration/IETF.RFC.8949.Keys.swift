public import IETF_RFC_8949

extension IETF.RFC.`8949` {

    public enum Keys: Sendable, Hashable {

        case text

        case integers
    }
}

extension IETF.RFC.`8949`.Keys {

    func item(for key: some CodingKey) -> IETF.RFC.`8949`.Value {
        guard self == .integers, let integer = key.intValue, integer.isSpelled(by: key) else {
            return .text(key.stringValue)
        }
        return integer.item
    }

    func key<Key: CodingKey>(_ type: Key.Type, for item: IETF.RFC.`8949`.Value) -> Key? {
        if case .text(let text) = item { return Key(stringValue: text) }
        return item.integer.flatMap(Int.init(exactly:)).flatMap(Key.init(intValue:))
    }
}

extension Int {

    fileprivate func isSpelled(by key: some CodingKey) -> Bool {
        Int(key.stringValue) == nil || key.stringValue == "\(self)"
    }
}
