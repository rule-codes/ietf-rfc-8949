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
    ],
    traits: [
        .trait(name: "Macros", description: "The tests of what coder's Coded macro derives as CBOR, which take swift-syntax")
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
        .testTarget(
            name: "IETF RFC 8949 Tests",
            dependencies: [
                .target(name: "IETF RFC 8949"),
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
