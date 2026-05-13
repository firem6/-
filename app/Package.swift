// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "AINotes",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "AINotes", targets: ["AINotes"]),
        .library(name: "AINotesCore", targets: ["AINotesCore"]),
    ],
    dependencies: [
        // SQLite.swift: 안전한 SQLite 래퍼. 외부 의존 최소화 위해 한 개만.
        .package(url: "https://github.com/stephencelis/SQLite.swift.git", from: "0.15.0"),
    ],
    targets: [
        .executableTarget(
            name: "AINotes",
            dependencies: ["AINotesCore"],
            path: "Sources/AINotes"
        ),
        .target(
            name: "AINotesCore",
            dependencies: [
                .product(name: "SQLite", package: "SQLite.swift"),
            ],
            path: "Sources/AINotesCore"
        ),
        .testTarget(
            name: "AINotesCoreTests",
            dependencies: ["AINotesCore"],
            path: "Tests/AINotesCoreTests"
        ),
    ]
)
