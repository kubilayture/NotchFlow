// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NotchFlow",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "NotchFlowCore", targets: ["NotchFlowCore"]),
        .executable(name: "NotchFlow", targets: ["NotchFlow"])
    ],
    targets: [
        .target(
            name: "NotchFlowCore",
            path: "Sources/NotchFlowCore",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("CoreMedia"),
                .linkedFramework("EventKit"),
                .linkedFramework("IOKit"),
                .linkedFramework("QuartzCore"),
                .linkedFramework("Vision"),
                .linkedFramework("CoreImage"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .executableTarget(
            name: "NotchFlow",
            dependencies: ["NotchFlowCore"],
            path: "Sources/NotchFlow"
        ),
        .testTarget(
            name: "NotchFlowTests",
            dependencies: ["NotchFlowCore"],
            path: "Tests/NotchFlowTests"
        )
    ]
)
