// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KeepActive",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "KeepActive",
            targets: ["KeepActive"]
        )
    ],
    targets: [
        .executableTarget(
            name: "KeepActive",
            resources: [
                .process("Resources")
            ],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("IOKit"),
                .linkedFramework("ServiceManagement"),
                .linkedFramework("UserNotifications")
            ]
        )
    ]
)
