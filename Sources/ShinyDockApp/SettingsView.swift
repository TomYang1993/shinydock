import AppKit
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

/// The Settings window: Apps (grid of supported apps, each with its info and look),
/// More Sources (API keys, scripts), General.
struct SettingsView: View {
    static let windowID = "settings"

    @ObservedObject var delegate: AppDelegate
    @ObservedObject var store: SnapshotStore

    var body: some View {
        TabView {
            AppsTab(delegate: delegate, store: store)
                .tabItem { Label("Apps", systemImage: "square.grid.2x2") }
            ConnectionsTab(delegate: delegate, store: store)
                .tabItem { Label("More Sources", systemImage: "cable.connector") }
            GeneralTab(delegate: delegate)
                .tabItem { Label("General", systemImage: "gearshape") }
        }
        .frame(width: 680, height: 580)
    }
}

// MARK: - Dock icon choices

/// Apps currently in the Dock, for "Show on" pickers.
struct DockApp: Hashable {
    let bundleID: String
    let title: String

    @MainActor
    static func current() -> [DockApp] {
        var seen = Set<String>()
        return DockAccessibility.items().compactMap { item in
            guard item.subrole == "AXApplicationDockItem", let id = item.bundleID, seen.insert(id).inserted else { return nil }
            return DockApp(bundleID: id, title: item.title)
        }
    }

    static func name(for bundleID: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return bundleID }
        return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
    }
}

// MARK: - Apps grid

/// Every supported app as a tile; click one to choose what its chip shows and how it looks.
/// Only curated, reviewed info is offered (AppCatalog, docs/AUDIT.md).
private struct AppsTab: View {
    @ObservedObject var delegate: AppDelegate
    @ObservedObject var store: SnapshotStore
    @State private var selected: String = AppCatalog.apps.first?.bundleID ?? ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 10)], spacing: 10) {
                    ForEach(AppCatalog.apps) { app in
                        AppTile(app: app, health: health(for: app), selected: app.bundleID == selected)
                            .onTapGesture { selected = app.bundleID }
                    }
                }
                if let app = AppCatalog.app(bundleID: selected) {
                    AppDetail(app: app, delegate: delegate, health: health(for: app))
                }
            }
            .padding(16)
        }
    }

    private func health(for app: SupportedApp) -> AppHealth {
        AppHealth.evaluate(app: app, entry: delegate.entry(for: app),
                           snapshot: delegate.entry(for: app).flatMap { store.snapshots[$0.id] },
                           error: delegate.entry(for: app).flatMap { store.errors[$0.id] })
    }
}

/// What the grid and detail say about one app, from config, the last fetch and the audit.
struct AppHealth {
    enum State { case notInstalled, off, working, waiting, stale, needsReview, failing }
    let state: State
    let summary: String
    let message: String?
    let snapshot: Snapshot?

    static func evaluate(app: SupportedApp, entry: ProviderConfig?, snapshot: Snapshot?, error: String?) -> AppHealth {
        guard InstalledApp.url(bundleID: app.bundleID) != nil else {
            return AppHealth(state: .notInstalled, summary: "Not installed", message: nil, snapshot: nil)
        }
        guard let entry, entry.enabled ?? true else {
            return AppHealth(state: .off, summary: "Off", message: nil, snapshot: nil)
        }
        let updatedSinceReview = AppCatalog.isNewerThanAudit(app) == true
        switch (snapshot, error) {
        case (let snapshot?, nil):
            return AppHealth(state: .working, summary: snapshot.summary, message: nil, snapshot: snapshot)
        case (let snapshot?, let error?):
            return AppHealth(state: updatedSinceReview ? .needsReview : .stale, summary: snapshot.summary + " (old)",
                             message: error, snapshot: snapshot)
        case (nil, let error?):
            if updatedSinceReview { return AppHealth(state: .needsReview, summary: "Needs review", message: error, snapshot: nil) }
            let waiting = error.hasPrefix("Waiting") || error.hasPrefix("Open") || error.hasPrefix("Sign in")
                || error.contains("Keychain") || error.contains("expired")
            return AppHealth(state: waiting ? .waiting : .failing, summary: waiting ? "Needs a step" : "Not working",
                             message: error, snapshot: nil)
        case (nil, nil):
            return AppHealth(state: .waiting, summary: "Checking…", message: nil, snapshot: nil)
        }
    }

