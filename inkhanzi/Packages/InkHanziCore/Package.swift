// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "InkHanziCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "InkHanziCore", targets: ["InkHanziCore"])],
    dependencies: [.package(path: "../../../EduCoreKit")],
    targets: [
        .target(
            name: "InkHanziCore",
            dependencies: [
                .product(name: "EduSRS", package: "EduCoreKit"),
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduContent", package: "EduCoreKit"),
                .product(name: "EduPDF", package: "EduCoreKit"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(name: "InkHanziCoreTests", dependencies: ["InkHanziCore"]),
    ]
)
