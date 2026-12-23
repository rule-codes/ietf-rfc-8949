import IETF_RFC_8949

extension IETF.RFC.`8949`.Value {

    struct Step {

        let stringValue: String

        let intValue: Int?
    }
}

extension IETF.RFC.`8949`.Value.Step: CodingKey {

    init?(stringValue: String) {
        self.init(stringValue: stringValue, intValue: nil)
    }

    init?(intValue: Int) {
        self = .index(intValue)
    }
}

extension IETF.RFC.`8949`.Value.Step {

    static let `super` = Self(stringValue: "super", intValue: nil)

    static func index(_ index: Int) -> Self {
        Self(stringValue: "\(index)", intValue: index)
    }
}