    var color: Color {
        switch state {
        case .working: .green
        case .notInstalled, .off: .secondary
        case .waiting, .stale, .needsReview: .orange
        case .failing: .red
        }
    }
}

private struct AppTile: View {
    let app: SupportedApp
    let health: AppHealth
    let selected: Bool

    var body: some View {
        VStack(spacing: 6) {
            AppIcon(bundleID: app.bundleID)
                .frame(width: 48, height: 48)
                .opacity(health.state == .notInstalled || health.state == .off ? 0.45 : 1)
            Text(app.name).font(.callout.weight(.medium)).lineLimit(1)
            HStack(spacing: 4) {
                Circle().fill(health.color).frame(width: 6, height: 6)
                Text(health.summary).font(.caption2.monospacedDigit()).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 10)
            .fill(selected ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.04)))
        .overlay(RoundedRectangle(cornerRadius: 10)
            .stroke(selected ? Color.accentColor : .clear, lineWidth: 1.5))
        .contentShape(Rectangle())
    }
}

private struct AppIcon: View {
    let bundleID: String

    var body: some View {
        if let url = InstalledApp.url(bundleID: bundleID) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().interpolation(.high)
        } else {
            RoundedRectangle(cornerRadius: 11).fill(Color.primary.opacity(0.08))
                .overlay(Image(systemName: "questionmark.app.dashed").font(.title2).foregroundStyle(.secondary))
        }
    }
}

/// A titled, rounded group used in the app detail (a Form can't size itself inside a ScrollView).
private struct Card<Content: View>: View {
    let title: String?
    @ViewBuilder let content: Content

    init(_ title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title { Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary) }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.04)))
    }
}

private struct AppDetail: View {
    let app: SupportedApp
    @ObservedObject var delegate: AppDelegate
    let health: AppHealth

    private var entry: ProviderConfig? { delegate.entry(for: app) }
    private var enabled: Bool { entry.map { $0.enabled ?? true } ?? false }
    private var hidden: Set<String> {
        Set((entry?.option("hide") ?? "").split(separator: ",").map(String.init))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Card {
                HStack(spacing: 12) {
                    AppIcon(bundleID: app.bundleID).frame(width: 36, height: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(app.name).font(.title3.weight(.semibold))
                        Text("\(app.category.title): \(app.category.trait.lowercased())")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Toggle("Show on Dock", isOn: Binding(
                        get: { enabled }, set: { delegate.setApp(app, enabled: $0) }))
                        .toggleStyle(.switch)
                        .disabled(health.state == .notInstalled)
                }
                HStack(spacing: 6) {
                    Circle().fill(health.color).frame(width: 7, height: 7)
                    Text(statusLine).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                }
                if let requirement = app.requirement, health.state != .working {
                    Label(requirement, systemImage: "wrench.and.screwdriver").font(.caption)
                }
            }

            if enabled {
                Card("Show") {
                    ForEach(app.info) { option in
                        let shown = !hidden.contains(option.label)
                        let lastShown = shown && app.info.filter { !hidden.contains($0.label) }.count == 1
                        Toggle(option.title, isOn: Binding(
                            get: { shown }, set: { delegate.setInfo(app, label: option.label, shown: $0) }))
                            .disabled(lastShown)
                    }
                }
                if app.kind == "claude.usage" {
                    Card("Live mode") { ClaudeCodeSetup(delegate: delegate) }
                }
                Card("Look") {
                    StyleEditor(bundleID: app.bundleID,
                                style: delegate.config.styles?[app.bundleID] ?? ChipStyle(), delegate: delegate)
                }
            }

            Card("Source") {
                Text(app.audit.source).font(.caption)
                HStack {
                    Text("Reviewed \(app.audit.reviewed) with \(app.audit.appVersion)")
                    if let installed = InstalledApp.shortVersion(bundleID: app.bundleID) {
                        Text("· you have \(installed)")
                    }
                }
                .font(.caption).foregroundStyle(.secondary)
                if health.state == .needsReview {
                    Label("\(app.name) updated since this source was reviewed and it stopped working. ShinyDock keeps the last good value until it's checked.",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.caption).foregroundStyle(.orange)
                }
            }
        }
    }

