// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "GTimer",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "GTimer", path: "Sources/GTimer")
    ]
)
