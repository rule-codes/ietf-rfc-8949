extension IETF.RFC.`8949`.Reader {

    enum Frame: Sendable, Hashable {

        case array(remaining: UInt64)

        case map(remaining: UInt64, isAtValue: Bool)

        case indefiniteArray

        case indefiniteMap(isAtValue: Bool)

        case tag
    }
}

extension IETF.RFC.`8949`.Reader.Frame {

    var isBreakable: Bool {
        switch self {
        case .indefiniteArray, .indefiniteMap(isAtValue: false): true
        default: false
        }
    }

    var afterItem: Self? {
        switch self {
        case .array(let remaining): remaining == 1 ? nil : .array(remaining: remaining - 1)
        case .map(let remaining, isAtValue: false): .map(remaining: remaining, isAtValue: true)
        case .map(let remaining, isAtValue: true): remaining == 1 ? nil : .map(remaining: remaining - 1, isAtValue: false)
        case .indefiniteArray: self
        case .indefiniteMap(let isAtValue): .indefiniteMap(isAtValue: !isAtValue)
        case .tag: nil
        }
    }
}
