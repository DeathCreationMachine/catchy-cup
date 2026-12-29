// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CatchyCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "CatchyCore", targets: ["CatchyCore"])],
    targets: [
        .target(name: "CatchyCore", path: "Sources/CatchyCore"),
        .testTarget(name: "CatchyCoreTests", dependencies: ["CatchyCore"], path: "Tests/CatchyCoreTests")
    ]
)
