import AppKit
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

/// The whole menu-bar UI: show or hide the chips, Settings, Quit. The numbers live on the Dock.
struct StatusMenu: View {
    @ObservedObject var delegate: AppDelegate
    @ObservedObject var store: SnapshotStore
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if !DockAccessibility.isTrusted {
            Button("Allow Accessibility to show chips…") { DockAccessibility.requestTrust() }
            Divider()
        }
        Button(delegate.overlayEnabled ? "Hide Dock Chips" : "Show Dock Chips") {
            delegate.setOverlay(enabled: !delegate.overlayEnabled)
        }
        Button("Settings…") {
            NSApp.activate(ignoringOtherApps: true)
            openWindow(id: SettingsView.windowID)
        }
        .keyboardShortcut(",")
        Divider()
        Button("Quit ShinyDock") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }
}

extension Snapshot {
    /// One-line text for the menu, e.g. "5h 42% · Week 18%".
    var summary: String {
        metrics.map { metric in
            switch metric {
            case .gauge(let label, let fraction, _): return "\(label) \(Int((fraction * 100).rounded()))%"
            case .quantity(let label, let value, let unit): return "\(label) \(String(format: "%.2f", value)) \(unit)"
            case .text(let label, let value): return "\(label) \(value)"
            case .badge(let value): return value
            case .status(_, let message): return message
            }
        }.joined(separator: " · ")
    }
}
