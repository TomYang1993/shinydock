import AppKit
import Combine
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

/// Draws small info "chips" over native Dock icons in click-through panels.
///
/// Chips are for a resting Dock only (see docs/DESIGN.md, "Overlay behavior"):
/// - Dock static: chips fade in on the bottom edge of each decorated icon.
/// - Icons moving, being added/removed/dragged, Dock magnifying or auto-hidden: chips hide
///   at once and come back ~0.5 s after the Dock settles. We never chase Dock animations.
/// - Hover (magnification off): the hovered icon's chip grows into a small detail card over
///   the lower half of the icon. With magnification on, hovering hides chips like any change.
/// Chips sit on the bottom edge so they never collide with Apple's top-right badge, and
/// panels ignore the mouse, so every click, drag and right-click still reaches the real Dock.
@MainActor
final class DockOverlayController {
    private let store: SnapshotStore
    private var panels: [String: NSPanel] = [:]  // keyed by bundle id
    private var timer: Timer?
    private var cancellable: AnyCancellable?
    private var tracker = DockSettleTracker(ticksToSettle: 2)
    private var lastItems: [DockItem] = []
    private var visible = false

    /// 0.25 s polls: chips return ~0.5 s after the Dock settles and hover feels immediate.
    private let pollInterval: TimeInterval = 0.25

    init(store: SnapshotStore) {
        self.store = store
    }

    func start() {
        cancellable = store.$snapshots.receive(on: RunLoop.main).sink { [weak self] _ in
            self?.render()
        }
        // TODO: replace polling with AXObserver notifications on the Dock list
        // (kAXCreatedNotification, kAXUIElementDestroyedNotification, kAXMovedNotification).
        timer = Timer.scheduledTimer(withTimeInterval: pollInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    func stop() {
        timer?.invalidate()
        cancellable = nil
        panels.values.forEach { $0.orderOut(nil) }
        panels.removeAll()
    }

    private func tick() {
        lastItems = DockAccessibility.items().filter { $0.subrole == "AXApplicationDockItem" }
        let phase = tracker.update(lastItems)
        if phase == .changing {
            hideAll()
        } else {
            render()
        }
    }

    private func hideAll() {
        guard visible else { return }
        visible = false
        panels.values.forEach { $0.orderOut(nil) }  // instant: no fade while the Dock moves
    }

    private func render() {
        guard tracker.phase == .settled else { return }
        let mouse = NSEvent.mouseLocation
        let fadeIn = !visible
        visible = true

        var seen = Set<String>()
        for item in lastItems {
            guard let bundleID = item.bundleID else { continue }
            let snapshots = store.snapshots(for: .app(bundleID: bundleID))
            guard !snapshots.isEmpty else { continue }
            seen.insert(bundleID)

            let iconRect = cocoaRect(for: item.frame)
            let hovered = iconRect.contains(mouse)
            let panel = panels[bundleID] ?? makePanel()
            panels[bundleID] = panel

            let view = ChipView(snapshots: snapshots, expanded: hovered)
            if let hosting = panel.contentView as? NSHostingView<ChipView> {
                hosting.rootView = view
            } else {
                panel.contentView = NSHostingView(rootView: view)
            }

            let target = chipFrame(in: iconRect, expanded: hovered)
            if panel.frame != target {
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = 0.15
                    panel.animator().setFrame(target, display: true)
                }
            }
            if fadeIn || !panel.isVisible {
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

/// The on-icon rendering. Usefulness over animation: two values collapsed, up to four on hover.
struct ChipView: View {
    let snapshots: [Snapshot]
    var expanded = false

    var body: some View {
        let metrics = snapshots.flatMap(\.metrics)
        let worst = snapshots.map(\.overallStatus).max() ?? .ok
        Group {
            if expanded {
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(Array(metrics.prefix(4).enumerated()), id: \.offset) { _, metric in
                        chip(for: metric)
                    }
                }
            } else {
                HStack(spacing: 3) {
                    ForEach(Array(metrics.prefix(2).enumerated()), id: \.offset) { _, metric in
                        chip(for: metric)
                    }
                }
            }
        }
        .font(.system(size: 8, weight: .semibold, design: .rounded))
        .foregroundStyle(.white)
        .padding(.horizontal, 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(tint(worst).opacity(0.85), in: RoundedRectangle(cornerRadius: expanded ? 6 : 9))
        // The only animation: values ticking and the hover expand, never idle motion.
        .animation(.easeInOut(duration: 0.3), value: metrics)
        .animation(.easeOut(duration: 0.15), value: expanded)
    }

    @ViewBuilder
    private func chip(for metric: Metric) -> some View {
        switch metric {
        case .gauge(let label, let fraction, _):
            Text("\(label) \(Int((fraction * 100).rounded()))%")
        case .quantity(_, let value, let unit):
            Text("\(value, specifier: value >= 100 ? "%.0f" : "%.1f")\(unit.prefix(1))")
        case .text(_, let value):
            Text(value).lineLimit(1).truncationMode(.tail)
        case .badge(let value):
            Text(value)
        case .status(let status, let message):
            Text(status == .ok ? "✓" : String(message.prefix(10)))
        }
    }

    private func tint(_ status: Status) -> Color {
        switch status {
        case .ok: return .black
        case .info: return .blue
        case .warning: return .orange
        case .critical: return .red
        }
    }
}
