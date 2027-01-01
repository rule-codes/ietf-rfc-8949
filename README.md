# ietf-rfc-8949

An independent implementation of IETF RFC 8949. Not affiliated with, endorsed by or certified by the IETF.

Use this package to read or write CBOR, the binary data format of RFC 8949 that WebAuthn, COSE and CTAP are built on.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/ietf-rfc-8949", branch: "main")`
- `.product(name: "IETF RFC 8949", package: "ietf-rfc-8949")`
- `.product(name: "IETF RFC 8949 Standard Library Integration", package: "ietf-rfc-8949")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Start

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

## Products

- `IETF RFC 8949` (library)
- `IETF RFC 8949 Standard Library Integration` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### IETF_RFC_8949

- `IETF.RFC.8949` (enum)
- `IETF.RFC.8949.Argument` (struct)
- `IETF.RFC.8949.Decoder` (struct)
- `IETF.RFC.8949.Error` (enum)
- `IETF.RFC.8949.Half` (struct)
- `IETF.RFC.8949.Length` (enum)
- `IETF.RFC.8949.Pair` (struct)
- `IETF.RFC.8949.Reader` (struct)
- `IETF.RFC.8949.Reader.Step` (enum)
- `IETF.RFC.8949.Serialization` (enum)
- `IETF.RFC.8949.Token` (enum)
- `IETF.RFC.8949.Value` (enum)
- `IETF.RFC.8949.Width` (enum)

### IETF_RFC_8949_Standard_Library_Integration

- `IETF.RFC.8949.Keys` (enum)
- `IETF.RFC.8949.Representation` (struct)
