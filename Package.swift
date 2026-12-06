// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "mac-verify",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "macverify", targets: ["macverify"]),
    ],
    targets: [
        // Pure parsing and reporting. Builds and tests on Linux too.
        .target(name: "MacVerifyCore"),
        // Runs xcodebuild, xcresulttool and simctl. Compiles anywhere, useful only on macOS.
        .executableTarget(name: "macverify", dependencies: ["MacVerifyCore"]),
        .testTarget(name: "MacVerifyCoreTests", dependencies: ["MacVerifyCore"]),
    ]
)
