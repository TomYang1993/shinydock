import AppKit
import ServiceManagement
import Sparkle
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
        Window("SmartDock Settings", id: SettingsView.windowID) {
            SettingsView(delegate: appDelegate, store: appDelegate.store)
        }
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(.suppressed)
    }
}

/// Our template icon when running as SmartDock.app (copied in by scripts/run-app.sh);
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
    let store = SnapshotStore(persistTo: AppConfig.defaultURL.deletingLastPathComponent()
        .appendingPathComponent("last-values.json"))
    @Published private(set) var config = AppConfig(providers: [])
    @Published private(set) var overlayEnabled = UserDefaults.standard.object(forKey: "overlayEnabled") as? Bool ?? true
    @Published private(set) var claudeCodeState = ClaudeCodeConnector.state
    private var scheduler: RefreshScheduler?
    private var overlay: DockOverlayController?
    private var observers: [NSObjectProtocol] = []
    /// Sparkle, only in a bundle that names a feed (not `swift run`). It asks once, on the
    /// second launch, whether to check for updates automatically.
    let updater: SPUStandardUpdaterController? = Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") == nil
        ? nil : SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)

    private var bundledBridge: URL? {
        Bundle.main.url(forResource: "claude-statusline-bridge", withExtension: "sh")
    }

    /// Builds before 1.0 used the shared URL session, which kept a response cache and cookie
    /// store on disk. Requests are ephemeral now; delete what those builds left, once.
    /// The app used to be called ShinyDock. Once: move its folder in Application Support
    /// (config, last values, Claude Code bridge) to SmartDock, leaving a link at the old path
    /// so a Claude Code status line set up before still finds its script, and copy settings
    /// from the old preferences domain. Keychain items move on first use (KeychainStore).
    private func migrateFromShinyDock() {
        let key = "migratedFromShinyDock"
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: key) else { return }
        let fm = FileManager.default
        let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let old = support.appendingPathComponent("ShinyDock")
        let new = support.appendingPathComponent("SmartDock")
        let oldIsFolder = (try? old.resourceValues(forKeys: [.isSymbolicLinkKey]))?.isSymbolicLink == false
            && fm.fileExists(atPath: old.path)
        if oldIsFolder, !fm.fileExists(atPath: new.path) {
            do {
                try fm.moveItem(at: old, to: new)
                try fm.createSymbolicLink(at: old, withDestinationURL: new)
            } catch {
                NSLog("SmartDock: couldn't move the old ShinyDock folder: \(error)")
            }
        }
        if let previous = defaults.persistentDomain(forName: "app.shinydock.ShinyDock") {
            for (name, value) in previous where defaults.object(forKey: name) == nil {
                defaults.set(value, forKey: name)
            }
        }
        defaults.set(true, forKey: key)
    }

    private func removeOldHTTPStorage() {
        let key = "removedOldHTTPStorage"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
        let id = Bundle.main.bundleIdentifier ?? "app.smartdock.SmartDock"
        for folder in ["Caches/\(id)", "HTTPStorages/\(id)", "HTTPStorages/\(id).binarycookies"] {
            try? FileManager.default.removeItem(at: library.appendingPathComponent(folder))
        }
        UserDefaults.standard.set(true, forKey: key)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)  // no Dock icon of our own
        signal(SIGPIPE, SIG_IGN)  // a helper (codex app-server) quitting early must not kill us
        migrateFromShinyDock()
        removeOldHTTPStorage()

        // Once: switch older configs to the read-only login method for Claude and Codex.
        let migrationKey = "migratedUsageSources3"
        do {
            config = try AppConfig.load()
        } catch {
            // First run: nothing is switched on, and the upgrade for older configs must not
            // turn Claude or Codex on behind the person's back.
            config = AppConfig.sample
            try? config.save()
            UserDefaults.standard.set(true, forKey: migrationKey)
        }
        if config.removeRetiredSources() { try? config.save() }
        if !UserDefaults.standard.bool(forKey: migrationKey) {
            if config.migrateUsageSources() { try? config.save() }
            UserDefaults.standard.set(true, forKey: migrationKey)
        }

        // Keep Claude Code connected across app moves, reinstalls and script updates.
        if let bundledBridge { _ = try? ClaudeCodeConnector.repairIfNeeded(bundledBridge: bundledBridge) }
        claudeCodeState = ClaudeCodeConnector.state

        // Older builds wrote this Dock-layout diagnostic; it's no longer used.
        try? FileManager.default.removeItem(at: AppConfig.defaultURL.deletingLastPathComponent()
            .appendingPathComponent("dock-geometry.json"))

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

    /// Closing Settings must never quit: SmartDock lives in the menu bar and the Dock overlay.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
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

    // MARK: - Supported apps (Settings grid)

    func entry(for app: SupportedApp) -> ProviderConfig? {
        if let exact = config.providers.first(where: { $0.id == app.providerID }) { return exact }
        // Per-app kinds (CPU & memory) never fall back to another app's entry.
        if app.kind == "process.usage" {
            return config.providers.first { $0.kind == app.kind && $0.target == .app(bundleID: app.bundleID) }
        }
        return config.providers.first { $0.kind == app.kind }
    }

    func setApp(_ app: SupportedApp, enabled: Bool) {
        if let existing = entry(for: app) {
            updateProvider(existing.id) { $0.enabled = enabled }
        } else {
            config.providers.append(ProviderConfig(
                id: app.providerID, kind: app.kind, target: .app(bundleID: app.bundleID), enabled: enabled))
            saveAndReloadProviders()
        }
    }

    /// Sets one option on an app's entry (e.g. a source-specific setting), creating the
    /// entry switched off if there isn't one yet. nil removes the option.
    func setOption(_ app: SupportedApp, key: String, value: String?) {
        if entry(for: app) == nil {
            config.providers.append(ProviderConfig(
                id: app.providerID, kind: app.kind, target: .app(bundleID: app.bundleID), enabled: false))
        }
        guard let existing = entry(for: app), existing.option(key) != value else { return }
        updateProvider(existing.id) { config in
            var options = config.options ?? [:]
            options[key] = value
            config.options = options.isEmpty ? nil : options
        }
    }

    /// The app with the category the user chose for it, if they moved it.
    func categorized(_ app: SupportedApp) -> SupportedApp {
        guard let key = config.categories?[app.bundleID], let category = ProviderCategory(key: key) else { return app }
        return app.with(category: category)
    }

    /// One app, one category: moving it replaces any earlier choice.
    func setCategory(bundleID: String, to category: ProviderCategory) {
        var categories = config.categories ?? [:]
        categories[bundleID] = category.key
        config.categories = categories
        try? config.save()
    }

    /// Apps connected for CPU & memory, as catalog entries.
    var processApps: [SupportedApp] {
        config.providers.compactMap { entry in
            guard entry.kind == "process.usage", case .app(let bundleID) = entry.target else { return nil }
            return AppCatalog.processApp(bundleID: bundleID, name: DockApp.name(for: bundleID))
        }
    }

    func addProcessApp(bundleID: String) {
        let app = AppCatalog.processApp(bundleID: bundleID, name: DockApp.name(for: bundleID))
        if entry(for: app) != nil { setApp(app, enabled: true); return }
        config.providers.append(ProviderConfig(id: app.providerID, kind: app.kind,
                                               target: .app(bundleID: bundleID), refreshInterval: 900))
        saveAndReloadProviders()
    }

    func removeProcessApp(bundleID: String) {
        config.providers.removeAll { $0.kind == "process.usage" && $0.target == .app(bundleID: bundleID) }
        saveAndReloadProviders()
    }

    /// Show or hide one piece of info (a metric label) on an app's chip.
    func setInfo(_ app: SupportedApp, label: String, shown: Bool) {
        guard let existing = entry(for: app) else { return }
        updateProvider(existing.id) { config in
            var hidden = Set((config.option("hide") ?? "").split(separator: ",").map(String.init))
            if shown { hidden.remove(label) } else { hidden.insert(label) }
            var options = config.options ?? [:]
            options["hide"] = hidden.isEmpty ? nil : hidden.sorted().joined(separator: ",")
            config.options = options.isEmpty ? nil : options
        }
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

    func refreshOverlay() {
        overlay?.update(styles: config.styles ?? [:])
    }

    func resetStyle(bundleID: String) {
        config.styles?[bundleID] = nil
        try? config.save()
        overlay?.update(styles: config.styles ?? [:])
    }

    /// Restart the providers after something they read changed outside config.json (an API
    /// key saved in the Keychain).
    func reloadProviders() {
        startProviders()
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
        overlay.onHover = { [weak self] bundleID in
            guard let scheduler = self?.scheduler else { return }
            Task { await scheduler.refreshNow(target: .app(bundleID: bundleID), ifOlderThan: 5) }
        }
        overlay.start()
        self.overlay = overlay
    }

    // MARK: - Claude Code connection

    func refreshClaudeCodeState() {
        claudeCodeState = ClaudeCodeConnector.state
    }

    func connectClaudeCode() {
        guard let bundledBridge else {
            showMessage("Can't find the bridge script", "Build SmartDock with scripts/run-app.sh so the script is bundled.")
            return
        }
        refreshClaudeCodeState()
        if claudeCodeState == .managedOverride {
            showMessage("Claude Code's status line is managed by your organization",
                        "A managed settings file sets the status line, so live mode isn't available. "
                        + "Claude Code usage still works the default way.")
            return
        }
        let change = ClaudeCodeConnector.proposedChange()
        let confirmed = confirm(
            title: "Turn on live mode?",
            message: "SmartDock will change one setting in ~/.claude/settings.json, the status line command. "
                + "Your status line still looks the same; SmartDock saves the usage numbers first, then runs your command.\n\n"
                + "Now:\n\(change.before ?? "(no status line)")\n\n"
                + "After:\n\(change.after)\n\n"
                + "A backup is saved next to settings.json, and Turn Off puts it back.",
            button: "Turn On")
        guard confirmed else { return }
        do {
            try ClaudeCodeConnector.connect(bundledBridge: bundledBridge)
            if let entry = config.providers.first(where: { $0.kind == "claude.usage" }), entry.enabled == false {
                updateProvider(entry.id) { $0.enabled = true }
            }
        } catch {
            manualConnect(reason: String(describing: error), bundledBridge: bundledBridge)
        }
        refreshClaudeCodeState()
    }

    /// Fallback when SmartDock can't (or may not) write the file: the user pastes it.
    func manualConnect(reason: String?, bundledBridge: URL? = nil) {
        if let bridge = bundledBridge ?? self.bundledBridge { try? ClaudeCodeConnector.installBridge(from: bridge) }
        let snippet = ClaudeCodeConnector.manualSnippet()
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Add this to Claude Code's settings yourself"
        alert.informativeText = (reason.map { "SmartDock couldn't change the file: \($0)\n\n" } ?? "")
            + "Replace the \"statusLine\" entry in ~/.claude/settings.json with:\n\n\(snippet)"
        alert.addButton(withTitle: "Copy and Open File")
        alert.addButton(withTitle: "Copy")
        alert.addButton(withTitle: "Cancel")
        let response = alert.runModal()
        guard response != .alertThirdButtonReturn else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(snippet, forType: .string)
        if response == .alertFirstButtonReturn {
            NSWorkspace.shared.open(ClaudeCodeConnector.settingsURL)
        }
    }

    func disconnectClaudeCode() {
        do {
            try ClaudeCodeConnector.disconnect()
        } catch {
            showMessage("Couldn't disconnect Claude Code", String(describing: error))
        }
        refreshClaudeCodeState()
    }

    // MARK: - Misc

    func refreshAll() {
        guard let scheduler else { return }
        Task { await scheduler.refreshAll() }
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
    /// app's providers when you switch to that app.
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
