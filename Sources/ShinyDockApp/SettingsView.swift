import AppKit
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

/// The Settings window: Apps (Connect apps > Connected > one app's config),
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
        .frame(minWidth: 860, idealWidth: 900, minHeight: 620, idealHeight: 680)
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

/// "Connect apps": search, category pills and app rows with a Connect button. Connected apps
/// live one level down (the "N connected" pill), and each app's config one level below that,
/// so the catalog never mixes with settings. Only curated, reviewed apps appear (AppCatalog).
private struct AppsTab: View {
    enum Route: Hashable { case connected, app(String) }

    @ObservedObject var delegate: AppDelegate
    @ObservedObject var store: SnapshotStore
    @State private var path: [Route] = []
    @State private var query = ""
    @State private var category: ProviderCategory?
    @State private var dockApps: [DockApp] = []
    @State private var dropTarget: ProviderCategory?
    @AppStorage("buttonLook") private var buttonLook = ButtonLook.standard.rawValue

    var body: some View {
        Group {
            switch path.last {
            case nil: catalog
            case .connected: connectedList
            case .app(let providerID):
                if let app = (allApps + connected).first(where: { $0.providerID == providerID }) {
                    page(title: app.name) { AppDetail(app: app, delegate: delegate, health: health(for: app)) }
                }
            }
        }
        .animation(.easeOut(duration: 0.15), value: path)
        .onAppear { dockApps = DockApp.current() }
    }

    // MARK: Level 1: the catalog

