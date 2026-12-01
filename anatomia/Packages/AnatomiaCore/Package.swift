// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "AnatomiaCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "AnatomiaCore", targets: ["AnatomiaCore"])],
    dependencies: [.package(path: "../../../EduCoreKit")],
    targets: [
        .target(
            name: "AnatomiaCore",
            dependencies: [
                .product(name: "EduSRS", package: "EduCoreKit"),
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduContent", package: "EduCoreKit"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(name: "AnatomiaCoreTests", dependencies: ["AnatomiaCore"]),
    ]
)
