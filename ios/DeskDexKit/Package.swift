// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DeskDexKit",
    // macOS 14는 Xcode 없이 `swift test`를 돌리려고 선언한다. SwiftData 때문에 이보다 낮출 수 없다.
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "DeskDexKit", targets: ["DeskDexKit"]),
    ],
    targets: [
        .target(name: "DeskDexKit"),
        .testTarget(name: "DeskDexKitTests", dependencies: ["DeskDexKit"]),
    ]
)
