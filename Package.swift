// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Aiguillage",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "AiguillageCore"),
        .executableTarget(name: "Aiguillage", dependencies: ["AiguillageCore"]),
        .executableTarget(name: "AiguillageHost", dependencies: ["AiguillageCore"]),
        .testTarget(name: "AiguillageCoreTests", dependencies: ["AiguillageCore"]),
    ]
)
