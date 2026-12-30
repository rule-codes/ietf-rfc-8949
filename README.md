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
