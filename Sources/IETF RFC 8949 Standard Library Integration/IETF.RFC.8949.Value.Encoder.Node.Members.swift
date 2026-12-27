import IETF_RFC_8949

extension IETF.RFC.`8949`.Value.Encoder.Node {

    final class Members {

        private(set) var nodes: [(key: any CodingKey, node: IETF.RFC.`8949`.Value.Encoder.Node)] = []

        private var index: [IETF.RFC.`8949`.Value: IETF.RFC.`8949`.Value.Encoder.Node] = [:]
    }
}

extension IETF.RFC.`8949`.Value.Encoder.Node.Members {

    func node(for key: some CodingKey) -> IETF.RFC.`8949`.Value.Encoder.Node {
        let name = IETF.RFC.`8949`.Value.text(key.stringValue)
        if let node = index[name] { return node }
        let node = IETF.RFC.`8949`.Value.Encoder.Node()
        index[name] = node
        nodes.append((key, node))
        return node
    }
}
