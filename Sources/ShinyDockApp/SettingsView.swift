import AppKit
import Combine
import ShinyDockCore
import ShinyDockProviders
import SwiftUI
import UniformTypeIdentifiers

/// The Settings window, "glass tabs": Apps (connect apps > one app's page), Connected (live
/// tiles of what's on > one app's page) and General, picked from tabs in the title bar.
struct SettingsView: View {
    static let windowID = "settings"

    enum Tab: String, CaseIterable { case apps = "Apps", connected = "Connected", general = "General" }

    @ObservedObject var delegate: AppDelegate
    @ObservedObject var store: SnapshotStore
    @State private var tab: Tab = .apps
    /// The looks guide shows for the first 8 seconds after Settings opens, then live usage.
    /// Kept here, not in the tab, so switching tabs doesn't replay it.
    @State private var guideDone = false

    var body: some View {
        Group {
            switch tab {
            case .apps: AppsTab(delegate: delegate, store: store, root: .catalog, guideDone: guideDone)
            case .connected: AppsTab(delegate: delegate, store: store, root: .connected)
            case .general: GeneralTab(delegate: delegate)
            }
        }
        .frame(minWidth: 860, idealWidth: 900, minHeight: 620, idealHeight: 680)
        .task {
            try? await Task.sleep(for: .seconds(8))
            guideDone = true
        }
        .background(SettingsBackground())
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Page", selection: $tab) {
                    ForEach(Tab.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
        }
    }
}

/// A faint cool wash behind the glass cards, so they read as lifted off the window.
private struct SettingsBackground: View {
    var body: some View {
        LinearGradient(colors: [Color.blue.opacity(0.035), Color.purple.opacity(0.025), Color.orange.opacity(0.02)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()
    }
}

extension View {
    /// The one card look used across Settings: lighter than the window, a hairline edge and
    /// a soft shadow.
    func glassCard(cornerRadius: CGFloat = 16) -> some View {
        self
            .background(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.8)))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
            .shadow(color: .black.opacity(0.05), radius: 12, y: 4)
    }
}

