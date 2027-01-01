// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "ietf-rfc-8949",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "IETF RFC 8949", targets: ["IETF RFC 8949"]),
        .library(
            name: "IETF RFC 8949 Standard Library Integration",
            targets: ["IETF RFC 8949 Standard Library Integration"]
        ),
        .library(name: "IETF RFC 8949 IETF RFC 3986", targets: ["IETF RFC 8949 IETF RFC 3986"]),
        .library(name: "IETF RFC 8949 IETF RFC 4648", targets: ["IETF RFC 8949 IETF RFC 4648"]),
        .library(name: "IETF RFC 8949 IETF RFC 9562", targets: ["IETF RFC 8949 IETF RFC 9562"]),
        .library(name: "IETF RFC 8949 Tagged", targets: ["IETF RFC 8949 Tagged"]),
        .library(name: "IETF RFC 8949 Text", targets: ["IETF RFC 8949 Text"]),
        .library(name: "IETF RFC 8949 Time", targets: ["IETF RFC 8949 Time"]),
    ],
    traits: [
        .trait(name: "Macros", description: "The tests of what coder's Coded macro derives as CBOR, which take swift-syntax"),
        .trait(name: "IETF_RFC_3986", description: "IETF RFC 8949 IETF RFC 3986, which codes a URI as tagged text"),
        .trait(name: "IETF_RFC_4648", description: "IETF RFC 8949 IETF RFC 4648, which codes Base64 bytes as a byte string"),
        .trait(name: "IETF_RFC_9562", description: "IETF RFC 8949 IETF RFC 9562, which codes a UUID as a byte string"),
        .trait(name: "Tagged", description: "IETF RFC 8949 Tagged, which codes a tagged value as the value"),
        .trait(name: "Text", description: "IETF RFC 8949 Text, which codes a line number"),
        .trait(name: "Time", description: "IETF RFC 8949 Time, which codes an instant as tagged seconds"),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/coder",
            branch: "main",
            traits: [.trait(name: "Macros", condition: .when(traits: ["Macros"]))]
        ),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/ietf-rfc-3986",
            branch: "main",
            traits: [.trait(name: "Coder", condition: .when(traits: ["IETF_RFC_3986"]))]
        ),
        .package(
            url: "https://github.com/rule-codes/ietf-rfc-4648",
            branch: "main",
            traits: [.trait(name: "Coder", condition: .when(traits: ["IETF_RFC_4648"]))]
        ),
        .package(
            url: "https://github.com/rule-codes/ietf-rfc-9562",
            branch: "main",
            traits: [.trait(name: "Coder", condition: .when(traits: ["IETF_RFC_9562"]))]
        ),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/text", branch: "main"),
        .package(url: "https://github.com/rule-codes/time", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "IETF RFC 8949",
            dependencies: [
                .product(name: "IETF RFC", package: "ietf-rfc"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Coder", package: "coder"),
                .product(name: "Byte", package: "byte"),
            ]
        ),
        .target(
            name: "IETF RFC 8949 Standard Library Integration",
            dependencies: [
                .target(name: "IETF RFC 8949")
            ]
        ),
        .target(
            name: "IETF RFC 8949 IETF RFC 3986",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["IETF_RFC_3986"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["IETF_RFC_3986"])),
            ]
        ),
        .target(
            name: "IETF RFC 8949 IETF RFC 4648",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["IETF_RFC_4648"])),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648", condition: .when(traits: ["IETF_RFC_4648"])),
            ]
        ),
        .target(
            name: "IETF RFC 8949 IETF RFC 9562",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["IETF_RFC_9562"])),
            ]
        ),
        .target(
            name: "IETF RFC 8949 Tagged",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["Tagged"])),
            ]
        ),
        .target(
            name: "IETF RFC 8949 Text",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .product(name: "Text", package: "text", condition: .when(traits: ["Text"])),
            ]
        ),
        .target(
            name: "IETF RFC 8949 Time",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .product(name: "Time", package: "time", condition: .when(traits: ["Time"])),
            ]
        ),
        .testTarget(
            name: "IETF RFC 8949 Tests",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .product(name: "IETF RFC", package: "ietf-rfc"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Coder", package: "coder"),
                .product(name: "Coder Format Macros", package: "coder", condition: .when(traits: ["Macros"])),
                .product(name: "Coder Macros", package: "coder", condition: .when(traits: ["Macros"])),
                .product(name: "Coder Test Support", package: "coder"),
                .product(name: "Random", package: "random"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
        .testTarget(
            name: "IETF RFC 8949 IETF RFC 3986 Tests",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .target(name: "IETF RFC 8949 IETF RFC 3986"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["IETF_RFC_3986"])),
            ]
        ),
        .testTarget(
            name: "IETF RFC 8949 IETF RFC 4648 Tests",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .target(name: "IETF RFC 8949 IETF RFC 4648"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["IETF_RFC_4648"])),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648", condition: .when(traits: ["IETF_RFC_4648"])),
            ]
        ),
        .testTarget(
            name: "IETF RFC 8949 IETF RFC 9562 Tests",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .target(name: "IETF RFC 8949 IETF RFC 9562"),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["IETF_RFC_9562"])),
            ]
        ),
        .testTarget(
            name: "IETF RFC 8949 Tagged Tests",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .target(name: "IETF RFC 8949 Tagged"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Tagged"])),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["Tagged"])),
            ]
        ),
        .testTarget(
            name: "IETF RFC 8949 Text Tests",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .target(name: "IETF RFC 8949 Text"),
                .product(name: "Text", package: "text", condition: .when(traits: ["Text"])),
            ]
        ),
        .testTarget(
            name: "IETF RFC 8949 Time Tests",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .target(name: "IETF RFC 8949 Time"),
                .product(name: "Time", package: "time", condition: .when(traits: ["Time"])),
            ]
        ),
        .testTarget(
            name: "IETF RFC 8949 Standard Library Integration Tests",
            dependencies: [
                .target(name: "IETF RFC 8949"),
                .target(name: "IETF RFC 8949 Standard Library Integration"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