    private var catalog: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Connect apps").font(.title2.weight(.semibold))
                    Spacer()
                    if !connected.isEmpty {
                        Button { path = [.connected] } label: {
                            HStack(spacing: 8) {
                                HStack(spacing: -6) {
                                    ForEach(connected.prefix(4), id: \.providerID) { app in
                                        AppIcon(bundleID: app.bundleID).frame(width: 22, height: 22)
                                            .shadow(color: .black.opacity(0.25), radius: 1)
                                    }
                                }
                                Text("\(connected.count) connected").foregroundStyle(.secondary)
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search apps", text: $query).textFieldStyle(.plain)
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(Capsule().fill(Color.primary.opacity(0.06)))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Pill(title: "All", selected: category == nil) { category = nil }
                        ForEach(ProviderCategory.allCases, id: \.self) { item in
                            Pill(title: item.title, selected: category == item, highlighted: dropTarget == item) {
                                category = item
                            }
                            .dropDestination(for: String.self) { ids, _ in move(ids, to: item) } isTargeted: {
                                dropTarget = $0 ? item : (dropTarget == item ? nil : dropTarget)
                            }
                        }
                    }
                }
                ForEach(sections, id: \.category) { section in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(section.category.title).font(.headline)
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 20), GridItem(.flexible(), spacing: 20)],
                                  alignment: .leading, spacing: 12) {
                            ForEach(section.apps, id: \.providerID) { app in
                                catalogRow(app)
                                    .draggable(app.bundleID) {
                                        AppIcon(bundleID: app.bundleID).frame(width: 40, height: 40)
                                    }
                            }
                        }
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 12)
                        .fill(Color.accentColor.opacity(dropTarget == section.category ? 0.12 : 0)))
                    .dropDestination(for: String.self) { ids, _ in move(ids, to: section.category) } isTargeted: {
                        dropTarget = $0 ? section.category : (dropTarget == section.category ? nil : dropTarget)
                    }
                }
                if sections.isEmpty {
                    Text(dockApps.isEmpty ? "No apps found in your Dock." : "No app in your Dock matches \u{201C}\(query)\u{201D}.")
                        .foregroundStyle(.secondary)
                }
                Text("Drag an app onto another category, or onto a category button above, to move it.")
                    .font(.caption).foregroundStyle(.tertiary)
            }
            .padding(20)
        }
    }

    private func catalogRow(_ app: SupportedApp) -> some View {
        let health = health(for: app)
        let isConnected = delegate.entry(for: app)?.enabled ?? false
        return AppRow(app: app) {
            if health.state == .notInstalled {
                Text("Not installed").font(.callout).foregroundStyle(.tertiary)
            } else if isConnected {
                Button { path = [.connected, .app(app.providerID)] } label: {
                    Label("Connected", systemImage: "checkmark").labelStyle(.titleAndIcon).fixedSize()
                }
                .glassButton(prominent: false, look: look)
            } else {
                Button {
                    delegate.setApp(app, enabled: true)
                    path = [.connected, .app(app.providerID)]
                } label: {
                    if look == .icons {
                        Label("Connect", systemImage: "plus").labelStyle(.titleAndIcon).fixedSize()
                    } else {
                        Text("Connect").fixedSize()
                    }
                }
                .glassButton(prominent: true, look: look)
            }
        }
    }

    // MARK: Level 2: connected apps

    private var connectedList: some View {
        page(title: "Connected") {
            VStack(alignment: .leading, spacing: 4) {
                if connected.isEmpty {
                    Text("Nothing connected yet.").foregroundStyle(.secondary)
                }
                ForEach(connected, id: \.providerID) { app in
                    let health = health(for: app)
                    Button { path.append(.app(app.providerID)) } label: {
                        AppRow(app: app, subtitle: health.message ?? health.summary) {
                            HStack(spacing: 6) {
                                Circle().fill(health.color).frame(width: 7, height: 7)
                                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                            }
                        }
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.04)))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    /// A pushed page: back button + title, then content.
    private func page<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 6) {
                    Button { path.removeLast() } label: {
                        Image(systemName: "chevron.left").font(.body.weight(.semibold))
                    }
                    .glassButton(prominent: false, look: look)
                    .keyboardShortcut(.cancelAction)
                    Text(title).font(.title2.weight(.semibold))
                }
                content()
            }
            .padding(20)
        }
    }

    // MARK: Data

    private var look: ButtonLook { ButtonLook(rawValue: buttonLook) ?? .standard }

    /// Only apps in the Dock, each once: its curated entry (Claude, Codex…) when there is one,
    /// otherwise the CPU & memory fallback; listed under its (possibly user-chosen) category.
    private var allApps: [SupportedApp] {
        var seen = Set<String>()
        return dockApps.compactMap { dockApp in
            guard seen.insert(dockApp.bundleID).inserted else { return nil }
            let app = AppCatalog.app(bundleID: dockApp.bundleID)
                ?? AppCatalog.processApp(bundleID: dockApp.bundleID, name: dockApp.title)
            return delegate.categorized(app)
        }
    }

    /// Everything connected, in the Dock or not (so it can still be turned off).
    private var connected: [SupportedApp] {
        (AppCatalog.apps + delegate.processApps)
            .filter { delegate.entry(for: $0)?.enabled ?? false }
            .map { delegate.categorized($0) }
    }

    private func move(_ bundleIDs: [String], to category: ProviderCategory) -> Bool {
        for id in bundleIDs { delegate.setCategory(bundleID: id, to: category) }
        dropTarget = nil
        return !bundleIDs.isEmpty
    }


    private var sections: [(category: ProviderCategory, apps: [SupportedApp])] {
        let needle = query.trimmingCharacters(in: .whitespaces).lowercased()
        let matches = allApps.filter { app in
            (category == nil || app.category == category)
                && (needle.isEmpty || app.name.lowercased().contains(needle)
                    || app.info.contains { $0.title.lowercased().contains(needle) })
        }
        return ProviderCategory.allCases.compactMap { item in
            let apps = matches.filter { $0.category == item }
            return apps.isEmpty ? nil : (item, apps)
        }
    }

    private func health(for app: SupportedApp) -> AppHealth {
        let entry = delegate.entry(for: app)
        return AppHealth.evaluate(app: app, entry: entry,
                                  snapshot: entry.flatMap { store.snapshots[$0.id] },
                                  error: entry.flatMap { store.errors[$0.id] })
    }
}

/// Icon and name (plus an optional status line), with a trailing accessory.
private struct AppRow<Accessory: View>: View {
    let app: SupportedApp
    var subtitle: String?
    @ViewBuilder let accessory: Accessory

    init(app: SupportedApp, subtitle: String? = nil, @ViewBuilder accessory: () -> Accessory) {
        self.app = app
        self.subtitle = subtitle
        self.accessory = accessory()
    }

    var body: some View {
        HStack(spacing: 12) {
            AppIcon(bundleID: app.bundleID).frame(width: 38, height: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.name).font(.body.weight(.medium)).lineLimit(1)
                if let subtitle {
                    Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            accessory.layoutPriority(1)
        }
        .contentShape(Rectangle())
    }
}

private struct Pill: View {
    let title: String
    let selected: Bool
    var highlighted = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(.callout)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .foregroundStyle(selected ? Color(nsColor: .windowBackgroundColor) : Color.primary)
                .background(Capsule().fill(selected ? Color.primary : Color.primary.opacity(0.07)))
                .overlay(Capsule().strokeBorder(Color.accentColor, lineWidth: highlighted ? 2 : 0))
        }
        .buttonStyle(.plain)
    }
}