/// Small grey capitals above a group of cards.
private struct SectionHeader: View {
    let title: String
    init(_ title: String) { self.title = title }
    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .bold)).tracking(0.6)
            .foregroundStyle(.secondary)
            .padding(.leading, 6)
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
    enum Root { case catalog, connected }
    enum Route: Hashable { case app(String) }

    @ObservedObject var delegate: AppDelegate
    @ObservedObject var store: SnapshotStore
    let root: Root
    @State private var path: [Route] = []
    @State private var query = ""
    @State private var category: ProviderCategory?
    @State private var dockApps: [DockApp] = []
    @State private var dropTarget: ProviderCategory?
    @State private var axTrusted = DockAccessibility.isTrusted
    /// Once true, the looks guide gives way to the live AI usage row.
    var guideDone = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// While the Dock list is empty, check every second so it fills in as soon as it can be read.
    private let axTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            if case .app(let providerID)? = path.last {
                if let app = (allApps + connected).first(where: { $0.providerID == providerID }) {
                    page(title: "") {
                        AppDetail(app: app, delegate: delegate,
                                  sections: sections(for: app).map { (app: $0, health: health(for: $0)) })
                    }
                }
            } else if root == .catalog {
                catalog
            } else {
                connectedList
            }
        }
        .animation(.easeOut(duration: 0.15), value: path)
        .onAppear { dockApps = DockApp.current() }
        .onReceive(axTimer) { _ in
            // Keep trying while the list is empty: right after Accessibility is switched on
            // (or re-switched after a reinstall) the Dock can take a moment to answer.
            guard dockApps.isEmpty else { return }
            let trusted = DockAccessibility.isTrusted
            if trusted != axTrusted { axTrusted = trusted; if trusted { delegate.refreshOverlay() } }
            if trusted { dockApps = DockApp.current() }
        }
    }

    /// Shown instead of an empty list when SmartDock can't read the Dock yet.
    private var accessibilityPrompt: some View {
        VStack(spacing: 12) {
            Image(systemName: "hand.raised.circle.fill")
                .font(.system(size: 40))
                .foregroundStyle(.orange)
            Text("Please enable Accessibility")
                .font(.title3.weight(.semibold))
            Text("SmartDock needs Accessibility to see the apps in your Dock. Turn on SmartDock in System Settings \u{203A} Privacy & Security \u{203A} Accessibility.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 380)
            Button("Open Accessibility Settings") { DockAccessibility.openSettings() }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32).padding(.horizontal, 20)
        .glassCard()
    }

    // MARK: Level 1: the catalog

    private var catalog: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ZStack(alignment: .leading) {
                    let usage = aiUsage
                    if (guideDone || reduceMotion) && !usage.isEmpty {
                        // Live usage sits straight on the window, sliding in from the right.
                        AIUsageRow(items: usage)
                            .padding(.vertical, 8)
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    } else {
                        HStack(spacing: 22) {
                            LooksGuide(examples: looks).fixedSize()
                            Text("Your Dock, with live info").font(.system(size: 21, weight: .bold))
                            Spacer(minLength: 0)
                        }
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(LinearGradient(colors: [Color.white.opacity(0.35), Color.blue.opacity(0.06)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing)))
                        .glassCard(cornerRadius: 20)
                        .transition(.opacity)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .animation(.spring(duration: 0.6, bounce: 0.1), value: guideDone)
                HStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        TextField("Search apps", text: $query).textFieldStyle(.plain)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Capsule().fill(Color.primary.opacity(0.06)))
                    .frame(width: 220)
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
                }
                ForEach(sections, id: \.category) { section in
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(section.category.title)
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                                  alignment: .leading, spacing: 12) {
                            ForEach(section.apps, id: \.providerID) { app in
                                catalogRow(app)
                                    .draggable(app.bundleID) {
                                        AppIcon(bundleID: app.bundleID).frame(width: 40, height: 40)
                                    }
                            }
                        }
                    }
                    .padding(6)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.accentColor.opacity(dropTarget == section.category ? 0.12 : 0)))
                    .dropDestination(for: String.self) { ids, _ in move(ids, to: section.category) } isTargeted: {
                        dropTarget = $0 ? section.category : (dropTarget == section.category ? nil : dropTarget)
                    }
                }
                if dockApps.isEmpty && !axTrusted {
                    accessibilityPrompt
                } else if sections.isEmpty {
                    Text(dockApps.isEmpty ? "No apps found in your Dock." : "No app in your Dock matches \u{201C}\(query)\u{201D}.")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 28).padding(.vertical, 20)
        }
    }

    /// Name on the left, a standard macOS switch on the right. Clicking the row opens the
    /// app's settings; the switch connects or disconnects it.
    private func catalogRow(_ app: SupportedApp) -> some View {
        let health = health(for: app)
        let parts = sections(for: app)
        let isConnected = parts.contains { delegate.entry(for: $0)?.enabled ?? false }
        return CatalogRow(app: app, subtitle: requirement(app), open: { path = [.app(app.providerID)] }) {
            // On turns on the app's main section; off turns every section off.
            Toggle("", isOn: Binding(get: { isConnected }, set: { on in
                // The first card that can run here: the app's own info, else CPU & memory.
                if on, let first = parts.first(where: { AppCatalog.isAvailable(kind: $0.kind) }) {
                    delegate.setApp(first, enabled: true)
                }
                else { for part in parts where delegate.entry(for: part)?.enabled == true { delegate.setApp(part, enabled: false) } }
            }))
                .toggleStyle(.switch)
                .labelsHidden()
                .disabled(health.state == .notInstalled)
        }
    }

    /// Only when the app needs a step before it can be turned on (e.g. installing agy).
    private func requirement(_ app: SupportedApp) -> String? {
        AppCatalog.isAvailable(kind: app.kind) ? nil : app.requirement
    }

    // MARK: Level 2: connected apps

    private var connectedList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if connected.isEmpty {
                    VStack(spacing: 6) {
                        Image(systemName: "dock.rectangle").font(.system(size: 30)).foregroundStyle(.secondary)
                        Text("Nothing connected yet").font(.headline)
                        Text("Turn on an app in Apps and it shows up here.").foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 40)
                    .glassCard(cornerRadius: 20)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                    ForEach(connected, id: \.providerID) { app in
                        Button { path.append(.app(app.providerID)) } label: { connectedTile(app) }
                            .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 28).padding(.vertical, 20)
        }
    }

    /// One connected app: its icon showing what it shows on the Dock right now, its name and
    /// one status line.
    private func connectedTile(_ app: SupportedApp) -> some View {
        let shown = sections(for: app).first { delegate.entry(for: $0)?.enabled == true } ?? app
        let health = health(for: shown)
        let metrics = health.snapshot?.metrics ?? []
        let rings = ActivityRings.values(from: metrics)
        return VStack(spacing: 8) {
            if health.snapshot != nil {
                PreviewIcon(bundleID: app.bundleID, look: OverlayLook(kind: shown.kind), cursor: 0, overlayOpacity: 1,
                            used: UsageWindow.from(metrics).first?.fraction ?? 0,
                            cpu: rings.map { $0.cpu } ?? nil, memoryBytes: rings.map { $0.memory } ?? nil,
                            size: 58)
            } else {
                PreviewIcon(bundleID: app.bundleID, look: OverlayLook(kind: shown.kind), size: 58)
            }
            Text(app.name).font(.body.weight(.semibold)).lineLimit(1)
            HStack(spacing: 5) {
                Circle().fill(health.color).frame(width: 6, height: 6)
                Text(health.snapshot != nil ? health.summary : (health.message ?? health.summary))
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18).padding(.horizontal, 12)
        .glassCard()
        .contentShape(Rectangle())
    }

    /// A pushed page: back button + title, then content.
    private func page<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 6) {
                    Button { path.removeLast() } label: {
                        Image(systemName: "chevron.left").font(.body.weight(.semibold))
                    }
                    .glassButton(prominent: false)
                    .keyboardShortcut(.cancelAction)
                    Text(title).font(.title2.weight(.semibold))
                }
                content()
            }
            .padding(20)
        }
    }

    // MARK: Data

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
    /// One row per app, even when several of its sections are on (its curated entry first).
    private var connected: [SupportedApp] {
        var seen = Set<String>()
        return (AppCatalog.apps + delegate.processApps)
            .filter { delegate.entry(for: $0)?.enabled ?? false }
            .map { app in AppCatalog.app(bundleID: app.bundleID) ?? app }
            .filter { seen.insert($0.bundleID).inserted }
            .map { delegate.categorized($0) }
    }

    /// Every app has a CPU & memory section; apps with a curated trait (usage limits,
    /// storage…) have that section first.
    private func sections(for app: SupportedApp) -> [SupportedApp] {
        let process = app.kind == "process.usage" ? app
            : AppCatalog.processApp(bundleID: app.bundleID, name: app.name)
        let curated = AppCatalog.app(bundleID: app.bundleID)
        return (curated.map { [delegate.categorized($0)] } ?? []) + [delegate.categorized(process)]
    }

    /// Every AI tool in the Dock, least usage left first; tools with no reading yet go last.
    /// The overlay shows the shortest window (UsageWindow.from sorts by length), so that is
    /// the one compared.
    private var aiUsage: [(bundleID: String, used: Double?)] {
        // shortcut: all AI tools in the Dock; switch to the user's chosen apps once that exists.
        allApps.filter { $0.category == .aiTools && OverlayLook(kind: $0.kind) == .fill }.map { app in
            let snapshot = delegate.entry(for: app).flatMap { store.snapshots[$0.id] }
            return (app.bundleID, snapshot.flatMap { UsageWindow.from($0.metrics).first?.fraction })
        }
        .sorted { ($0.used ?? -1) > ($1.used ?? -1) }
    }

    /// One picture per look, each on an app from this Dock when there is one.
    private var looks: [(look: OverlayLook, bundleID: String, caption: String)] {
        func pick(_ category: ProviderCategory, _ look: OverlayLook) -> String? {
            allApps.first { $0.category == category && OverlayLook(kind: $0.kind) == look }?.bundleID
        }
        var result: [(look: OverlayLook, bundleID: String, caption: String)] = [
            (.fill, pick(.aiTools, .fill) ?? "com.anthropic.claudefordesktop", "AI tools\nusage left"),
        ]
        if let drive = pick(.cloudDrives, .storage) { result.append((.storage, drive, "Cloud drives\nhow full")) }
        // Three different apps for CPU only, memory only, and both.
        var others = allApps.filter { OverlayLook(kind: $0.kind) == .rings }.map(\.bundleID)
        for fallback in ["com.apple.finder", "com.apple.Safari", "com.apple.Notes"] where others.count < 3 {
            if !others.contains(fallback) { others.append(fallback) }
        }
        result.append((.cpu, others[0], "Other apps\nCPU"))
        result.append((.memory, others[1], "Other apps\nmemory"))
        result.append((.rings, others[2], "Other apps\nCPU + memory"))
        return result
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
/// A catalog row that says what it does only when pointed at: the card tints and lifts, a
/// grip fades in on the left (it can be dragged to another category) and a blue gear by the
/// switch says a click opens the app's settings page. At rest it's just icon, name, switch.
private struct CatalogRow<Accessory: View>: View {
    let app: SupportedApp
    var subtitle: String?
    let open: () -> Void
    @ViewBuilder let accessory: Accessory
    @State private var hovering = false

    init(app: SupportedApp, subtitle: String? = nil, open: @escaping () -> Void,
         @ViewBuilder accessory: () -> Accessory) {
        self.app = app
        self.subtitle = subtitle
        self.open = open
        self.accessory = accessory()
    }

    var body: some View {
        HStack(spacing: 8) {
            Grip()
                .opacity(hovering ? 0.5 : 0)
                .onHover { inside in
                    if inside { NSCursor.openHand.push() } else { NSCursor.pop() }
                }
                .help("Drag to another category")
            AppRow(app: app, subtitle: subtitle) {
                HStack(spacing: 10) {
                    Button(action: open) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.accentColor)
                            .frame(width: 24, height: 24)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("\(app.name) settings")
                    .opacity(hovering ? 1 : 0)
                    accessory
                }
            }
        }
        .padding(.leading, 6).padding(.trailing, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color.accentColor.opacity(hovering ? 0.07 : 0)))
        .glassCard()
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(Color.accentColor.opacity(hovering ? 0.35 : 0), lineWidth: 1))
        .shadow(color: Color.accentColor.opacity(hovering ? 0.14 : 0), radius: 10, y: 4)
        .offset(y: hovering ? -1 : 0)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .onTapGesture(perform: open)
        .animation(.easeOut(duration: 0.15), value: hovering)
    }
}

