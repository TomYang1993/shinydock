// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "SmartDock",
    platforms: [.macOS("15.0")],
    products: [
        .executable(name: "SmartDock", targets: ["ShinyDockApp"]),
        .library(name: "ShinyDockCore", targets: ["ShinyDockCore"]),
        .library(name: "ShinyDockProviders", targets: ["ShinyDockProviders"]),
    ],
    dependencies: [
        // In-app updates ("Check for Updates…") from a signed appcast on the landing site.
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.10.1"),
    ],
    targets: [
        // Platform-light models, provider protocol, scheduler, config, Keychain.
        .target(name: "ShinyDockCore"),
        // Concrete data connectors (HTTP, local files, CLIs, Accessibility, AppleScript).
        .target(name: "ShinyDockProviders", dependencies: ["ShinyDockCore"]),
        // Menu-bar app + Dock overlay renderer.
        .executableTarget(name: "ShinyDockApp", dependencies: [
            "ShinyDockCore", "ShinyDockProviders", .product(name: "Sparkle", package: "Sparkle"),
        ]),
        .testTarget(name: "ShinyDockCoreTests", dependencies: ["ShinyDockCore", "ShinyDockProviders"]),
    ]
)
