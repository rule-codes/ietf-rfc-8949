public import IETF_RFC_8949

extension IETF.RFC.`8949` {

    public struct Representation: Sendable {

        let type: ObjectIdentifier

        let form: Form
    }
}

extension IETF.RFC.`8949`.Representation {

    public init<T>(
        _ type: T.Type,
        encode: @escaping @Sendable (T) -> IETF.RFC.`8949`.Value?,
        decode: @escaping @Sendable (IETF.RFC.`8949`.Value) -> T?
    ) {
        self.type = ObjectIdentifier(type)
        self.form = .item(
            encode: { value in (value as? T).flatMap(encode) },
            decode: { item in decode(item).map { $0 as Any } }
        )
    }

    public static func tagged<T>(_ type: T.Type, _ tag: UInt64) -> Self {
        Self(type: ObjectIdentifier(type), form: .tag(tag))
    }
}
