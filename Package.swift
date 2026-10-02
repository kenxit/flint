// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "JARVIS",

    platforms: [
        .macOS(.v14)
    ],

    targets: [
        .executableTarget(
            name: "JARVIS",

            resources: [
                .process("Assets")
            ],

            linkerSettings: [
                .unsafeFlags([
                    "-Xlinker",
                    "-sectcreate",
                    "-Xlinker",
                    "__TEXT",
                    "-Xlinker",
                    "__info_plist",
                    "-Xlinker",
                    "Sources/JARVIS/Info.plist"
                ])
            ]
        ),

        .testTarget(
            name: "JARVISTests",
            dependencies: ["JARVIS"]
        )
    ]
)