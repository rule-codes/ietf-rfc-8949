extension IETF.RFC.`8949`.Format {

    @frozen public struct Reading {
        @usableFromInline var remaining: UInt64?

        @inlinable init(remaining: UInt64?) { self.remaining = remaining }
    }
}
