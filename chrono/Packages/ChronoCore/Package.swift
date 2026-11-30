// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ChronoCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "ChronoCore", targets: ["ChronoCore"])],
    dependencies: [.package(path: "../../../EduCoreKit")],
    targets: [
        .target(
            name: "ChronoCore",
            dependencies: [
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduContent", package: "EduCoreKit"),
                .product(name: "EduGeo", package: "EduCoreKit"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(name: "ChronoCoreTests", dependencies: ["ChronoCore"]),
    ]
)
