extension IETF.RFC.`8949`.Reader {

    struct Frames: Sendable {

        private var shallow = InlineArray<4, Frame>(repeating: .tag)

        private var deeper: [Frame] = []

        private(set) var count: UInt = 0
    }
}

extension IETF.RFC.`8949`.Reader.Frames {

    var isEmpty: Bool { count == 0 }

    var last: IETF.RFC.`8949`.Reader.Frame? {
        guard count > 0 else { return nil }
        return count <= 4 ? shallow[Int(count - 1)] : deeper.last
    }

    mutating func append(_ frame: IETF.RFC.`8949`.Reader.Frame) {
        if count < 4 {
            shallow[Int(count)] = frame
        } else {
            deeper.append(frame)
        }
        count += 1
    }

    mutating func popLast() -> IETF.RFC.`8949`.Reader.Frame? {
        guard count > 0 else { return nil }
        let last = count <= 4 ? shallow[Int(count - 1)] : deeper.popLast()
        count -= 1
        return last
    }

    mutating func endItem() {
        while let frame = popLast() {
            if let next = frame.afterItem {
                append(next)
                return
            }
        }
    }
}

extension IETF.RFC.`8949`.Reader.Frames: Swift.Hashable {

    static func == (lhs: Self, rhs: Self) -> Bool {
        guard lhs.count == rhs.count, lhs.deeper == rhs.deeper else { return false }
        for index in 0..<4 where index < lhs.count && lhs.shallow[index] != rhs.shallow[index] { return false }
        return true
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(count)
        for index in 0..<4 where index < count { hasher.combine(shallow[index]) }
        hasher.combine(deeper)
    }
}