    private var statusLine: String {
        switch health.state {
        case .notInstalled: return "\(app.name) isn't installed on this Mac."
        case .off: return "Off. Turn it on to show info on the \(app.name) icon."
        case .working:
            let when = health.snapshot.map { " · updated \($0.fetchedAt.formatted(.relative(presentation: .named)))" } ?? ""
            return "Working: \(health.summary)\(when)"
        default: return health.message ?? health.summary
        }
    }
}

// MARK: - Connections

private struct ConnectionsTab: View {
    @ObservedObject var delegate: AppDelegate
    @ObservedObject var store: SnapshotStore
    @State private var dockApps: [DockApp] = []

    /// Connections grouped by app category, in category order (docs/DESIGN.md, section 2).
    private var groups: [(category: ProviderCategory, entries: [ProviderConfig])] {
        let others = delegate.config.providers.filter { !AppCatalog.isAppKind($0.kind) }
        let byCategory = Dictionary(grouping: others) {
            ProviderCatalog.info(for: $0.kind).category
        }
        return ProviderCategory.allCases.compactMap { category in
            byCategory[category].map { (category, $0) }
        }
    }

    var body: some View {
        Form {
            ForEach(groups, id: \.category) { group in
                Section {
                    ForEach(group.entries, id: \.id) { entry in
                        ConnectionRow(entry: entry, delegate: delegate,
                                      snapshot: store.snapshots[entry.id], error: store.errors[entry.id],
                                      dockApps: dockApps)
                    }
                } header: {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(group.category.title)
                        Text(group.category.trait).font(.caption).foregroundStyle(.secondary).textCase(nil)
                    }
                }
            }
            Section {
                Text("Sources without their own app: API credit, update checks and your own scripts. Choose which Dock icon shows each one.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onAppear { dockApps = DockApp.current() }
    }
}

private struct ConnectionRow: View {
    let entry: ProviderConfig
    @ObservedObject var delegate: AppDelegate
    let snapshot: Snapshot?
    let error: String?
    let dockApps: [DockApp]

    private var info: ProviderInfo { ProviderCatalog.info(for: entry.kind) }
    private var enabled: Bool { entry.enabled ?? true }
    /// The source actually used last time wins (Claude live mode is documented).
    private var isUnofficial: Bool {
        snapshot.map { $0.reliability == .unofficial } ?? info.unofficial
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(info.title).font(.headline)
                        if isUnofficial {
                            Text("Unofficial")
                                .font(.caption2.weight(.medium))
                                .padding(.horizontal, 5).padding(.vertical, 1)
                                .background(Capsule().fill(Color.orange.opacity(0.15)))
                                .foregroundStyle(.orange)
                                .help("Uses an undocumented source that can change or stop working without notice.")
                        }
                    }
                    Text(info.detail).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { enabled },
                    set: { value in delegate.updateProvider(entry.id) { $0.enabled = value } }))
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
            if enabled {
                HStack(spacing: 12) {
                    Picker("Show on", selection: Binding(
                        get: { entry.target },
                        set: { value in delegate.updateProvider(entry.id) { $0.target = value } })) {
                        ForEach(targetChoices, id: \.self) { target in
                            Text(label(for: target)).tag(target)
                        }
                    }
                    .frame(maxWidth: 300)
                    Spacer()
                    StatusText(snapshot: snapshot, error: error)
                }
                SetupControls(entry: entry, setup: info.setup, delegate: delegate)
            }
        }
        .padding(.vertical, 4)
    }

    private var targetChoices: [TileTarget] {
        var choices = dockApps.map { TileTarget.app(bundleID: $0.bundleID) }
        if !choices.contains(entry.target) { choices.insert(entry.target, at: 0) }
        choices.append(.virtual(id: entry.id))
        var seen = Set<TileTarget>()
        return choices.filter { seen.insert($0).inserted }
    }

    private func label(for target: TileTarget) -> String {
        switch target {
        case .app(let bundleID):
            let inDock = dockApps.contains { $0.bundleID == bundleID }
            let name = dockApps.first { $0.bundleID == bundleID }?.title ?? DockApp.name(for: bundleID)
            return inDock ? name : "\(name) (not in Dock)"
        case .virtual:
            return "No icon (menu only)"
        }
    }
}