/// Six small dots, the usual "you can drag this" handle.
private struct Grip: View {
    var body: some View {
        VStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: 3) {
                    Circle().frame(width: 3, height: 3)
                    Circle().frame(width: 3, height: 3)
                }
            }
        }
        .foregroundStyle(.primary)
        .frame(width: 12, height: 24)
        .contentShape(Rectangle())
    }
}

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

extension View {
    /// Liquid Glass buttons on macOS 26+ (built with the macOS 26 SDK); standard bordered
    /// capsule buttons before that. Labels never wrap.
    @ViewBuilder
    func glassButton(prominent: Bool) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            if prominent {
                self.buttonStyle(.glassProminent).controlSize(.large)
            } else {
                self.buttonStyle(.glass).controlSize(.large)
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

/// One app's page, "glass cards": the app's icon and what it's showing, then a card per kind
/// of info it can show (its category's trait first, then CPU & memory, which every app has).
/// Only one card can be on at a time: the one that's on opens up with previews and options,
/// the others fold into a single line with their switch.
private struct AppDetail: View {
    let app: SupportedApp
    @ObservedObject var delegate: AppDelegate
    let sections: [(app: SupportedApp, health: AppHealth)]

    private var on: (app: SupportedApp, health: AppHealth)? {
        sections.first { delegate.entry(for: $0.app)?.enabled == true }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            ForEach(sections.indices, id: \.self) { index in
                SectionCard(app: sections[index].app, delegate: delegate, health: sections[index].health,
                            others: sections.indices.filter { $0 != index }.map { sections[$0].app },
                            showsLiveMode: sections[index].app.kind == "claude.usage")
            }
        }
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
        .animation(.spring(duration: 0.35, bounce: 0.15), value: on?.app.providerID)
        .onAppear(perform: keepOneOn)
    }

    private var header: some View {
        HStack(spacing: 16) {
            AppIcon(bundleID: app.bundleID).frame(width: 64, height: 64)
            VStack(alignment: .leading, spacing: 3) {
                Text(app.name).font(.system(size: 24, weight: .bold)).lineLimit(1)
                HStack(spacing: 6) {
                    Circle().fill(on?.health.color ?? .secondary).frame(width: 7, height: 7)
                    Text(headerStatus).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer()
        }
        .padding(.horizontal, 4).padding(.bottom, 2)
    }

    private var headerStatus: String {
        guard let on else { return "Not on the Dock" }
        let title = SectionCard.title(for: on.app)
        if on.health.state == .working, let snapshot = on.health.snapshot {
            return "Showing \(title) · updated \(snapshot.fetchedAt.formatted(.relative(presentation: .named)))"
        }
        return "Showing \(title)"
    }

    /// Settings saved before cards were exclusive may have two on: keep the first.
    private func keepOneOn() {
        let on = sections.map(\.app).filter { delegate.entry(for: $0)?.enabled == true }
        for extra in on.dropFirst() { delegate.setApp(extra, enabled: false) }
        // A card whose tool went missing (e.g. agy uninstalled) falls back to CPU & memory.
        if let only = on.first, !AppCatalog.isAvailable(kind: only.kind),
           let fallback = sections.map(\.app).first(where: { $0.kind == "process.usage" }) {
            delegate.setApp(only, enabled: false)
            delegate.setApp(fallback, enabled: true)
        }
    }
}

/// One kind of info for one app. Open (when it's on, or needs a setup step first): title and
/// switch, a strip of previews on the app's own icon beside its options, then where the info
/// comes from. Folded (when it's off): one line with its switch.
private struct SectionCard: View {
    let app: SupportedApp
    @ObservedObject var delegate: AppDelegate
    let health: AppHealth
    /// The app's other cards; turning this one on turns them off.
    var others: [SupportedApp] = []
    /// Claude's optional live mode, shown inside its open card.
    var showsLiveMode = false

    private var entry: ProviderConfig? { delegate.entry(for: app) }
    private var enabled: Bool { entry.map { $0.enabled ?? true } ?? false }
    private var hidden: Set<String> {
        Set((entry?.option("hide") ?? "").split(separator: ",").map(String.init))
    }
    private var isProcess: Bool { app.kind == "process.usage" }
    private var isPikPak: Bool { app.kind == "pikpak.storage" }
    private var look: OverlayLook { OverlayLook(kind: app.kind) }
    /// PikPak's step-by-step setup; only used on that card.
    @StateObject private var pikpakSetup = PikPakSetupModel()
    @AppStorage("chipsOnHoverOnly") private var chipsOnHoverOnly = true
    /// Its helper tool is installed (e.g. agy for Antigravity), and for PikPak, every setup
    /// step is done: the switch stays off until then.
    private var available: Bool {
        guard AppCatalog.isAvailable(kind: app.kind) else { return false }
        return !isPikPak || pikpakSetup.isReady
    }
    /// Off but waiting on a setup step: stays open so the steps are visible.
    private var needsSetup: Bool { !enabled && !available && health.state != .notInstalled }
    private var open: Bool { enabled || needsSetup }

    static func title(for app: SupportedApp) -> String {
        app.kind == "process.usage" ? "CPU & memory" : app.category.title
    }
    private var title: String { Self.title(for: app) }

    var body: some View {
        Group {
            if open { openCard } else { foldedCard }
        }
        .transition(.opacity)
    }

    // MARK: Folded

    private var foldedCard: some View {
        HStack(spacing: 14) {
            badge(size: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.semibold).lineLimit(1)
                if health.state == .notInstalled {
                    Text("\(app.name) isn't installed on this Mac.").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            toggle
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color(nsColor: .controlBackgroundColor).opacity(0.5)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.5))
    }

    // MARK: Open

    private var openCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                badge(size: 34)
                Text(title).font(.system(size: 14, weight: .semibold))
                Spacer()
                toggle
            }
            if health.state != .working {
                HStack(spacing: 6) {
                    Circle().fill(health.color).frame(width: 7, height: 7)
                    Text(statusLine).font(.callout).foregroundStyle(.secondary).lineLimit(2)
                }
            }
            if let requirement = app.requirement, health.state != .working || !available {
                Label(requirement, systemImage: "wrench.and.screwdriver").font(.callout)
            }
            if isPikPak, health.state != .notInstalled {
                PikPakSetup(model: pikpakSetup)
            }
            if enabled {
                previewPanel
                if app.kind == "dsh.usage" {
                    DeepSeekOptions(app: app, delegate: delegate)
                }
                if look == .fill || look == .storage {
                    OverlayStyleOptions(app: app, delegate: delegate, look: look)
                }
                if showsLiveMode {
                    ClaudeCodeSetup(delegate: delegate)
                }
            }
            Divider()
            source
        }
        .padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 16)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(Color(nsColor: .controlBackgroundColor).opacity(0.8)))
        .overlay(alignment: .top) {
            if enabled {
                LinearGradient(colors: [tint, tint.opacity(0.7), tint.opacity(0)],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(height: 3)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
        .shadow(color: (enabled ? tint : .black).opacity(enabled ? 0.16 : 0.05), radius: 20, y: 8)
    }

    /// The app's own icon as the Dock shows it: plain and on hover (or, with "Always", just
    /// always), and when it's running low, beside what it shows.
    private var previewPanel: some View {
        let metrics = health.snapshot?.metrics ?? []
        let windows = UsageWindow.from(metrics)
        let used = windows.first?.fraction ?? 0.36
        let rings = ActivityRings.values(from: metrics)
        // DeepSeek showing today's spend: its own samples (money on the icon, filling up).
        let spendNow = DeepSeekPreview.window(kind: app.kind, options: entry?.options, used: min(used, 0.79))
            .map { sample in windows.first.flatMap { $0.isSpend ? $0 : nil } ?? sample }
        let spendBusy = DeepSeekPreview.window(kind: app.kind, options: entry?.options, used: 0.9)
        // With "Always" there's no hover: the info is simply on the icon, no cursor.
        let cursor: Double = chipsOnHoverOnly ? 1 : 0
        return HStack(alignment: .center, spacing: 22) {
            if chipsOnHoverOnly {
                previewFrame("Default") { PreviewIcon(bundleID: app.bundleID, look: look, size: 58) }
            }
            previewFrame(chipsOnHoverOnly ? "On hover" : "Always") {
                PreviewIcon(bundleID: app.bundleID, look: look, pointing: true, cursor: cursor, overlayOpacity: 1,
                            used: min(used, 0.79),
                            cpu: rings.map { $0.cpu } ?? 38,
                            memoryBytes: rings.map { $0.memory }
                                ?? Double(ProcessInfo.processInfo.physicalMemory) * 0.18,
                            size: 58, window: spendNow)
            }
            switch look {
            case .fill:
                previewFrame(spendBusy == nil ? "Running low" : "Busy day") {
                    PreviewIcon(bundleID: app.bundleID, look: .fill, pointing: true, cursor: cursor, overlayOpacity: 1,
                                used: 0.88, size: 58, window: spendBusy)
                }
            case .storage:
                previewFrame("Nearly full") {
                    PreviewIcon(bundleID: app.bundleID, look: .storage, pointing: true, cursor: cursor, overlayOpacity: 1,
                                used: 0.88, size: 58)
                }
            default:
                EmptyView()
            }
            Spacer(minLength: 12)
            if app.info.count > 1 {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(app.info) { option in
                        infoRow(option, windows: windows, metrics: metrics)
                    }
                }
                .frame(maxWidth: 250)
            } else if look == .rings {
                VStack(alignment: .leading, spacing: 8) {
                    legend("CPU", color: ActivityRings.cpuColor)
                    legend("Memory", color: ActivityRings.memoryColor)
                }
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(LinearGradient(colors: [Color.primary.opacity(0.03), Color.primary.opacity(0.06)],
                                 startPoint: .top, endPoint: .bottom)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5))
    }

    /// One thing it can show, with its current value, and a switch (the last one stays on).
    private func infoRow(_ option: SupportedApp.InfoOption, windows: [UsageWindow], metrics: [Metric]) -> some View {
        let shown = !hidden.contains(option.label)
        let lastShown = shown && app.info.filter { !hidden.contains($0.label) }.count == 1
        let value: String? = windows.first { $0.label == option.label }.map {
            $0.isStorage ? "\($0.percent)% used" : "\(100 - $0.percent)% left"
        } ?? metrics.lazy.compactMap { metric -> String? in
            switch metric {
            case .text(let label, let value) where label == option.label: return value
            case .quantity(let label, let value, let unit) where label == option.label:
                return Snapshot.format(value, unit: unit)
            default: return nil
            }
        }.first
        return HStack(spacing: 10) {
            Text(option.title.replacingOccurrences(of: " limit", with: "")).lineLimit(1)
            Spacer(minLength: 6)
            if let value { Text(value).font(.callout).foregroundStyle(.secondary).monospacedDigit() }
            // DeepSeek's "On the icon" tabs decide what it shows; these are just its numbers.
            if app.kind != "dsh.usage" {
                Toggle(option.title, isOn: Binding(
                    get: { shown }, set: { delegate.setInfo(app, label: option.label, shown: $0) }))
                    .toggleStyle(.switch).labelsHidden()
                    .disabled(lastShown)
            }
        }
    }

    private func previewFrame<Content: View>(_ caption: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 6) {
            content()
            Text(caption).font(.caption).foregroundStyle(.secondary)
        }
    }

    private func legend(_ title: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().strokeBorder(color, lineWidth: 3).frame(width: 14, height: 14)
            Text(title).font(.callout).foregroundStyle(.secondary)
        }
    }

    // MARK: Parts

    private var toggle: some View {
        Toggle("Show on Dock", isOn: Binding(get: { enabled }, set: { setEnabled($0) }))
            .toggleStyle(.switch)
            .labelsHidden()
            .help("Show on Dock")
            .disabled(health.state == .notInstalled || (!enabled && !available))
    }

    private func badge(size: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.47, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).fill(tint.gradient))
    }

    /// One card per app on the Dock at a time.
    private func setEnabled(_ on: Bool) {
        if on {
            for other in others where delegate.entry(for: other)?.enabled == true {
                delegate.setApp(other, enabled: false)
            }
        }
        delegate.setApp(app, enabled: on)
    }

    private var symbol: String {
        if isProcess { return "gauge.with.dots.needle.33percent" }
        switch app.category {
        case .aiTools: return "sparkles"
        case .cloudDrives: return "externaldrive.fill.badge.icloud"
        case .developerTools: return "hammer.fill"
        default: return "info.circle.fill"
        }
    }

    private var tint: Color {
        if isProcess { return ActivityRings.cpuColor }
        switch app.category {
        case .aiTools: return .green
        case .cloudDrives: return .gray
        default: return .blue
        }
    }

    /// Where it comes from, on one quiet line; details on hover.
    @ViewBuilder private var source: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(app.audit.source).lineLimit(1).truncationMode(.tail)
                // DeepSeek with an API key reads the official API; without one, Harness's file.
                if ProviderCatalog.info(for: app.kind).unofficial,
                   !(app.kind == "dsh.usage" && DeepSeekOptions.keySaved) { UnofficialPill() }
                Spacer(minLength: 8)
                Group {
                    if !isProcess, let installed = InstalledApp.shortVersion(bundleID: app.bundleID) {
                        Text("Reviewed \(app.audit.reviewed) · you have \(installed)")
                    } else {
                        Text("Reviewed \(app.audit.reviewed)")
                    }
                }
                .lineLimit(1)
                .help("Reviewed \(app.audit.reviewed) with \(app.audit.appVersion)")
            }
            .font(.caption).foregroundStyle(.secondary)
            if health.state == .needsReview {
                Label("\(app.name) updated since this source was reviewed and it stopped working. SmartDock keeps the last good value until it's checked.",
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.caption).foregroundStyle(.orange)
            }
        }
    }

    private var statusLine: String {
        switch health.state {
        case .notInstalled: return "\(app.name) isn't installed on this Mac."
        case .off: return "Off."
        case .working: return "Working: \(health.summary)"
        default: return health.message ?? health.summary
        }
    }
}

