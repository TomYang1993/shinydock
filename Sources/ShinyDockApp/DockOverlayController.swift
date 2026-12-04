import AppKit
import ApplicationServices
import Combine
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

/// Draws small info "chips" over native Dock icons in click-through panels.
///
/// Event-driven and idle at rest (see docs/DESIGN.md, "Efficiency budget"):
/// - Dock geometry is read only after something might have changed it: an AXObserver event
///   from the Dock, an app launching/quitting, a Space or display change, the mouse leaving
///   the Dock, or a slow 5 s safety check. Never on a fast timer.
/// - Any change hides chips at once; two equal reads 0.3 s apart (`DockSettleTracker`)
///   bring them back. We never follow Dock animations: a chip that slides after an icon
///   always trails it, and a launch bounce isn't visible to Accessibility at all.
/// - A click in the Dock, or any app launching, hides chips too, and they stay hidden until
///   every launching app has finished (its icon stops bouncing) and the Dock is still again.
/// - Hover is resolved from cached icon frames on mouse-move events, with no AX calls.
///   Magnification off: the hovered chip expands. Magnification on: chips hide while the
///   mouse is over the Dock.
/// - A panel is only touched when its content or frame actually changes, so a resting Dock
///   costs no redraws.
@MainActor
final class DockOverlayController {
    private let store: SnapshotStore
    private var panels: [String: NSPanel] = [:]      // keyed by bundle id
    private var rendered: [String: PlacedChip] = [:]   // last content per panel, to skip no-op updates
    private var items: [DockItem] = []               // last settled geometry
    private var dockBand: NSRect = .zero             // union of icon rects, in AppKit coordinates
    private var shown = false
    private var mouseInDock = false
    private var hoveredBundleID: String?

    private var cancellable: AnyCancellable?
    private var settleTimer: Timer?
    private var followUpGeneration = 0
    private var settleTracker = DockSettleTracker(ticksToSettle: 1)
    private var settleAttempts = 0
    private var heldAttempts = 0
    /// Chips stay hidden until at least this time (set by a click in the Dock, which may
    /// start a launch whose app process doesn't exist yet).
    private var holdUntil = Date.distantPast
    private var safetyTimer: Timer?
    private var mouseMonitor: Any?
    /// Global monitors only see events sent to other apps. While SmartDock itself is active
    /// (Settings open), mouse moves come to us instead, so a local monitor covers that case.
    private var localMouseMonitor: Any?
    private var workspaceObservers: [NSObjectProtocol] = []
    private var axObserver: AXObserver?

    private let settleInterval: TimeInterval = 0.3
    private let clickHold: TimeInterval = 0.6
    private let safetyInterval: TimeInterval = 5

    private var styles: [String: ChipStyle]

    init(store: SnapshotStore, styles: [String: ChipStyle] = [:]) {
        self.store = store
        self.styles = styles
    }

    // MARK: - Lifecycle

    /// Apply new per-app styles from Settings without restarting the overlay.
    /// Called when the pointer moves onto an icon, so on-demand sources (CPU & memory) refresh.
    var onHover: ((String) -> Void)?

    /// Show a chip only on the hovered icon (default), or on every connected icon.
    static var hoverOnly: Bool { UserDefaults.standard.object(forKey: "chipsOnHoverOnly") as? Bool ?? true }

    /// Opt-in: in hover-only mode, still show a small dot on icons whose limit is close.

    func update(styles: [String: ChipStyle]) {
        self.styles = styles
        rendered.removeAll()
        render()
    }

