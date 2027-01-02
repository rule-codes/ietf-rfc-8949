One annotation reads and writes a type as CBOR, on the bytes and without a tree in between. It needs coder with `traits: ["Macros"]` and its product `Coder Format Macros`.

```swift
import Coder_Format_Macros
import Coder_Macros
import IETF_RFC_8949

@Coded(IETF.RFC.`8949`.Format.self, nulls: .omitted)
struct Key: IETF.RFC.`8949`.Coded {
    @Named("kty", number: 1) var type: Int
    @Named("crv", number: -1) var curve: Int?
}

let bytes = try Key.write(Key(type: 1, curve: 6))
let key = try Key.read(bytes.span)
```

An enum is its raw value, or else its case: `case nothing` is the text `nothing`, and `case circle(radius: Double)` a map from `circle` to a map of its values. `@Named("ES256", number: -7)` writes the case as the number.

A type that is JSON too takes `@Coded` from the product `JSON Macros` of json, written the same way.