private struct StatusText: View {
    let snapshot: Snapshot?
    let error: String?

    var body: some View {
        if let snapshot {
            Text(snapshot.summary + (error != nil ? " (stale)" : ""))
                .font(.caption.monospacedDigit())
                .foregroundStyle(error != nil ? .orange : .secondary)
                .lineLimit(1)
        } else if let error {
            Text(error).font(.caption).foregroundStyle(.orange).lineLimit(2)
        } else {
            Text("Waiting…").font(.caption).foregroundStyle(.secondary)
        }
    }
}

private struct SetupControls: View {
    let entry: ProviderConfig
    let setup: ProviderInfo.Setup
    @ObservedObject var delegate: AppDelegate

    var body: some View {
        switch setup {
        case .none:
            EmptyView()
        case .claudeCode:
            ClaudeCodeSetup(delegate: delegate)
        case .apiKey(let optionKey, let defaultAccount):
            APIKeyField(account: entry.option(optionKey) ?? defaultAccount, onSave: { delegate.refreshAll() })
        case .options(let keys):
            ForEach(keys, id: \.self) { key in
                OptionField(key: key, value: entry.option(key) ?? "") { value in
                    delegate.updateProvider(entry.id) { config in
                        var options = config.options ?? [:]
                        options[key] = value
                        config.options = options
                    }
                }
            }
        }
    }
}

private struct ClaudeCodeSetup: View {
    @ObservedObject var delegate: AppDelegate

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(title, systemImage: icon).font(.caption).foregroundStyle(color)
                Spacer()
                buttons
            }
            if let detail {
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
        .onAppear { delegate.refreshClaudeCodeState() }
    }

    private var state: ClaudeCodeConnector.State { delegate.claudeCodeState }

    private var title: String {
        switch state {
        case .connected: "Live mode on"
        case .notConnected: "Live mode (optional)"
        case .changedElsewhere: "Changed by something else"
        case .managedOverride: "Overridden by managed settings"
        case .readOnly: "settings.json is read-only"
        case .unreadable: "Can't read settings.json"
        }
    }

    private var detail: String? {
        switch state {
        case .connected:
            guard let last = ClaudeCodeConnector.lastUpdate else {
                return "Updates after each Claude Code reply, from its documented status line. A project with its own status line skips it."
            }
            return "Last live update \(last.formatted(.relative(presentation: .named)))."
        case .notConnected:
            return "Not needed. For updates after every reply instead of every 5 minutes, ShinyDock can add itself to Claude Code's status line. It asks first and keeps a backup."
        case .changedElsewhere:
            return "The status line no longer runs ShinyDock. A dotfiles sync, another tool or a manual edit replaced it."
        case .managedOverride:
            return "Your organization's Claude Code settings set the status line, so live mode is off. Usage still works."
        case .readOnly:
            return "Copy the setting and add it yourself, or unlock the file."
        case .unreadable(let message):
            return message
        }
    }

    private var icon: String {
        switch state {
        case .connected: "checkmark.circle.fill"
        case .notConnected: "circle"
        default: "exclamationmark.triangle.fill"
        }
    }

    private var color: Color {
        switch state {
        case .connected: .green
        case .notConnected, .managedOverride: .secondary
        default: .orange
        }
    }

    @ViewBuilder
    private var buttons: some View {
        switch state {
        case .connected:
            Button("Turn Off") { delegate.disconnectClaudeCode() }
        case .notConnected:
            Button("Turn On…") { delegate.connectClaudeCode() }
        case .changedElsewhere:
            Button("Reconnect…") { delegate.connectClaudeCode() }
            Button("Forget") { delegate.disconnectClaudeCode() }
        case .readOnly, .unreadable:
            Button("Copy Setting…") { delegate.manualConnect(reason: nil) }
        case .managedOverride:
            EmptyView()
        }
    }
}

