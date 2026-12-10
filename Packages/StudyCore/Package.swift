// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "StudyCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "StudyCore", targets: ["StudyCore"]),
    ],
    dependencies: [
        // The Markdown engine from the Markdown Viewer project (~/Claude/MarkdownViewer).
        .package(path: "../../../MarkdownViewer/Packages/MarkdownCore"),
    ],
    targets: [
        .target(name: "StudyCore", dependencies: ["MarkdownCore"]),
        .testTarget(name: "StudyCoreTests", dependencies: ["StudyCore"]),
    ]
)
