// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "suomi-henkilotunnus-with-swift",
    platforms: [.macOS(.v10_15), .iOS(.v13), .tvOS(.v13), .watchOS(.v6)],
    products: [
        .library(name: "PublicProjectsSuomiHenkilotunnus", targets: ["PublicProjectsSuomiHenkilotunnus"]),
    ],
    targets: [
        .target(name: "PublicProjectsSuomiHenkilotunnus"),
        .testTarget(name: "PublicProjectsSuomiHenkilotunnusTests", dependencies: ["PublicProjectsSuomiHenkilotunnus"]),
    ]
)
