extension IETF.RFC.`8949`.Reader {

    struct Frames: Sendable {

        private var shallow = InlineArray<4, Frame>(repeating: .tag)

        private var deeper: [Frame] = []

        private(set) var count = 0
    }
}

extension IETF.RFC.`8949`.Reader.Frames {

    var isEmpty: Bool { count == 0 }

    var last: IETF.RFC.`8949`.Reader.Frame? {
        get { (0..<count).last.map { self[$0] } }
        set {
            guard let newValue, !isEmpty else { return }
            if count > shallow.count {
                deeper[deeper.endIndex - 1] = newValue
            } else {
                shallow[count - 1] = newValue
            }
        }
    }

    mutating func append(_ frame: IETF.RFC.`8949`.Reader.Frame) {
        if count < shallow.count {
            shallow[count] = frame
        } else {
            deeper.append(frame)
        }
        count += 1
    }

    mutating func removeLast() {
        precondition(!isEmpty)
        if count > shallow.count { deeper.removeLast() }
        count -= 1
    }

    private subscript(index: Int) -> IETF.RFC.`8949`.Reader.Frame {
        index < shallow.count ? shallow[index] : deeper[index - shallow.count]
    }
}

extension IETF.RFC.`8949`.Reader.Frames: Swift.Hashable {

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.count == rhs.count && (0..<lhs.count).allSatisfy { lhs[$0] == rhs[$0] }
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(count)
        for index in 0..<count { hasher.combine(self[index]) }
    }
}
