// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "PoemSproutCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "PoemSproutCore", targets: ["PoemSproutCore"])],
    dependencies: [.package(path: "../../../EduCoreKit")],
    targets: [
        .target(
            name: "PoemSproutCore",
            dependencies: [
                .product(name: "EduSRS", package: "EduCoreKit"),
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduContent", package: "EduCoreKit"),
                .product(name: "EduAudio", package: "EduCoreKit"),
                .product(name: "EduPDF", package: "EduCoreKit"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(name: "PoemSproutCoreTests", dependencies: ["PoemSproutCore"]),
    ]
)
