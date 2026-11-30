// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ElementaCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "ElementaCore", targets: ["ElementaCore"])],
    dependencies: [.package(path: "../../../EduCoreKit")],
    targets: [
        .target(
            name: "ElementaCore",
            dependencies: [
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduContent", package: "EduCoreKit"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(name: "ElementaCoreTests", dependencies: ["ElementaCore"], resources: [.process("Fixtures")]),
    ]
)
