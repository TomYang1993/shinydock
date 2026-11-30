import AppKit
import Combine
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

/// Draws small info "chips" over native Dock icons in click-through panels.
///
/// Design choice (see docs/DESIGN.md): we do NOT chase the Dock's magnification at 60 Hz.
/// We poll geometry cheaply and simply hide chips while the Dock is magnifying, animating or
/// hidden, then show them again once it settles. Chips sit on the bottom-left of the icon so
/// they never collide with Apple's top-right badge.
@MainActor
final class DockOverlayController {
    private let store: SnapshotStore
    private var panels: [String: NSPanel] = [:]  // keyed by bundle id
    private var timer: Timer?
    private var cancellable: AnyCancellable?
    private var lastItems: [DockItem] = []

    init(store: SnapshotStore) {
        self.store = store
    }

    func start() {
        cancellable = store.$snapshots.receive(on: RunLoop.main).sink { [weak self] _ in
            self?.layout()
        }
        // TODO: replace polling with AXObserver notifications on the Dock list
        // (kAXUIElementDestroyedNotification, kAXCreatedNotification, position changes).
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.layout() }
        }
    }

    func stop() {
        timer?.invalidate()
        cancellable = nil
        panels.values.forEach { $0.orderOut(nil) }
        panels.removeAll()
    }

    private func layout() {
        let items = DockAccessibility.items().filter { $0.subrole == "AXApplicationDockItem" }
        let geometryStable = items == lastItems
        lastItems = items

        // Magnification check: icons of very different widths means the user is hovering.
        let widths = items.map(\.frame.width)
        let magnifying = (widths.max() ?? 0) > (widths.min() ?? 0) * 1.08

        var seen = Set<String>()
        for item in items {
            guard let bundleID = item.bundleID else { continue }
            let snapshots = store.snapshots(for: .app(bundleID: bundleID))
            guard !snapshots.isEmpty else { continue }
            seen.insert(bundleID)

            let panel = panels[bundleID] ?? makePanel()
            panels[bundleID] = panel
            if let hosting = panel.contentView as? NSHostingView<ChipView> {
                hosting.rootView = ChipView(snapshots: snapshots)
            } else {
                panel.contentView = NSHostingView(rootView: ChipView(snapshots: snapshots))
            }

            if magnifying || !geometryStable {
                panel.orderOut(nil)
                continue
            }
            panel.setFrame(chipFrame(for: item.frame), display: true)
            panel.orderFrontRegardless()
        }
        for (bundleID, panel) in panels where !seen.contains(bundleID) {
            panel.orderOut(nil)
            panels[bundleID] = nil
        }
    }

    /// AX frames use a top-left origin on the primary display; AppKit uses bottom-left.
    private func chipFrame(for axFrame: CGRect) -> NSRect {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        let iconRect = NSRect(x: axFrame.minX, y: primaryHeight - axFrame.maxY,
                              width: axFrame.width, height: axFrame.height)
        // TODO: handle left/right Dock orientation (read com.apple.dock "orientation").
        let height = max(12, iconRect.height * 0.28)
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

/// The compact on-icon rendering. Usefulness over animation: one or two numbers max.
struct ChipView: View {
    let snapshots: [Snapshot]

    var body: some View {
        let metrics = snapshots.flatMap(\.metrics)
        let worst = snapshots.map(\.overallStatus).max() ?? .ok
        HStack(spacing: 3) {
            ForEach(Array(metrics.prefix(2).enumerated()), id: \.offset) { _, metric in
                chip(for: metric)
            }
        }
        .font(.system(size: 8, weight: .semibold, design: .rounded))
        .foregroundStyle(.white)
        .padding(.horizontal, 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(tint(worst).opacity(0.85), in: Capsule())
        .animation(.easeInOut(duration: 0.3), value: metrics)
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
