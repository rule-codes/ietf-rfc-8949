extension IETF.RFC.`8949` {

    @frozen public struct Octet<Value: ~Copyable> {
        public let value: (UInt8) -> Value
        public let octet: (borrowing Value) -> UInt8

        @inlinable
        public init(value: @escaping (UInt8) -> Value, octet: @escaping (borrowing Value) -> UInt8) {
            self.value = value
            self.octet = octet
        }
    }
}