/// For one AI tool or cloud drive: which look its hover overlay uses (the glass fill or one
/// of the dot designs), and for the dot designs, their colour, shape, motion, strength and
/// backdrop. Each tile draws this app's own icon in that design.
private struct OverlayStyleOptions: View {
    let app: SupportedApp
    @ObservedObject var delegate: AppDelegate
    let look: OverlayLook
    @AppStorage private var raw: String
    /// The fine-tuning rows stay folded away until asked for.
    @State private var showsAdvanced = false

    init(app: SupportedApp, delegate: AppDelegate, look: OverlayLook) {
        self.app = app
        self.delegate = delegate
        self.look = look
        _raw = AppStorage(wrappedValue: "", OverlayStyle.key(bundleID: app.bundleID))
    }

    private var style: OverlayStyle { OverlayStyle.decode(raw, ai: look == .fill) }

    private func update(_ change: (inout OverlayStyle) -> Void) {
        var next = style
        change(&next)
        raw = next.encoded
        delegate.refreshOverlay()
    }

    private func binding<Value>(_ path: WritableKeyPath<OverlayStyle, Value>) -> Binding<Value> {
        Binding(get: { style[keyPath: path] }, set: { value in update { $0[keyPath: path] = value } })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Style").fontWeight(.semibold)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(OverlayStyle.offered(ai: look == .fill)) { design in tile(design) }
                }
                .padding(.vertical, 2)
            }
            if style.design == .cover {
                CoverPicker(app: app, style: style) { name in
                    update { $0.cover = name }
                }
            }
            if style.design != .glass || (app.category == .aiTools && look == .fill) {
                DisclosureGroup("Advanced", isExpanded: $showsAdvanced) {
                    VStack(alignment: .leading, spacing: 14) { advanced }
                        .padding(.top, 10)
                }
            }
        }
    }

    @ViewBuilder private var advanced: some View {
        if style.design == .glass {
            if app.category == .aiTools, look == .fill {
                LowQuotaOptions(app: app, delegate: delegate)
            }
        } else if style.design == .cover {
            row("Motion") {
                Picker("Motion", selection: binding(\.motion)) {
                    Text("Still").tag(OverlayStyle.Motion.still)
                    Text("Intro").tag(OverlayStyle.Motion.intro)
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
            }
        } else {
            row("Colour") {
                Picker("Colour", selection: binding(\.palette)) {
                    Text(look == .storage ? "Grey" : "Battery").tag(OverlayStyle.Palette.battery)
                    Text("White").tag(OverlayStyle.Palette.white)
                    Text("Icon tint").tag(OverlayStyle.Palette.tint)
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
            }
            row("Dot shape") {
                Picker("Dot shape", selection: binding(\.shape)) {
                    Text("Round").tag(OverlayStyle.DotShape.round)
                    Text("Square").tag(OverlayStyle.DotShape.square)
                    Text("Fine").tag(OverlayStyle.DotShape.fine)
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
            }
            row("Motion") {
                Picker("Motion", selection: binding(\.motion)) {
                    Text("Still").tag(OverlayStyle.Motion.still)
                    Text("Intro").tag(OverlayStyle.Motion.intro)
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
            }
            row("Dot strength") {
                Slider(value: binding(\.strength), in: 0.2...1).frame(width: 220)
            }
            row("Backdrop") {
                Slider(value: binding(\.backdrop), in: 0...1).frame(width: 220)
            }
        }
    }

    private func tile(_ design: OverlayStyle.Design) -> some View {
        let selected = style.design == design
        var preview = style
        preview.design = design
        preview.motion = .still
        return Button { update { $0.design = design } } label: {
            VStack(spacing: 2) {
                PreviewIcon(bundleID: app.bundleID, look: look, pointing: true, cursor: 0, overlayOpacity: 1,
                            used: look == .storage ? 0.63 : (design == .cover ? 0.65 : 0.28), size: 54, style: preview,
                            window: DeepSeekPreview.window(kind: app.kind, options: delegate.entry(for: app)?.options,
                                                           used: 0.4))
                Text(design.title).font(.caption).lineLimit(1)
            }
            .frame(width: 84)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(selected ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.03)))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(selected ? Color.accentColor : Color.primary.opacity(0.06), lineWidth: selected ? 1.5 : 0.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(design.title)
    }

    private func row<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        HStack {
            Text(title)
            Spacer()
            content()
        }
    }
}

/// "Image cover": which picture lies over the icon. Click Choose, or drop a picture on the
/// thumbnail. The picture is copied into SmartDock, so the original can move or go.
private struct CoverPicker: View {
    let app: SupportedApp
    let style: OverlayStyle
    let onChange: (String?) -> Void
    @State private var dropping = false

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let image = CoverImages.image(for: style.cover, bundleID: app.bundleID) {
                    Image(nsImage: image).resizable().aspectRatio(contentMode: .fill)
                } else {
                    Color.secondary.opacity(0.2)
                }
            }
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(dropping ? Color.accentColor : Color.primary.opacity(0.1), lineWidth: dropping ? 2 : 0.5))
            .dropDestination(for: URL.self) { urls, _ in
                guard let url = urls.first else { return false }
                return use(url)
            } isTargeted: { dropping = $0 }
            Text(style.cover == nil ? "Default picture" : "Your picture")
            Spacer()
            if style.cover != nil {
                Button("Use default") {
                    CoverImages.remove(style.cover)
                    onChange(nil)
                }
            }
            Button("Choose…") { choose() }
        }
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.prompt = "Use Picture"
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        _ = use(url)
    }

    @discardableResult
    private func use(_ url: URL) -> Bool {
        guard let name = CoverImages.importImage(from: url, bundleID: app.bundleID, replacing: style.cover) else { return false }
        onChange(name)
        return true
    }
}

