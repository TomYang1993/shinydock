// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ShinyDock",
    platforms: [.macOS("15.0")],
    products: [
        .executable(name: "ShinyDock", targets: ["ShinyDockApp"]),
        .library(name: "ShinyDockCore", targets: ["ShinyDockCore"]),
        .library(name: "ShinyDockProviders", targets: ["ShinyDockProviders"]),
    ],
    targets: [
        // Platform-light models, provider protocol, scheduler, config, Keychain.
        .target(name: "ShinyDockCore"),
        // Concrete data connectors (HTTP, local files, CLIs, Accessibility, AppleScript).
        .target(name: "ShinyDockProviders", dependencies: ["ShinyDockCore"]),
        // Menu-bar app + Dock overlay renderer.
        .executableTarget(name: "ShinyDockApp", dependencies: ["ShinyDockCore", "ShinyDockProviders"]),
        .testTarget(name: "ShinyDockCoreTests", dependencies: ["ShinyDockCore", "ShinyDockProviders"]),
    ]
)
