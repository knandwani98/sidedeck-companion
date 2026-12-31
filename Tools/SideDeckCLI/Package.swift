// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "sidedeck-cli",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "sidedeck-cli", targets: ["sidedeck-cli"])
    ],
    dependencies: [
        .package(path: "../../Packages/SideDeckProtocol")
    ],
    targets: [
        .executableTarget(
            name: "sidedeck-cli",
            dependencies: [
                .product(name: "SideDeckProtocol", package: "SideDeckProtocol")
            ]
        )
    ]
)
