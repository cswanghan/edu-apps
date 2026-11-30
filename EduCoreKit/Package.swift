// swift-tools-version: 6.0

import PackageDescription

let modules = ["EduSRS", "EduStore", "EduContent", "EduAudio", "EduPDF", "EduGeo"]

let package = Package(
    name: "EduCoreKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: modules.map { .library(name: $0, targets: [$0]) },
    targets: modules.flatMap { module in
        [
            .target(name: module),
            .testTarget(name: "\(module)Tests", dependencies: [.target(name: module)]),
        ]
    }
)