private struct APIKeyField: View {
    let account: String
    let onSave: () -> Void
    @State private var key = ""
    @State private var saved = false

    var body: some View {
        HStack {
            SecureField(saved ? "Key saved in Keychain (enter a new one to replace)" : "API key", text: $key)
            Button("Save") {
                guard !key.isEmpty else { return }
                try? KeychainStore.set(key, account: account)
                key = ""
                saved = true
                onSave()
            }
            .disabled(key.isEmpty)
        }
        .onAppear { saved = KeychainStore.get(account: account) != nil }
    }
}

private struct OptionField: View {
    let key: String
    let value: String
    let onCommit: (String) -> Void
    @State private var text = ""

    var body: some View {
        TextField(key.capitalized, text: $text)
            .onSubmit { onCommit(text) }
            .onAppear { text = value }
    }
}

// MARK: - Appearance

private struct StyleEditor: View {
    let bundleID: String
    let style: ChipStyle
    @ObservedObject var delegate: AppDelegate

    var body: some View {
        Picker("Text", selection: binding(\.text, default: "auto")) {
            Text("Auto").tag("auto")
            Text("Black").tag("black")
            Text("White").tag("white")
        }
        .pickerStyle(.segmented)
        Picker("Fade behind text", selection: binding(\.scrim, default: "auto")) {
            Text("Auto").tag("auto")
            Text("None").tag("none")
        }
        .pickerStyle(.segmented)
        LabeledContent("Fade strength") {
            Slider(value: Binding(
                get: { style.scrimOpacity ?? 0.35 },
                set: { value in delegate.updateStyle(bundleID: bundleID) { $0.scrimOpacity = value } }),
                   in: 0...0.8)
        }
        Toggle("Outline and shadow", isOn: Binding(
            get: { style.halo ?? true },
            set: { value in delegate.updateStyle(bundleID: bundleID) { $0.halo = value } }))
        Button("Reset to Auto") { delegate.resetStyle(bundleID: bundleID) }
    }

    private func binding(_ keyPath: WritableKeyPath<ChipStyle, String?>, default fallback: String) -> Binding<String> {
        Binding(
            get: { style[keyPath: keyPath] ?? fallback },
            set: { value in delegate.updateStyle(bundleID: bundleID) { $0[keyPath: keyPath] = value } })
    }
}

// MARK: - General

private struct GeneralTab: View {
    @ObservedObject var delegate: AppDelegate
    @AppStorage("showMenuBarIcon") private var showMenuBarIcon = true

    var body: some View {
        Form {
            Section("Dock") {
                Toggle("Show chips on Dock icons", isOn: Binding(
                    get: { delegate.overlayEnabled },
                    set: { delegate.setOverlay(enabled: $0) }))
                LabeledContent("Accessibility") {
                    if DockAccessibility.isTrusted {
                        Label("Allowed", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    } else {
                        Button("Allow…") { DockAccessibility.requestTrust() }
                    }
                }
            }
            Section("App") {
                Toggle("Open at login", isOn: Binding(
                    get: { delegate.launchAtLogin },
                    set: { delegate.launchAtLogin = $0 }))
                Toggle("Show menu bar icon", isOn: $showMenuBarIcon)
                Text("If you hide it, open ShinyDock again from Applications to bring it back.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Advanced") {
                Button("Open config.json") { delegate.openConfigFile() }
                Button("Refresh all now") { delegate.refreshAll() }
            }
        }
        .formStyle(.grouped)
    }
}
