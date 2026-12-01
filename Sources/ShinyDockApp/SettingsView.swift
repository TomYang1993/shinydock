import AppKit
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

/// The Settings window: Connections (data sources), Appearance (per-icon chip look), General.
struct SettingsView: View {
    static let windowID = "settings"

    @ObservedObject var delegate: AppDelegate
    @ObservedObject var store: SnapshotStore

    var body: some View {
        TabView {
            ConnectionsTab(delegate: delegate, store: store)
                .tabItem { Label("Connections", systemImage: "cable.connector") }
            AppearanceTab(delegate: delegate)
                .tabItem { Label("Appearance", systemImage: "paintbrush") }
            GeneralTab(delegate: delegate)
                .tabItem { Label("General", systemImage: "gearshape") }
        }
        .frame(width: 640, height: 520)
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

// MARK: - Connections

private struct ConnectionsTab: View {
    @ObservedObject var delegate: AppDelegate
    @ObservedObject var store: SnapshotStore
    @State private var dockApps: [DockApp] = []

    /// Connections grouped by app category, in category order (docs/DESIGN.md, section 2).
    private var groups: [(category: ProviderCategory, entries: [ProviderConfig])] {
        let byCategory = Dictionary(grouping: delegate.config.providers) {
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
                Text("Turn a source on, choose which Dock icon shows it, and finish any setup it needs.")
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

private struct AppearanceTab: View {
    @ObservedObject var delegate: AppDelegate

    /// Apps that currently have a chip (enabled providers bound to an app icon).
    private var bundleIDs: [String] {
        let ids = delegate.config.providers.compactMap { entry -> String? in
            guard entry.enabled ?? true, case .app(let id) = entry.target else { return nil }
            return id
        }
        return Array(Set(ids)).sorted { DockApp.name(for: $0) < DockApp.name(for: $1) }
    }

    var body: some View {
        Form {
            if bundleIDs.isEmpty {
                Text("Turn on a connection with a Dock icon to style its chip here.")
                    .foregroundStyle(.secondary)
            }
            ForEach(bundleIDs, id: \.self) { bundleID in
                Section(DockApp.name(for: bundleID)) {
                    StyleEditor(bundleID: bundleID, style: delegate.config.styles?[bundleID] ?? ChipStyle(),
                                delegate: delegate)
                }
            }
            Section {
                Text("Auto picks black or white text from each icon's own colors, with a thin outline and a faint fade behind the text.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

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
