// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "CardSeqCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "CardSeqCore", targets: ["CardSeqCore"])],
    dependencies: [.package(path: "../../../EduCoreKit")],
    targets: [
        .target(
            name: "CardSeqCore",
            dependencies: [
                .product(name: "EduSRS", package: "EduCoreKit"),
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduContent", package: "EduCoreKit"),
            ]
        ),
        .testTarget(name: "CardSeqCoreTests", dependencies: ["CardSeqCore"]),
    ]
)
