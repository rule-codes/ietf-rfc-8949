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
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
    ],
    targets: [
        .target(
            name: "IETF RFC 8949",
            dependencies: [
                .product(name: "IETF RFC", package: "ietf-rfc"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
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
                .product(name: "Random", package: "random"),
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
