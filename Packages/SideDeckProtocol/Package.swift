// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SideDeckProtocol",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .library(name: "SideDeckProtocol", targets: ["SideDeckProtocol"])
    ],
    targets: [
        .target(name: "SideDeckProtocol"),
        .testTarget(
            name: "SideDeckProtocolTests",
            dependencies: ["SideDeckProtocol"]
        )
    ]
)
