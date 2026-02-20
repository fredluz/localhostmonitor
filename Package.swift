// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "LocalhostMonitor",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .executable(
            name: "LocalhostMonitor",
            targets: ["LocalhostMonitor"]
        ),
    ],
    targets: [
        .executableTarget(
            name: "LocalhostMonitor"
        ),
        .testTarget(
            name: "LocalhostMonitorTests",
            dependencies: ["LocalhostMonitor"]
        ),
    ]
)