/// Liquid Glass button variations, chosen in Settings > General while we settle on one.
enum ButtonLook: String, CaseIterable, Identifiable {
    case standard, tinted, clear, icons
    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: "Glass"
        case .tinted: "Tinted glass"
        case .clear: "Clear glass"
        case .icons: "Glass with icons"
        }
    }

    var detail: String {
        switch self {
        case .standard: "Apple's standard glass buttons; Connect is filled with the accent color."
        case .tinted: "Frosted glass with a soft accent tint that brightens as you press."
        case .clear: "See-through glass that lets the window show through, bold label."
        case .icons: "Standard glass with a + or ✓ symbol."
        }
    }
}

extension View {
    /// Liquid Glass buttons on macOS 26+ (built with the macOS 26 SDK); standard bordered
    /// capsule buttons before that. Labels never wrap.
    @ViewBuilder
    func glassButton(prominent: Bool, look: ButtonLook = .standard) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            switch look {
            case .standard, .icons:
                if prominent {
                    self.buttonStyle(.glassProminent).controlSize(.large)
                } else {
                    self.buttonStyle(.glass).controlSize(.large)
                }
            case .tinted:
                self.buttonStyle(.plain)
                    .font(.callout.weight(.medium))
                    .padding(.horizontal, 16).padding(.vertical, 7)
                    .glassEffect(prominent ? .regular.tint(.accentColor.opacity(0.55)).interactive()
                                           : .regular.interactive(), in: Capsule())
            case .clear:
                self.buttonStyle(.plain)
                    .font(.callout.weight(.semibold))
                    .padding(.horizontal, 16).padding(.vertical, 7)
                    .glassEffect(prominent ? .clear.tint(.accentColor.opacity(0.35)).interactive()
                                           : .clear.interactive(), in: Capsule())
            }
        } else {
            fallbackButton(prominent: prominent)
        }
        #else
        fallbackButton(prominent: prominent)
        #endif
    }

    @ViewBuilder
    private func fallbackButton(prominent: Bool) -> some View {
        if prominent {
            self.buttonStyle(.borderedProminent).buttonBorderShape(.capsule).controlSize(.large)
        } else {
            self.buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.large)
        }
    }
}

/// Side-by-side samples of each button look, to pick one.
private struct ButtonLookPicker: View {
    @AppStorage("buttonLook") private var buttonLook = ButtonLook.standard.rawValue

    var body: some View {
        ForEach(ButtonLook.allCases) { look in
            HStack(spacing: 12) {
                Image(systemName: buttonLook == look.rawValue ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(buttonLook == look.rawValue ? Color.accentColor : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(look.title)
                    Text(look.detail).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button {} label: {
                    if look == .icons { Label("Connect", systemImage: "plus").fixedSize() } else { Text("Connect").fixedSize() }
                }
                .glassButton(prominent: true, look: look)
                Button {} label: { Label("Connected", systemImage: "checkmark").fixedSize() }
                    .glassButton(prominent: false, look: look)
            }
            .contentShape(Rectangle())
            .onTapGesture { buttonLook = look.rawValue }
        }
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
            if error == "Not running" { return AppHealth(state: .off, summary: "Not running", message: nil, snapshot: nil) }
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
                        Text(app.category.title).font(.body.weight(.medium))
                        Text(app.category.trait).font(.caption).foregroundStyle(.secondary)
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
    @AppStorage("chipsOnHoverOnly") private var chipsOnHoverOnly = true
    @AppStorage("limitAlertsAtRest") private var limitAlertsAtRest = false

    var body: some View {
        Form {
            Section("Dock") {
                Toggle("Show chips on Dock icons", isOn: Binding(
                    get: { delegate.overlayEnabled },
                    set: { delegate.setOverlay(enabled: $0) }))
                Picker("Show info", selection: Binding(
                    get: { chipsOnHoverOnly },
                    set: { chipsOnHoverOnly = $0; delegate.refreshOverlay() })) {
                    Text("When I point at an icon").tag(true)
                    Text("Always").tag(false)
                }
                if chipsOnHoverOnly {
                    Toggle("Show a dot when a limit is almost reached", isOn: Binding(
                        get: { limitAlertsAtRest },
                        set: { limitAlertsAtRest = $0; delegate.refreshOverlay() }))
                }
                Text("When you point at an icon, only that icon shows its info. Nothing else appears on the Dock unless you turn on the dot.")
                    .font(.caption).foregroundStyle(.secondary)
                LabeledContent("Accessibility") {
                    if DockAccessibility.isTrusted {
                        Label("Allowed", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    } else {
                        Button("Allow…") { DockAccessibility.requestTrust() }
                    }
                }
            }
            Section("Button style (pick one)") {
                ButtonLookPicker()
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
