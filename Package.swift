// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Val-Wine",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Val-Wine", targets: ["ValWine"])
    ],
    targets: [
        .executableTarget(
            name: "ValWine",
            path: "Sources/ValWine"
        )
    ]
)
