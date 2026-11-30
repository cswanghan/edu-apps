// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "AtlasGoCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "AtlasGoCore", targets: ["AtlasGoCore"])],
    dependencies: [.package(path: "../../../EduCoreKit")],
    targets: [
        .target(
            name: "AtlasGoCore",
            dependencies: [
                .product(name: "EduSRS", package: "EduCoreKit"),
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduContent", package: "EduCoreKit"),
                .product(name: "EduGeo", package: "EduCoreKit"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(name: "AtlasGoCoreTests", dependencies: ["AtlasGoCore"]),
    ]
)
