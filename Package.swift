// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DellTraySwitcherMac",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(name: "DellTraySwitcherMac", targets: ["DellTraySwitcherMac"])
    ],
    targets: [
        .executableTarget(
            name: "DellTraySwitcherMac",
            path: "Sources/DellTraySwitcherMac"
        )
    ]
)