/// For one AI tool: what happens when it's almost out. The "Almost out" preview above shows it.
private struct LowQuotaOptions: View {
    let app: SupportedApp
    @ObservedObject var delegate: AppDelegate
    @AppStorage private var style: String

    init(app: SupportedApp, delegate: AppDelegate) {
        self.app = app
        self.delegate = delegate
        _style = AppStorage(wrappedValue: LowQuotaStyle.global, LowQuotaStyle.key(bundleID: app.bundleID))
    }

    var body: some View {
        HStack {
            Text("When it's almost out")
            Spacer()
            Picker("When it's almost out", selection: Binding(
                get: { style }, set: { style = $0; delegate.refreshOverlay() })) {
                Text("Red pill").tag(LowQuotaStyle.pill.rawValue)
                Text("Gentle pulse").tag(LowQuotaStyle.pulse.rawValue)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
        }
    }
}


// MARK: - Claude Code live mode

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
            return "Not needed. For updates after every reply instead of every 5 minutes, SmartDock can add itself to Claude Code's status line. It asks first and keeps a backup."
        case .changedElsewhere:
            return "The status line no longer runs SmartDock. A dotfiles sync, another tool or a manual edit replaced it."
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

// MARK: - General

private struct GeneralTab: View {
    @ObservedObject var delegate: AppDelegate
    @AppStorage("showMenuBarIcon") private var showMenuBarIcon = true
    @AppStorage("chipsOnHoverOnly") private var chipsOnHoverOnly = true