    func start() {
        cancellable = store.$snapshots.receive(on: RunLoop.main).sink { [weak self] _ in
            self?.render()
        }

        let mask: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDown, .leftMouseDragged, .leftMouseUp]
        mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
            let type = event.type
            MainActor.assumeIsolated { self?.handleMouse(type) }
        }
        localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            let type = event.type
            MainActor.assumeIsolated { self?.handleMouse(type) }
            return event
        }
        // Our app becoming active or inactive (opening or leaving Settings) must not change
        // what's on the Dock: re-check the layout and redraw.
        for name in [NSApplication.didBecomeActiveNotification, NSApplication.didResignActiveNotification] {
            workspaceObservers.append(NotificationCenter.default.addObserver(
                forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.scheduleFollowUps() }
            })
        }

        let center = NSWorkspace.shared.notificationCenter
        let workspaceEvents: [Notification.Name] = [
            NSWorkspace.willLaunchApplicationNotification,  // icon starts bouncing
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
            NSWorkspace.activeSpaceDidChangeNotification,
            NSWorkspace.didWakeNotification,
        ]
        for name in workspaceEvents {
            workspaceObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.scheduleSettle(); self?.scheduleFollowUps() }
            })
        }
        workspaceObservers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.scheduleSettle() }
        })

        installAXObserver()

        // Safety net for changes no event reports (e.g. Dock size changed in Settings).
        // One AX read every 5 s, skipped while the mouse is over the Dock.
        safetyTimer = Timer.scheduledTimer(withTimeInterval: safetyInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.safetyCheck() }
        }
        safetyTimer?.tolerance = 1  // let macOS coalesce wakeups

        scheduleSettle()
    }

    func stop() {
        settleTimer?.invalidate()
        safetyTimer?.invalidate()
        if let mouseMonitor { NSEvent.removeMonitor(mouseMonitor) }
        if let localMouseMonitor { NSEvent.removeMonitor(localMouseMonitor) }
        workspaceObservers.forEach {
            NSWorkspace.shared.notificationCenter.removeObserver($0)
            NotificationCenter.default.removeObserver($0)
        }
        workspaceObservers.removeAll()
        if let axObserver {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(axObserver), .defaultMode)
        }
        axObserver = nil
        cancellable = nil
        panels.values.forEach { $0.orderOut(nil) }
        panels.removeAll()
        rendered.removeAll()
        shown = false
    }

    // MARK: - Change detection

    /// Ask the Dock to tell us when its icon list changes. Which of these the Dock actually
    /// posts is not documented; the 5 s safety check covers anything it doesn't.
    private func installAXObserver() {
        guard let dock = DockAccessibility.dockList() else { return }
        let callback: AXObserverCallback = { _, _, _, refcon in
            guard let refcon else { return }
            let controller = Unmanaged<DockOverlayController>.fromOpaque(refcon).takeUnretainedValue()
            MainActor.assumeIsolated { controller.scheduleSettle() }
        }
        var observer: AXObserver?
        guard AXObserverCreate(dock.pid, callback, &observer) == .success, let observer else { return }
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        for name in [kAXCreatedNotification, kAXUIElementDestroyedNotification,
                     kAXMovedNotification, kAXResizedNotification] {
            AXObserverAddNotification(observer, dock.list, name as CFString, refcon)
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode)
        axObserver = observer
    }

    /// Something may have changed: hide chips now, then read geometry every 0.3 s until
    /// two reads match, and show chips again.
    private func scheduleSettle() {
        hideAll()
        settleTracker = DockSettleTracker(ticksToSettle: 1)
        settleAttempts = 0
        heldAttempts = 0
        settleTimer?.invalidate()
        settleTimer = Timer.scheduledTimer(withTimeInterval: settleInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.settleStep() }
        }
    }

    private func settleStep() {
        // While an app launches its icon bounces, which Accessibility can't see (the frame
        // stays put). Wait it out without AX reads, up to 30 s for a very slow launch.
        let hold = Date() < holdUntil || Self.appIsLaunching
        if hold, heldAttempts < 100 {
            heldAttempts += 1
            settleTracker.update([], hold: true)
            return
        }
        settleAttempts += 1
        let current = DockAccessibility.items().filter { $0.subrole == "AXApplicationDockItem" }
        let phase = settleTracker.update(current)
        // Give up after ~6 s (e.g. the mouse is parked on a magnified Dock); the next event
        // or safety check will try again.
        guard phase == .settled || settleAttempts >= 20 else { return }
        settleTimer?.invalidate()
        settleTimer = nil
        guard phase == .settled else { return }
        if items != current { Self.writeGeometryDebug(current) }
        items = current
        dockBand = items.map { cocoaRect(for: $0.frame) }.reduce(NSRect.null) { $0.union($1) }.insetBy(dx: -4, dy: -4)
        let mouse = NSEvent.mouseLocation
        mouseInDock = dockBand.contains(mouse)
        if mouseInDock && DockAccessibility.magnificationEnabled { return }
        // The pointer may still rest on the icon it clicked: show that icon's chip again.
        hoveredBundleID = mouseInDock ? items.first { cocoaRect(for: $0.frame).contains(mouse) }?.bundleID : nil
        if let hoveredBundleID { onHover?(hoveredBundleID) }
        shown = true
        render(fadeIn: true)
    }

    /// True while a regular (Dock) app is still starting up, which is when the Dock bounces it.
    /// Only checked during a settle, every 0.3 s. An app stuck "launching" for over 30 s is
    /// ignored so it can't keep chips away for good.
    private static var appIsLaunching: Bool {
        let now = Date()
        return NSWorkspace.shared.runningApplications.contains {
            $0.activationPolicy == .regular && !$0.isFinishedLaunching
                && now.timeIntervalSince($0.launchDate ?? now) < 30
        }
    }

    /// The Dock often resizes its icons a beat after the event that caused it (an app's
    /// running item appears only once it has launched), after the settle has finished. So
    /// look again a few times over the next few seconds.
    private func scheduleFollowUps() {
        followUpGeneration += 1
        let generation = followUpGeneration
        for delay in [0.35, 0.8, 1.5, 2.5, 4.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                MainActor.assumeIsolated {
                    guard let self, self.followUpGeneration == generation else { return }
                    self.refreshGeometryInPlace()
                }
            }
        }
    }

    /// One AX read. If any icon moved or changed size, the Dock is probably still sliding
    /// icons around, so hide chips and settle rather than chase it (a chip moved to a
    /// mid-animation frame lags behind the icon). Returns true if something changed.
    @discardableResult
    private func refreshGeometryInPlace() -> Bool {
        guard settleTimer == nil else { return false }  // a settle is already running
        let current = DockAccessibility.items().filter { $0.subrole == "AXApplicationDockItem" }
        guard !current.isEmpty,
              DockSettleTracker.geometry(of: current) != DockSettleTracker.geometry(of: items) else { return false }
        let widths = current.map(\.frame.width)
        if (widths.max() ?? 0) > (widths.min() ?? 0) * 1.08 { return false }  // magnifying: wait
        scheduleSettle()
        return true
    }

    private func safetyCheck() {
        guard settleTimer == nil else { return }
        if mouseInDock && DockAccessibility.magnificationEnabled { return }
        refreshGeometryInPlace()
    }

    private func handleMouse(_ type: NSEvent.EventType) {
        if type == .leftMouseDown {
            // A click on an icon may launch its app: hide now, before the bounce starts.
            if mouseInDock {
                holdUntil = Date().addingTimeInterval(clickHold)
                scheduleSettle()
            }
        } else if type == .leftMouseUp {
            // A click in the Dock can launch an app, which adds a running item and
            // resizes every icon a moment later.
            if mouseInDock { scheduleFollowUps() }
        } else {
            mouseMoved(dragging: type == .leftMouseDragged)
        }
    }

    private func mouseMoved(dragging: Bool) {
        let point = NSEvent.mouseLocation
        let inside = dockBand.contains(point)
        if inside != mouseInDock {
            mouseInDock = inside
            if inside {
                if DockAccessibility.magnificationEnabled { hideAll() }
            } else {
                hoveredBundleID = nil
                // The user may have dragged icons around while inside; re-check once.
                if settleTimer == nil { scheduleSettle() }
                return
            }
        }
        guard inside else { return }
        if dragging {
            hideAll()  // an icon may be being dragged to a new slot
            return
        }
        guard shown, !DockAccessibility.magnificationEnabled else { return }
        let hovered = items.first { cocoaRect(for: $0.frame).contains(point) }?.bundleID
        if hovered != hoveredBundleID {
            // Moving onto another icon: make sure its frame is current before drawing on it.
            // If the Dock moved, chips hide and come back once it's still.
            if refreshGeometryInPlace() { return }
            hoveredBundleID = hovered
            if let hovered { onHover?(hovered) }
            render()
        }
    }

    // MARK: - Rendering

    private func hideAll() {
        guard shown else { return }
        shown = false
        panels.values.forEach { $0.orderOut(nil) }  // instant: no fade while the Dock moves
    }

    private static func isCloudStorage(_ snapshot: Snapshot) -> Bool {
        AppCatalog.apps.contains { $0.providerID == snapshot.providerID && $0.category == .cloudDrives }
    }

    /// Open the way the Dock shows it: a regular app with the running dot. An app that closed
    /// its window and lives on in the menu bar (PikPak does) counts as closed.
    private static func isOpenInDock(_ bundleID: String) -> Bool {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).contains {
            $0.activationPolicy == .regular && !$0.isTerminated
        }
    }

    private func render(fadeIn: Bool = false) {
        guard shown else { return }
        var seen = Set<String>()
        for item in items {
            guard let bundleID = item.bundleID else { continue }
            // CPU & memory only while the app is open in the Dock (running dot): a closed app
            // would otherwise keep showing its last numbers.
            let open = ProcessUsageProvider.isOpenInDock(bundleID: bundleID)
            let all = store.snapshots(for: .app(bundleID: bundleID))
                .filter { open || !$0.providerID.hasPrefix("proc-") }
            // An app can have its category's info (usage, storage…) and CPU & memory on at
            // once; the category's info is the one shown, CPU & memory only when it's alone.
            let trait = all.filter { !$0.providerID.hasPrefix("proc-") }
            let snapshots = trait.isEmpty ? all : trait
            guard !snapshots.isEmpty else { continue }
            // Cloud-drive storage shows only while the drive's app is open (running dot), so a
            // closed PikPak kept in the Dock stays plain.
            if snapshots.contains(where: Self.isCloudStorage), !Self.isOpenInDock(bundleID) { continue }

            let hovered = bundleID == hoveredBundleID
            // Hover-only (default): nothing at rest.
            if Self.hoverOnly && !hovered { continue }
            // "Always" shows the same look as hover (fill, rings), just all the time.
            let expanded = hovered || !Self.hoverOnly
            seen.insert(bundleID)
            // Text looks after itself (auto contrast per icon); per-app Look settings are gone for now.
            let appearance = ChipAppearance.resolve(bundleID: bundleID, style: nil)
            // A hovered usage chip covers the whole icon (battery level); others stay low.
            let allMetrics = snapshots.flatMap(\.metrics)
            let wholeIcon = expanded && (!UsageWindow.from(allMetrics).isEmpty
                                         || ActivityRings.values(from: allMetrics) != nil)
            let chip = ChipView(snapshots: snapshots, expanded: expanded, appearance: appearance,
                                bundleID: bundleID)
            // The Dock draws icons at fractional positions, but a window can only sit on whole
            // points. So the panel is the whole-point box around the exact rect, and the chip is
            // placed inside it at the exact fractional offset.
            let icon = cocoaRect(for: Self.drawnIcon(inTile: item.frame))
            let exact = wholeIcon ? icon : chipFrame(icon: icon, expanded: expanded)
            let target = NSIntegralRect(exact.insetBy(dx: -1, dy: -1))
            let view = PlacedChip(chip: chip, rect: CGRect(x: exact.minX - target.minX, y: target.maxY - exact.maxY,
                                                           width: exact.width, height: exact.height))
            let panel = panels[bundleID] ?? makePanel()
            panels[bundleID] = panel

            if rendered[bundleID] != view {
                rendered[bundleID] = view
                if let hosting = panel.contentView as? NSHostingView<PlacedChip> {
                    hosting.rootView = view
                } else {
                    panel.contentView = NSHostingView(rootView: view)
                }
            }
            if panel.frame != target {
                if fadeIn || !panel.isVisible {
                    panel.setFrame(target, display: false)
                } else {
                    NSAnimationContext.runAnimationGroup { context in
                        context.duration = 0.15
                        panel.animator().setFrame(target, display: true)
                    }
                }
            }
            if !panel.isVisible {
                panel.alphaValue = 0
                panel.orderFrontRegardless()
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = 0.2
                    panel.animator().alphaValue = 1
                }
            }
        }
        for (bundleID, panel) in panels where !seen.contains(bundleID) {
            panel.orderOut(nil)
            panels[bundleID] = nil
            rendered[bundleID] = nil
        }
    }

    /// AX frames use a top-left origin on the primary display; AppKit uses bottom-left.
    /// Diagnostics: the Dock's item frames (AX, top-left origin) next to config.json, written
    /// only when the Dock layout changes. Helps line chips up with how the Dock draws icons.
    private static func writeGeometryDebug(_ items: [DockItem]) {
        let rows = items.map { item -> [String: Any] in
            ["title": item.title, "bundleID": item.bundleID ?? "",
             "x": item.frame.minX, "y": item.frame.minY, "w": item.frame.width, "h": item.frame.height]
        }
        let screens = NSScreen.screens.map { ["frame": NSStringFromRect($0.frame), "visible": NSStringFromRect($0.visibleFrame)] }
        let url = AppConfig.defaultURL.deletingLastPathComponent().appendingPathComponent("dock-geometry.json")
        if let data = try? JSONSerialization.data(withJSONObject: ["items": rows, "screens": screens],
                                                  options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: url, options: .atomic)
        }
    }

    private func cocoaRect(for axFrame: CGRect) -> NSRect {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        return NSRect(x: axFrame.minX, y: primaryHeight - axFrame.maxY,
                      width: axFrame.width, height: axFrame.height)
    }

    /// Collapsed: a strip on the bottom ~28% of the icon. Hovered: the bottom half.
    /// The chip sits inside the icon's own artwork, never past its edge: not over the
    /// running-app dot below the icon, and low enough to leave the top-right badge corner free.
    /// The Dock item's AX frame is the whole tile; the icon is the top-aligned square in it,
    /// and macOS icon artwork fills about 80% of that square (Apple's icon grid).
    /// The icon square inside a Dock tile (bottom Dock; for a side Dock width and height swap).
    ///
    /// Measured on Tom's Mac (macOS 27, 2x) from 6 full-screen captures at different Dock sizes
    /// and item counts, Finder's artwork edge to sub-pixel accuracy (docs/DESIGN.md, "Dock
    /// geometry"):
    /// - The icon is centered in the AX tile both ways (within 0.4 pt).
    /// - Usually the tile is the icon plus 2 pt across and plus 14 pt down (h = w + 12), so
    ///   icon = w - 2. That holds with room to spare (tilesize 30) and when shrunk to fit.
    /// - In one state (36 items, tilesize 49 shrunk to the screen) the tile is taller than that
    ///   (h = w + 16) and the icon is smaller than w - 2.
    /// icon = 1.5 w - 0.5 h + 4 matches both: it equals w - 2 whenever h = w + 12, and gives the
    /// measured 43.1 pt in the other state. Worst error over the captures: under half a pixel
    /// per side. `dockIconInset` (pt, undocumented default) overrides it for calibration.
    static func iconSide(tileWidth w: CGFloat, tileHeight h: CGFloat) -> CGFloat {
        let stored = UserDefaults.standard.double(forKey: "dockIconInset")
        if stored > 0, stored < w / 2 { return w - CGFloat(stored) }
        return min(w, max(w * 0.8, 1.5 * w - 0.5 * h + 4))
    }

    /// Where the Dock actually draws the icon for a tile, in AX coordinates (top-left origin).
    /// The Dock snaps every icon to whole points: its size is the rounded `iconSide`, and its
    /// origin is the exact centered origin rounded to the nearest point. Checked against all
    /// 36 icons in a full-screen capture on Tom's Mac: every icon center matches to the pixel
    /// (before this, icons sat up to a pixel either side of their tile's exact center).
    static func drawnIcon(inTile tile: CGRect) -> CGRect {
        let across = min(tile.width, tile.height), along = max(tile.width, tile.height)
        let exact = iconSide(tileWidth: across, tileHeight: along)
        let side = exact.rounded()
        func snap(_ value: CGFloat) -> CGFloat { (value + 0.5).rounded(.down) }
        return CGRect(x: snap(tile.minX + (tile.width - exact) / 2),
                      y: snap(tile.minY + (tile.height - exact) / 2),
                      width: side, height: side)
    }

    private func chipFrame(icon: NSRect, expanded: Bool) -> NSRect {
        // TODO: handle left/right Dock orientation (read com.apple.dock "orientation").
        let side = icon.width
        let art = icon.insetBy(dx: side * 0.1, dy: side * 0.1)
        let height = art.height * (expanded ? 0.58 : 0.34)
        let inset = art.width * 0.05
        return NSRect(x: art.minX + inset, y: art.minY + art.height * 0.04,
                      width: art.width - inset * 2, height: max(10, height)).integral
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true  // clicks, drags and right-clicks go to the real Dock
        // NSPanel hides itself whenever its app stops being active. SmartDock is normally never
        // active, but after Settings is opened it is, and leaving Settings would hide every
        // chip behind our back (and AppKit would bring stale ones back on the next activation).
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        return panel
    }
}

