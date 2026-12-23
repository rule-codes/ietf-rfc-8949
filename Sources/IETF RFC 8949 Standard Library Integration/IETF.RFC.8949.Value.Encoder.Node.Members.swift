import IETF_RFC_8949

extension IETF.RFC.`8949`.Value.Encoder.Node {

    final class Members {

        private(set) var nodes: [(key: any CodingKey, node: IETF.RFC.`8949`.Value.Encoder.Node)] = []

        private var index: [String: Int] = [:]
    }
}

extension IETF.RFC.`8949`.Value.Encoder.Node.Members {

    func node(for key: some CodingKey) -> IETF.RFC.`8949`.Value.Encoder.Node {
        if let position = index[key.stringValue] { return nodes[position].node }
        let node = IETF.RFC.`8949`.Value.Encoder.Node()
        index[key.stringValue] = nodes.count
        nodes.append((key, node))
        return node
    }
}
