// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "__NAME__",
    products: [
        .library(name: "__NAME__", targets: ["__NAME__"]),
    ],
    targets: [
        .target(name: "__NAME__"),
        .testTarget(name: "__NAME__Tests", dependencies: ["__NAME__"]),
    ]
)
