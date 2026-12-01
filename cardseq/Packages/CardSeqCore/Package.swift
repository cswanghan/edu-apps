// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "CardSeqCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "CardSeqCore", targets: ["CardSeqCore"])],
    dependencies: [
        .package(path: "../../../EduCoreKit"),
        .package(url: "https://github.com/groue/GRDB.swift.git", exact: "7.5.0"),
        .package(url: "https://github.com/weichsel/ZIPFoundation.git", exact: "0.9.20"),
    ],
    targets: [
        .target(
            name: "CardSeqCore",
            dependencies: [
                .product(name: "EduSRS", package: "EduCoreKit"),
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduContent", package: "EduCoreKit"),
                .product(name: "GRDB", package: "GRDB.swift"),
                .product(name: "ZIPFoundation", package: "ZIPFoundation"),
            ]
        ),
        .testTarget(name: "CardSeqCoreTests", dependencies: [
            "CardSeqCore",
            .product(name: "GRDB", package: "GRDB.swift"),
            .product(name: "ZIPFoundation", package: "ZIPFoundation"),
        ]),
    ]
)
