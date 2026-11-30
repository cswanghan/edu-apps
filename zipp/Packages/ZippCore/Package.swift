// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ZippCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "ZippCore", targets: ["ZippCore"])],
    dependencies: [.package(path: "../../../EduCoreKit")],
    targets: [
        .target(
            name: "ZippCore",
            dependencies: [
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduContent", package: "EduCoreKit"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(name: "ZippCoreTests", dependencies: ["ZippCore"]),
    ]
)
