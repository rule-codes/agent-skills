// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "agent-skills",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Agent Skills", targets: ["Agent Skills"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/yaml", branch: "main")
    ],
    targets: [
        .target(
            name: "Agent Skills",
            dependencies: [
                .product(name: "YAML", package: "yaml")
            ]
        ),
        .testTarget(
            name: "Agent Skills Tests",
            dependencies: [
                .target(name: "Agent Skills")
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