    /// The two example icons in the top card: an AI tool's fill and an app's rings.
    private var fillExample: String {
        InstalledApp.url(bundleID: "com.anthropic.claudefordesktop") != nil ? "com.anthropic.claudefordesktop" : "com.apple.Safari"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 18) {
                    HStack(spacing: 12) {
                        PreviewIcon(bundleID: fillExample, look: .fill, cursor: 0, overlayOpacity: 1, used: 0.38, size: 46)
                        PreviewIcon(bundleID: "com.apple.finder", look: .rings, cursor: 0, overlayOpacity: 1, size: 46)
                    }
                    .padding(.horizontal, 12).padding(.top, 8).padding(.bottom, 4)
                    .background(DockShelf())
                    .opacity(delegate.overlayEnabled ? 1 : 0.45)
                    Text("Show info on Dock icons").font(.system(size: 14, weight: .semibold))
                    Spacer()
                    Toggle("Show info on Dock icons", isOn: Binding(
                        get: { delegate.overlayEnabled },
                        set: { delegate.setOverlay(enabled: $0) }))
                        .toggleStyle(.switch).labelsHidden()
                }
                .padding(18)
                .glassCard(cornerRadius: 20)

                Text("Chips need the Dock at the bottom of the screen. A Dock on the left or right isn't supported yet.")
                    .font(.caption).foregroundStyle(.secondary)
                    .padding(.horizontal, 4)

