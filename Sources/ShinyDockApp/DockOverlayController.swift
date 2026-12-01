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
///   bring them back. We never follow Dock animations.
/// - Hover is resolved from cached icon frames on mouse-move events, with no AX calls.
///   Magnification off: the hovered chip expands. Magnification on: chips hide while the
///   mouse is over the Dock.
/// - A panel is only touched when its content or frame actually changes, so a resting Dock
///   costs no redraws.
@MainActor
final class DockOverlayController {
    private let store: SnapshotStore
    private var panels: [String: NSPanel] = [:]      // keyed by bundle id
    private var rendered: [String: ChipView] = [:]   // last content per panel, to skip no-op updates
    private var items: [DockItem] = []               // last settled geometry
    private var dockBand: NSRect = .zero             // union of icon rects, in AppKit coordinates
    private var shown = false
    private var mouseInDock = false
    private var hoveredBundleID: String?

    private var cancellable: AnyCancellable?
    private var settleTimer: Timer?
    private var settleTracker = DockSettleTracker(ticksToSettle: 1)
    private var settleAttempts = 0
    private var safetyTimer: Timer?
    private var mouseMonitor: Any?
    private var workspaceObservers: [NSObjectProtocol] = []
    private var axObserver: AXObserver?

    private let settleInterval: TimeInterval = 0.3
    private let safetyInterval: TimeInterval = 5

    private var styles: [String: ChipStyle]

    init(store: SnapshotStore, styles: [String: ChipStyle] = [:]) {
        self.store = store
        self.styles = styles
    }

    // MARK: - Lifecycle

    /// Apply new per-app styles from Settings without restarting the overlay.
    func update(styles: [String: ChipStyle]) {
        self.styles = styles
        rendered.removeAll()
        render()
    }

    func start() {
        cancellable = store.$snapshots.receive(on: RunLoop.main).sink { [weak self] _ in
            self?.render()
        }

        mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged]) { [weak self] event in
            let dragging = event.type == .leftMouseDragged
            MainActor.assumeIsolated { self?.mouseMoved(dragging: dragging) }
        }

        let center = NSWorkspace.shared.notificationCenter
        let workspaceEvents: [Notification.Name] = [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
            NSWorkspace.activeSpaceDidChangeNotification,
            NSWorkspace.didWakeNotification,
        ]
        for name in workspaceEvents {
            workspaceObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.scheduleSettle() }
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
        settleTimer?.invalidate()
        settleTimer = Timer.scheduledTimer(withTimeInterval: settleInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.settleStep() }
        }
    }

    private func settleStep() {
        settleAttempts += 1
        let current = DockAccessibility.items().filter { $0.subrole == "AXApplicationDockItem" }
        let phase = settleTracker.update(current)
        // Give up after ~6 s (e.g. the mouse is parked on a magnified Dock); the next event
        // or safety check will try again.
        guard phase == .settled || settleAttempts >= 20 else { return }
        settleTimer?.invalidate()
        settleTimer = nil
        guard phase == .settled else { return }
        items = current
        dockBand = items.map { cocoaRect(for: $0.frame) }.reduce(NSRect.null) { $0.union($1) }.insetBy(dx: -4, dy: -4)
        mouseInDock = dockBand.contains(NSEvent.mouseLocation)
        if mouseInDock && DockAccessibility.magnificationEnabled { return }
        shown = true
        render(fadeIn: true)
    }

    private func safetyCheck() {
        guard settleTimer == nil, !mouseInDock else { return }
        let current = DockAccessibility.items().filter { $0.subrole == "AXApplicationDockItem" }
        if DockSettleTracker.geometry(of: current) != DockSettleTracker.geometry(of: items) {
            scheduleSettle()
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
            hoveredBundleID = hovered
            render()
        }
    }

    // MARK: - Rendering

    private func hideAll() {
        guard shown else { return }
        shown = false
        panels.values.forEach { $0.orderOut(nil) }  // instant: no fade while the Dock moves
    }

    private func render(fadeIn: Bool = false) {
        guard shown else { return }
        var seen = Set<String>()
        for item in items {
            guard let bundleID = item.bundleID else { continue }
            let snapshots = store.snapshots(for: .app(bundleID: bundleID))
            guard !snapshots.isEmpty else { continue }
            seen.insert(bundleID)

            let expanded = bundleID == hoveredBundleID
            let appearance = ChipAppearance.resolve(bundleID: bundleID, style: styles[bundleID])
            let view = ChipView(snapshots: snapshots, expanded: expanded, appearance: appearance)
            let target = chipFrame(in: cocoaRect(for: item.frame), expanded: expanded)
            let panel = panels[bundleID] ?? makePanel()
            panels[bundleID] = panel

            if rendered[bundleID] != view {
                rendered[bundleID] = view
                if let hosting = panel.contentView as? NSHostingView<ChipView> {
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
    private func cocoaRect(for axFrame: CGRect) -> NSRect {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        return NSRect(x: axFrame.minX, y: primaryHeight - axFrame.maxY,
                      width: axFrame.width, height: axFrame.height)
    }

    /// Collapsed: a strip on the bottom ~28% of the icon. Hovered: the bottom half.
    private func chipFrame(in iconRect: NSRect, expanded: Bool) -> NSRect {
        // TODO: handle left/right Dock orientation (read com.apple.dock "orientation").
        let fraction: CGFloat = expanded ? 0.55 : 0.28
        let height = max(12, iconRect.height * fraction)
        return NSRect(x: iconRect.minX + 2, y: iconRect.minY + 2, width: iconRect.width - 4, height: height)
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true  // clicks, drags and right-clicks go to the real Dock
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
struct ChipView: View, Equatable {
    let snapshots: [Snapshot]
    var expanded = false
    var appearance: ChipAppearance = .fallback

    var body: some View {
        let metrics = snapshots.flatMap(\.metrics)
        let worst = snapshots.map(\.overallStatus).max() ?? .ok
        ZStack(alignment: .bottom) {
            if let scrim = appearance.scrim {
                LinearGradient(colors: [scrim.opacity(0), scrim.opacity(appearance.scrimOpacity)],
                               startPoint: .top, endPoint: .bottom)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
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
        let lines = Group {
            if expanded {
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(Array(metrics.prefix(4).enumerated()), id: \.offset) { _, metric in
                        text(for: metric)
                    }
                }
            } else {
                HStack(spacing: 3) {
                    ForEach(Array(metrics.prefix(2).enumerated()), id: \.offset) { _, metric in
                        text(for: metric)
                    }
                }
            }
        }
        HStack(spacing: 2) {
            if worst >= .warning {
                Circle().fill(worst == .critical ? Color.red : Color.orange)
                    .frame(width: 5, height: 5)
                    .overlay(Circle().stroke(appearance.halo ?? .clear, lineWidth: 0.5))
            }
            lines
        }
        .font(.system(size: 9, weight: .bold, design: .rounded))
        .monospacedDigit()
        .foregroundStyle(appearance.text)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        // Halo: tight shadow acts as an outline; the second, offset one gives the lift.
        .shadow(color: (appearance.halo ?? .clear).opacity(0.9), radius: 0.6)
        .shadow(color: (appearance.halo ?? .clear).opacity(0.5), radius: 1.2, x: 0, y: 0.8)
    }

    private func text(for metric: Metric) -> Text {
        switch metric {
        case .gauge(let label, let fraction, let resetsAt):
            let value = Text("\(label) \(Int((fraction * 100).rounded()))%")
            if expanded, let resetsAt {
                return value + Text(" · \(resetsAt.formatted(.relative(presentation: .numeric, unitsStyle: .narrow)))")
            }
            return value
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
