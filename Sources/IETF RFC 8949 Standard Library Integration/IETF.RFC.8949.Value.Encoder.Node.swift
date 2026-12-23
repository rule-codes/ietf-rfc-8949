import IETF_RFC_8949

extension IETF.RFC.`8949`.Value.Encoder {

    final class Node {

        var state: State = .empty
    }
}

extension IETF.RFC.`8949`.Value.Encoder.Node {

    func array() -> Elements {
        if case .array(let elements) = state { return elements }
        let elements = Elements()
        state = .array(elements)
        return elements
    }

    func map() -> Members {
        if case .map(let members) = state { return members }
        let members = Members()
        state = .map(members)
        return members
    }
}
