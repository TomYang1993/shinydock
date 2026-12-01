import AppKit
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

@main
struct ShinyDockApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @AppStorage("showMenuBarIcon") private var showMenuBarIcon = true

    var body: some Scene {
        // Deliberately tiny: a native menu (no custom window, nothing rendered until opened).
        // The product is the Dock overlay; this is only status + settings.
        MenuBarExtra(isInserted: $showMenuBarIcon) {
            StatusMenu(delegate: appDelegate, store: appDelegate.store)
        } label: {
            MenuBarIcon()
        }
        .menuBarExtraStyle(.menu)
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
    @Published private(set) var overlayEnabled = UserDefaults.standard.object(forKey: "overlayEnabled") as? Bool ?? true
    private var scheduler: RefreshScheduler?
    private var overlay: DockOverlayController?
    private var observers: [NSObjectProtocol] = []
    private var styles: [String: ChipStyle] = [:]

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)  // no Dock icon of our own

        let config: AppConfig
        do {
            config = try AppConfig.load()
        } catch {
            config = AppConfig.sample
            try? config.save()
        }
        styles = config.styles ?? [:]
        let built = ProviderFactory.makeAll(config)
        for (id, message) in built.errors { store.recordError(providerID: id, message: message) }

        let scheduler = RefreshScheduler(providers: built.providers, store: store)
        self.scheduler = scheduler
        Task { await scheduler.start() }
        observeSystemEvents(scheduler: scheduler)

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

    func setOverlay(enabled: Bool) {
        overlayEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "overlayEnabled")
        if enabled { startOverlay() } else { overlay?.stop(); overlay = nil }
    }

    // MARK: - Claude Code connection

    @Published private(set) var claudeCodeConnected = ClaudeCodeConnector.isConnected

    func connectClaudeCode() {
        guard let bridge = Bundle.main.url(forResource: "claude-statusline-bridge", withExtension: "sh") else {
            showMessage("Can't find the bridge script", "Build ShinyDock with scripts/run-app.sh so the script is bundled.")
            return
        }
        let confirmed = confirm(
            title: "Connect Claude Code?",
            message: """
            ShinyDock will change one setting in ~/.claude/settings.json: the status line.             Your current status line keeps working; ShinyDock only reads the 5-hour and weekly             usage numbers Claude Code passes to it. A backup of settings.json is saved next to it,             and "Disconnect Claude Code" puts everything back.
            """,
            button: "Connect")
        guard confirmed else { return }
        do {
            try ClaudeCodeConnector.connect(bundledBridge: bridge)
            claudeCodeConnected = ClaudeCodeConnector.isConnected
            showMessage("Claude Code connected", "Usage appears after Claude Code's next reply.")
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

    func refreshAll() {
        guard let scheduler else { return }
        Task { await scheduler.refreshAll() }
    }

    func openSettingsFile() {
        NSWorkspace.shared.open(AppConfig.defaultURL)
    }

    private func startOverlay() {
        guard overlay == nil else { return }
        let overlay = DockOverlayController(store: store, styles: styles)
        overlay.start()
        self.overlay = overlay
    }

    /// Event-driven refresh: pause network work while the screens sleep, and refresh an
    /// app's providers when you switch to that app (e.g. Xcode's project name).
    private func observeSystemEvents(scheduler: RefreshScheduler) {
        let center = NSWorkspace.shared.notificationCenter
        observers.append(center.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { _ in
            Task { await scheduler.setPaused(true) }
        })
        observers.append(center.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { _ in
            Task { await scheduler.setPaused(false) }
        })
        observers.append(center.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let bundleID = app.bundleIdentifier else { return }
            Task { await scheduler.refreshNow(target: .app(bundleID: bundleID), ifOlderThan: 5) }
        })
    }
}
