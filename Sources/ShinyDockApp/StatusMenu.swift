import AppKit
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

/// The whole menu-bar UI: one status line per provider, then a few settings.
struct StatusMenu: View {
    @ObservedObject var delegate: AppDelegate
    @ObservedObject var store: SnapshotStore

    private var providerIDs: [String] {
        Array(Set(store.snapshots.keys).union(store.errors.keys)).sorted()
    }

    var body: some View {
        if !DockAccessibility.isTrusted {
            Button("Allow Accessibility to show chips…") { DockAccessibility.requestTrust() }
            Divider()
        }
        ForEach(providerIDs, id: \.self) { id in
            Text(line(for: id))
        }
        Divider()
        Button(delegate.overlayEnabled ? "Hide Dock Chips" : "Show Dock Chips") {
            delegate.setOverlay(enabled: !delegate.overlayEnabled)
        }
        if delegate.claudeCodeConnected {
            Button("Disconnect Claude Code") { delegate.disconnectClaudeCode() }
        } else {
            Button("Connect Claude Code…") { delegate.connectClaudeCode() }
        }
        Button("Refresh Now") { delegate.refreshAll() }
        Button("Open Settings File…") { delegate.openSettingsFile() }
        Button("Hide Menu Bar Icon") { UserDefaults.standard.set(false, forKey: "showMenuBarIcon") }
        Divider()
        Button("Quit ShinyDock") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }

    private func line(for id: String) -> String {
        if let snapshot = store.snapshots[id] {
            let stale = store.errors[id] != nil ? " (stale)" : ""
            return "\(id): \(snapshot.summary)\(stale)"
        }
        return "\(id): ⚠︎ \(store.errors[id] ?? "waiting")"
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
