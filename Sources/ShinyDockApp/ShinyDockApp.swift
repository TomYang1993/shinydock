import AppKit
import ServiceManagement
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

@main
struct ShinyDockApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @AppStorage("showMenuBarIcon") private var showMenuBarIcon = true

    var body: some Scene {
        // A native menu: status lines plus "Settings…". The product is the Dock overlay.
        MenuBarExtra(isInserted: $showMenuBarIcon) {
            StatusMenu(delegate: appDelegate, store: appDelegate.store)
        } label: {
            MenuBarIcon()
        }
        .menuBarExtraStyle(.menu)

        // All configuration lives here: connections, per-icon look, general options.
        Window("ShinyDock Settings", id: SettingsView.windowID) {
            SettingsView(delegate: appDelegate, store: appDelegate.store)
        }
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(.suppressed)
    }
}

/// Our template icon when running as ShinyDock.app (copied in by scripts/run-app.sh);
/// an SF Symbol when running unbundled via `swift run`.
private struct MenuBarIcon: View {
    var body: some View {
        if let image = NSImage(named: "MenuBarIcon") {
            Image(nsImage: Self.template(image))
        } else {
            Image(systemName: "dock.rectangle")
        }
    }

    private static func template(_ image: NSImage) -> NSImage {
        image.isTemplate = true  // macOS tints it for light/dark menu bars
        image.size = NSSize(width: 18, height: 18)
        return image
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    let store = SnapshotStore()
    @Published private(set) var config = AppConfig(providers: [])
    @Published private(set) var overlayEnabled = UserDefaults.standard.object(forKey: "overlayEnabled") as? Bool ?? true
    @Published private(set) var claudeCodeConnected = ClaudeCodeConnector.isConnected
    private var scheduler: RefreshScheduler?
    private var overlay: DockOverlayController?
    private var observers: [NSObjectProtocol] = []

    private var bundledBridge: URL? {
        Bundle.main.url(forResource: "claude-statusline-bridge", withExtension: "sh")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)  // no Dock icon of our own

        do {
            config = try AppConfig.load()
        } catch {
            config = AppConfig.sample
            try? config.save()
        }

        // Keep Claude Code connected across app moves, reinstalls and script updates.
        if let bundledBridge { try? ClaudeCodeConnector.repairIfNeeded(bundledBridge: bundledBridge) }
        claudeCodeConnected = ClaudeCodeConnector.isConnected

        startProviders()
        observeSystemEvents()

        if !DockAccessibility.isTrusted { DockAccessibility.requestTrust() }
        if overlayEnabled { startOverlay() }
    }

    /// Opening the app again (e.g. from Finder) brings back a hidden menu-bar icon.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        UserDefaults.standard.set(true, forKey: "showMenuBarIcon")
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        overlay?.stop()
    }

    // MARK: - Config changes from Settings

    func updateProvider(_ id: String, _ change: (inout ProviderConfig) -> Void) {
        guard let index = config.providers.firstIndex(where: { $0.id == id }) else { return }
        change(&config.providers[index])
        saveAndReloadProviders()
    }

    func updateStyle(bundleID: String, _ change: (inout ChipStyle) -> Void) {
        var styles = config.styles ?? [:]
        var style = styles[bundleID] ?? ChipStyle()
        change(&style)
        styles[bundleID] = style
        config.styles = styles
        try? config.save()
        overlay?.update(styles: styles)
    }

    func resetStyle(bundleID: String) {
        config.styles?[bundleID] = nil
        try? config.save()
        overlay?.update(styles: config.styles ?? [:])
    }

    private func saveAndReloadProviders() {
        try? config.save()
        startProviders()
    }

    private func startProviders() {
        if let old = scheduler { Task { await old.stop() } }
        let built = ProviderFactory.makeAll(config)
        store.retain(providerIDs: Set(built.providers.map(\.id)).union(built.errors.keys))
        for (id, message) in built.errors { store.recordError(providerID: id, message: message) }
        let scheduler = RefreshScheduler(providers: built.providers, store: store)
        self.scheduler = scheduler
        Task { await scheduler.start() }
    }

    // MARK: - Overlay

    func setOverlay(enabled: Bool) {
        overlayEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "overlayEnabled")
        if enabled { startOverlay() } else { overlay?.stop(); overlay = nil }
    }

    private func startOverlay() {
        guard overlay == nil else { return }
        let overlay = DockOverlayController(store: store, styles: config.styles ?? [:])
        overlay.start()
        self.overlay = overlay
    }

    // MARK: - Claude Code connection

    func connectClaudeCode() {
        guard let bundledBridge else {
            showMessage("Can't find the bridge script", "Build ShinyDock with scripts/run-app.sh so the script is bundled.")
            return
        }
        let confirmed = confirm(
            title: "Connect Claude Code?",
            message: "ShinyDock will change one setting in ~/.claude/settings.json: the status line. "
                + "Your current status line keeps working; ShinyDock only saves the 5-hour and weekly "
                + "usage numbers Claude Code passes to it. A backup of settings.json is saved next to it, "
                + "and Disconnect puts everything back.",
            button: "Connect")
        guard confirmed else { return }
        do {
            try ClaudeCodeConnector.connect(bundledBridge: bundledBridge)
            claudeCodeConnected = ClaudeCodeConnector.isConnected
            if let entry = config.providers.first(where: { $0.kind == "claude.statusline" }), entry.enabled == false {
                updateProvider(entry.id) { $0.enabled = true }
            }
        } catch {
            showMessage("Couldn't connect Claude Code", String(describing: error))
        }
    }

    func disconnectClaudeCode() {
        do {
            try ClaudeCodeConnector.disconnect()
            claudeCodeConnected = ClaudeCodeConnector.isConnected
        } catch {
            showMessage("Couldn't disconnect Claude Code", String(describing: error))
        }
    }

    // MARK: - Misc

    func refreshAll() {
        guard let scheduler else { return }
        Task { await scheduler.refreshAll() }
    }

    func openConfigFile() {
        NSWorkspace.shared.open(AppConfig.defaultURL)
    }

    var launchAtLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            objectWillChange.send()
            if newValue { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
        }
    }

    private func confirm(title: String, message: String, button: String) -> Bool {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: button)
        alert.addButton(withTitle: "Cancel")
        return alert.runModal() == .alertFirstButtonReturn
    }

    private func showMessage(_ title: String, _ message: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.runModal()
    }

    /// Event-driven refresh: pause network work while the screens sleep, and refresh an
    /// app's providers when you switch to that app (e.g. Xcode's project name).
    private func observeSystemEvents() {
        let center = NSWorkspace.shared.notificationCenter
        observers.append(center.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let scheduler = self?.scheduler else { return }
                Task { await scheduler.setPaused(true) }
            }
        })
        observers.append(center.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let scheduler = self?.scheduler else { return }
                Task { await scheduler.setPaused(false) }
            }
        })
        observers.append(center.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let bundleID = app.bundleIdentifier else { return }
            MainActor.assumeIsolated {
                guard let scheduler = self?.scheduler else { return }
                Task { await scheduler.refreshNow(target: .app(bundleID: bundleID), ifOlderThan: 5) }
            }
        })
    }
}
