// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "KlasorAdi",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "KlasorAdi", targets: ["KlasorAdi"])],
    targets: [
        .target(name: "RenameCore", path: ".", exclude: ["App.swift", "RenamerTests.swift", "README.md", "build-app.sh"], sources: ["Renamer.swift"]),
        .executableTarget(name: "KlasorAdi", dependencies: ["RenameCore"], path: ".", exclude: ["Renamer.swift", "RenamerTests.swift", "README.md", "build-app.sh"], sources: ["App.swift"]),
        .testTarget(name: "RenameCoreTests", dependencies: ["RenameCore"], path: ".", exclude: ["App.swift", "Renamer.swift", "README.md", "build-app.sh"], sources: ["RenamerTests.swift"])
    ]
)