/// The on-icon rendering: text sits directly on the icon, no badge-like box.
/// Readability comes from adaptive text color, a thin halo with a soft drop shadow (a light
/// "lifted" look rather than heavy 3D), and a faint fade behind the text only. The icon
/// itself is never covered. Warning/critical shows as a small colored dot, since colored
/// text would vanish on matching icons (orange on Claude).
/// A chip at an exact, possibly fractional, rect inside its whole-point panel.
struct PlacedChip: View, Equatable {
    let chip: ChipView
    /// In the panel's coordinates, top-left origin.
    let rect: CGRect

    var body: some View {
        chip.frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct ChipView: View, Equatable {
    let snapshots: [Snapshot]
    var expanded = false
    var appearance: ChipAppearance = .fallback
    var bundleID = ""

    var body: some View {
        let windows = UsageWindow.from(snapshots.flatMap(\.metrics))
        if expanded, !windows.isEmpty {
            LevelOverlay(windows: windows, bundleID: bundleID)
        } else if expanded, let usage = ActivityRings.values(from: snapshots.flatMap(\.metrics)) {
            ActivityRings(cpuPercent: usage.cpu, memoryBytes: usage.memory)
        } else {
            chip
        }
    }

    @ViewBuilder
    private var chip: some View {
        let metrics = snapshots.flatMap(\.metrics)
        let worst = snapshots.map(\.overallStatus).max() ?? .ok
        ZStack(alignment: .bottom) {
            if let scrim = appearance.scrim {
                LinearGradient(colors: [scrim.opacity(0), scrim.opacity(appearance.scrimOpacity)],
                               startPoint: .top, endPoint: .bottom)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))  // follows the icon corners
            }
            content(metrics: metrics, worst: worst)
                .padding(.horizontal, 3)
                .padding(.bottom, 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        // The only animation: values ticking and the hover expand, never idle motion.
        .animation(.easeInOut(duration: 0.3), value: metrics)
        .animation(.easeOut(duration: 0.15), value: expanded)
    }

    @ViewBuilder
    private func content(metrics: [Metric], worst: Status) -> some View {
        let windows = UsageWindow.from(metrics)
        Group {
            if !windows.isEmpty {
                if expanded { usageDetail(windows) } else { usageCompact(windows) }
            } else {
                textChip(metrics: metrics, worst: worst)
            }
        }
        .foregroundStyle(appearance.text)
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        // Halo: tight shadow acts as an outline; the second, offset one gives the lift.
        .shadow(color: (appearance.halo ?? .clear).opacity(0.9), radius: 0.6)
        .shadow(color: (appearance.halo ?? .clear).opacity(0.5), radius: 1.2, x: 0, y: 0.8)
    }

    // MARK: AI tools: one number and one ring

    /// Resting chip for usage limits: the shortest window as a big percent, and the longest
    /// (usually weekly) as a small ring beside it. A tool or plan with a single window shows
    /// just that percent. Color only appears when a limit gets close.
    private func usageCompact(_ windows: [UsageWindow]) -> some View {
        let primary = windows.first!
        let ring = windows.count > 1 ? windows.last : nil
        return HStack(spacing: 3) {
            if let ring {
                UsageRing(fraction: ring.fraction, tint: tint(for: ring.fraction), track: appearance.text)
                    .frame(width: 9, height: 9)
            }
            Text("\(primary.percent)%")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundStyle(tint(for: primary.fraction) ?? appearance.text)
        }
    }

    /// Hover: one clean row per window: ring, bold percent, and a small window name.
    /// Reset times live in the menu-bar menu; the chip stays readable at a glance.
    private func usageDetail(_ windows: [UsageWindow]) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(windows.prefix(2), id: \.label) { window in
                HStack(spacing: 4) {
                    UsageRing(fraction: window.fraction, tint: tint(for: window.fraction), track: appearance.text)
                        .frame(width: 9, height: 9)
                    Text("\(window.percent)%")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(tint(for: window.fraction) ?? appearance.text)
                        .fixedSize()
                    Text(Metric.displayName(window.label))
                        .font(.system(size: 9, weight: .semibold, design: .rounded))
                        .opacity(0.8)
                        .fixedSize()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Red at 20% left (Apple's battery rule); nil means "use the normal text color".
    private func tint(for fraction: Double) -> Color? {
        fraction >= 0.8 ? Color(red: 1, green: 0.27, blue: 0.23) : nil
    }

    /// "2h", "3d", "45m": the time left until a reset, as short as possible.
    static func shortDuration(until date: Date, now: Date = Date()) -> String {
        let seconds = max(0, date.timeIntervalSince(now))
        if seconds >= 86_400 { return "\(Int((seconds / 86_400).rounded()))d" }
        if seconds >= 3600 { return "\(Int((seconds / 3600).rounded()))h" }
        return "\(max(1, Int((seconds / 60).rounded())))m"
    }

    // MARK: Everything else: short text

    private func textChip(metrics: [Metric], worst: Status) -> some View {
        HStack(spacing: 2) {
            if worst >= .warning {
                Circle().fill(worst == .critical ? Color.red : Color.orange)
                    .frame(width: 5, height: 5)
                    .overlay(Circle().stroke(appearance.halo ?? .clear, lineWidth: 0.5))
            }
            if expanded {
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(Array(metrics.prefix(4).enumerated()), id: \.offset) { _, metric in text(for: metric) }
                }
            } else {
                HStack(spacing: 3) {
                    ForEach(Array(metrics.prefix(2).enumerated()), id: \.offset) { _, metric in text(for: metric) }
                }
            }
        }
        .font(.system(size: 9, weight: .bold, design: .rounded))
    }

    private func text(for metric: Metric) -> Text {
        switch metric {
        case .gauge(let label, let fraction, _):
            return Text("\(Metric.displayName(label)) \(Int((fraction * 100).rounded()))%")
        case .quantity(_, let value, let unit):
            return Text("\(value, specifier: value >= 100 ? "%.0f" : "%.1f")\(String(unit.prefix(1)))")
        case .text(_, let value):
            return Text(value)
        case .badge(let value):
            return Text(value)
        case .status(let status, let message):
            return Text(status == .ok ? "✓" : String(message.prefix(10)))
        }
    }
}

/// A usage-limit window from a gauge metric, ordered shortest first ("5h" before "Wk").
struct UsageWindow: Equatable {
    let label: String
    let fraction: Double
    let resetsAt: Date?
    let minutes: Int

    var percent: Int { Int((fraction * 100).rounded()) }

    /// Storage gauges ("Used", from cloud drives) rather than usage limits.
    var isStorage: Bool { label == "Used" }

    static func from(_ metrics: [Metric]) -> [UsageWindow] {
        metrics.compactMap { metric -> UsageWindow? in
            guard case .gauge(let label, let fraction, let resetsAt) = metric else { return nil }
            return UsageWindow(label: label, fraction: fraction, resetsAt: resetsAt, minutes: minutes(for: label))
        }
        .sorted { $0.minutes < $1.minutes }
    }

    /// "5h" -> 300, "Wk" -> 10080, "30m" -> 30; unknown labels sort last.
    static func minutes(for label: String) -> Int {
        let lower = label.lowercased()
        if lower.hasPrefix("wk") || lower.hasPrefix("week") { return 10_080 }
        if lower.hasPrefix("day") { return 1440 }
        let digits = Int(lower.filter(\.isNumber)) ?? 0
        if lower.hasSuffix("h") { return digits * 60 }
        if lower.hasSuffix("d") { return digits * 1440 }
        if lower.hasSuffix("m") { return digits }
        return Int.max
    }
}

/// Thin progress ring: a faint track in the text color, filled clockwise from the top.
struct UsageRing: View {
    let fraction: Double
    let tint: Color?
    let track: Color

    var body: some View {
        ZStack {
            Circle().stroke(track.opacity(0.28), lineWidth: 2)
            Circle()
                .trim(from: 0, to: max(0.02, min(fraction, 1)))
                .stroke(tint ?? track, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}