                VStack(alignment: .leading, spacing: 8) {
                    SectionHeader("Dock")
                    VStack(spacing: 0) {
                        row {
                            Text("Show info")
                            Spacer()
                            Picker("Show info", selection: Binding(
                                get: { chipsOnHoverOnly },
                                set: { chipsOnHoverOnly = $0; delegate.refreshOverlay() })) {
                                Text("On hover").tag(true)
                                Text("Always").tag(false)
                            }
                            .pickerStyle(.segmented).labelsHidden().fixedSize()
                        }
                        Divider().padding(.leading, 16)
                        row {
                            if DockAccessibility.isTrusted {
                                Circle().fill(.green).frame(width: 7, height: 7)
                                Text("Accessibility allowed")
                                Spacer()
                            } else {
                                Circle().fill(.orange).frame(width: 7, height: 7)
                                Text("Accessibility")
                                Spacer()
                                Button("Allow…") { DockAccessibility.openSettings() }
                            }
                        }
                    }
                    .glassCard()
                }

                VStack(alignment: .leading, spacing: 8) {
                    SectionHeader("App")
                    VStack(spacing: 0) {
                        row {
                            Text("Open at login")
                            Spacer()
                            Toggle("Open at login", isOn: Binding(
                                get: { delegate.launchAtLogin },
                                set: { delegate.launchAtLogin = $0 }))
                                .toggleStyle(.switch).labelsHidden()
                        }
                        Divider().padding(.leading, 16)
                        row {
                            Text("Menu bar icon")
                            Spacer()
                            Toggle("Menu bar icon", isOn: $showMenuBarIcon).toggleStyle(.switch).labelsHidden()
                        }
                        Divider().padding(.leading, 16)
                        row {
                            Text("Refresh all apps")
                            Spacer()
                            Button("Refresh Now") { delegate.refreshAll() }
                        }
                    }
                    .glassCard()
                }

