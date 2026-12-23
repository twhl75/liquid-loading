// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "LiquidGlassProgress",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "LiquidGlassProgress", targets: ["LiquidGlassProgress"]),
    ],
    targets: [
        .target(name: "LiquidGlassProgress"),
        .testTarget(
            name: "LiquidGlassProgressTests",
            dependencies: ["LiquidGlassProgress"]
        ),
    ]
)
