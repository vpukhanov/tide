// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TideShared",
    defaultLocalization: "en",
    platforms: [.iOS("27.2")],
    products: [.library(name: "TideShared", targets: ["TideShared"])],
    targets: [.target(name: "TideShared", resources: [.process("Resources")])]
)