                Text("SmartDock \(StatusMenu.appVersion)")
                    .font(.caption).foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 28).padding(.vertical, 20)
        }
    }

    private func row<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        HStack(spacing: 10) { content() }
            .padding(.horizontal, 16).padding(.vertical, 11)
            .frame(minHeight: 44)
    }
}

/// DeepSeek's own settings: what the icon shows (budget left or today's spend), the amount
/// it's measured against, and the optional API key for DeepSeek's official balance API.
private struct DeepSeekOptions: View {
    let app: SupportedApp
    @ObservedObject var delegate: AppDelegate
    @State private var hasKey = DeepSeekOptions.keySaved
    @State private var keyDraft = ""
    @State private var amountDraft = ""
    @State private var pendingCommit: Task<Void, Never>?
    @FocusState private var amountFocused: Bool

    static var account: String { DeepSeekHarnessUsageProvider.defaultKeychainAccount }
    static var keySaved: Bool { !(KeychainStore.get(account: account) ?? "").isEmpty }
    static let keysPage = URL(string: "https://platform.deepseek.com/api_keys")!

    private var settings: DeepSeekDisplay.Settings { DeepSeekDisplay.Settings(options: delegate.entry(for: app)?.options) }
    private var amountKey: String { settings.mode == .budget ? "budget" : "dailyLimit" }
    private var amount: Double { settings.mode == .budget ? settings.budget : settings.dailyLimit }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            row("On the icon") {
                Picker("On the icon", selection: Binding(
                    get: { settings.mode },
                    set: { mode in
                        commitAmount()
                        delegate.setOption(app, key: "show", value: mode == .budget ? nil : mode.rawValue)
                        amountDraft = Self.format(mode == .budget ? settings.budget : settings.dailyLimit)
                    })) {
                    Text("Budget left").tag(DeepSeekDisplay.Mode.budget)
                    Text("Today's spend").tag(DeepSeekDisplay.Mode.today)
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
            }
            row(settings.mode == .budget ? "Budget" : "Daily limit") {
                HStack(spacing: 4) {
                    Text("¥").foregroundStyle(.secondary)
                    TextField("Amount", text: $amountDraft)
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                        .focused($amountFocused)
                        .onSubmit(commitAmount)
                }
            }
            if settings.mode == .budget {
                Text("The icon shows how much of this budget is left. A balance above it shows 100%.")
                    .font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            row("API key") {
                if hasKey {
                    HStack(spacing: 10) {
                        Label("Saved in Keychain", systemImage: "lock.fill").foregroundStyle(.secondary)
                        Button("Remove") {
                            KeychainStore.delete(account: Self.account)
                            hasKey = false
                            delegate.reloadProviders()
                        }
                    }
                } else {
                    HStack(spacing: 8) {
                        SecureField("sk-…", text: $keyDraft)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 200)
                            .onSubmit(saveKey)
                        Button("Save", action: saveKey)
                            .disabled(keyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        Link("Get a key", destination: Self.keysPage)
                    }
                }
            }
        }
        .onAppear { amountDraft = Self.format(amount) }
        .onChange(of: amountFocused) { _, focused in if !focused { commitAmount() } }
        // Saves a moment after typing stops, so the icon follows without pressing Return.
        .onChange(of: amountDraft) { _, _ in
            pendingCommit?.cancel()
            pendingCommit = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 700_000_000)
                guard !Task.isCancelled, Double(amountDraft.replacingOccurrences(of: ",", with: "")) ?? 0 > 0 else { return }
                commitAmount()
            }
        }
    }

    /// Saves the typed amount if it's a positive number; otherwise puts the saved one back.
    private func commitAmount() {
        let typed = amountDraft.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces)
        guard let value = Double(typed), value > 0 else {
            amountDraft = Self.format(amount)
            return
        }
        guard value != amount else { return }
        delegate.setOption(app, key: amountKey, value: Self.format(value))
    }

    private func saveKey() {
        let key = keyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty, (try? KeychainStore.set(key, account: Self.account)) != nil else { return }
        keyDraft = ""
        hasKey = true
        delegate.reloadProviders()
    }

    /// "100", "12.5"
    static func format(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.2f", value)
    }

    private func row<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        HStack {
            Text(title)
            Spacer()
            content()
        }
    }
}
