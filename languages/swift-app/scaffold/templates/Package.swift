// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "__NAME__",
    platforms: [.iOS(.v18)],
    products: [.library(name: "__NAME__Module", targets: ["__NAME__Module"])],
    targets: [
        .target(name: "__NAME__Module", path: "__NAME__Module/Sources"),
        .testTarget(
            name: "__NAME__ModuleTests",
            dependencies: ["__NAME__Module"],
            path: "__NAME__Module/Tests"
        ),
    ]
)
