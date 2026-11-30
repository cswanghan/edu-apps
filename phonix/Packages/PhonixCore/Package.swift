// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "PhonixCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "PhonixCore", targets: ["PhonixCore"])],
    dependencies: [.package(path: "../../../EduCoreKit")],
    targets: [
        .target(
            name: "PhonixCore",
            dependencies: [
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduContent", package: "EduCoreKit"),
                .product(name: "EduAudio", package: "EduCoreKit"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(name: "PhonixCoreTests", dependencies: ["PhonixCore"]),
    ]
)
