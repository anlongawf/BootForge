// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BootForge",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "BootForge", targets: ["BootForge"])
    ],
    targets: [
        .executableTarget(
            name: "BootForge",
            path: "Sources/BootForge"
        )
    ]
)
