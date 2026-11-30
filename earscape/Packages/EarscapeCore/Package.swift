// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "EarscapeCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "EarscapeCore", targets: ["EarscapeCore"])],
    dependencies: [.package(path: "../../../EduCoreKit")],
    targets: [
        .target(
            name: "EarscapeCore",
            dependencies: [
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduContent", package: "EduCoreKit"),
                .product(name: "EduAudio", package: "EduCoreKit"),
            ]
        ),
        .testTarget(
            name: "EarscapeCoreTests",
            dependencies: ["EarscapeCore", .product(name: "EduAudio", package: "EduCoreKit")]
        ),
    ]
)
