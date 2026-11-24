// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "Filebrowser",
    platforms: [.macOS(.v27)],
    products: [
        .library(name: "FilebrowserCore", targets: ["FilebrowserCore"]),
        .executable(name: "Filebrowser", targets: ["Filebrowser"]),
    ],
    targets: [
        .target(name: "FilebrowserCore"),
        .executableTarget(
            name: "Filebrowser",
            dependencies: ["FilebrowserCore"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(name: "FilebrowserCoreTests", dependencies: ["FilebrowserCore"]),
    ]
)
