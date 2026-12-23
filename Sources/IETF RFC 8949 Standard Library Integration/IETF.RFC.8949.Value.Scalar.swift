import IETF_RFC_8949

extension IETF.RFC.`8949`.Value {

    protocol Scalar {

        var item: IETF.RFC.`8949`.Value { get }

        static func read(_ item: IETF.RFC.`8949`.Value) throws(Refusal) -> Self
    }
}

extension Bool: IETF.RFC.`8949`.Value.Scalar {

    var item: IETF.RFC.`8949`.Value { .bool(self) }

    static func read(_ item: IETF.RFC.`8949`.Value) throws(IETF.RFC.`8949`.Value.Refusal) -> Self {
        guard case .bool(let flag) = item else { throw .kind }
        return flag
    }
}

extension String: IETF.RFC.`8949`.Value.Scalar {

    var item: IETF.RFC.`8949`.Value { .text(self) }

    static func read(_ item: IETF.RFC.`8949`.Value) throws(IETF.RFC.`8949`.Value.Refusal) -> Self {
        guard case .text(let text) = item else { throw .kind }
        return text
    }
}

extension RangeReplaceableCollection<UInt8> {

    var item: IETF.RFC.`8949`.Value { .bytes(Array(self)) }

    static func read(_ item: IETF.RFC.`8949`.Value) throws(IETF.RFC.`8949`.Value.Refusal) -> Self {
        guard case .bytes(let bytes) = item else { throw .kind }
        return Self(bytes)
    }
}

extension Array: IETF.RFC.`8949`.Value.Scalar where Element == UInt8 {}
extension ContiguousArray: IETF.RFC.`8949`.Value.Scalar where Element == UInt8 {}
