// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MacPhotoEditor",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "MacPhotoEditor",
            targets: ["MacPhotoEditor"]
        )
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "MacPhotoEditor",
            dependencies: [],
            path: "Sources"
        ),
        .testTarget(
            name: "MacPhotoEditorTests",
            dependencies: ["MacPhotoEditor"],
            path: "Tests"
        )
    ]
)