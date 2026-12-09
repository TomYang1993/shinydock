import AppKit
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

/// The whole menu-bar UI: show or hide the chips, Settings, Quit. The numbers live on the Dock.
struct StatusMenu: View {
    @ObservedObject var delegate: AppDelegate
    @ObservedObject var store: SnapshotStore
    @Environment(\.openWindow) private var openWindow

    /// "0.1.0-alpha.1" (full pre-release name), else the plain short version.
    static let appVersion: String = {
        let info = Bundle.main.infoDictionary
        return info?["SmartDockVersion"] as? String
            ?? info?["CFBundleShortVersionString"] as? String ?? "dev"
    }()

    var body: some View {
        if !DockAccessibility.isTrusted {
            Button("Allow Accessibility to show chips…") { DockAccessibility.openSettings() }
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
        if let updater = delegate.updater {
            Button("Check for Updates…") { updater.checkForUpdates(nil) }
        }
        Divider()
        Button("Quit SmartDock") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }
}

extension Snapshot {
    /// One line of text, e.g. "5-hour 58% left · Weekly 82% left", in the same terms as the
    /// Dock fill (what's left).
    var summary: String {
        metrics.map { metric in
            switch metric {
            case .gauge(let label, let fraction, _):
                if label == DeepSeekDisplay.budgetLabel {
                    return "Budget \(Int(((1 - fraction) * 100).rounded()))% left"
                }
                if label == DeepSeekDisplay.dailyLabel {
                    return "Daily limit \(Int((fraction * 100).rounded()))% spent"
                }
                if Metric.isLimitWindow(label) {
                    return "\(Metric.displayName(label)) \(Int(((1 - fraction) * 100).rounded()))% left"
                }
                return "\(label) \(Int((fraction * 100).rounded()))%"
            case .quantity(let label, let value, let unit): return "\(label) \(Self.format(value, unit: unit))"
            case .text(let label, let value): return "\(label) \(value)"
            case .badge(let value): return value
            case .status(_, let message): return message
            }
        }.joined(separator: " · ")
    }

    /// "CPU 12%", "Memory 9.3 GB", "Balance 12.50 CNY": percents whole, sizes to one decimal.
    static func format(_ value: Double, unit: String) -> String {
        switch unit {
        case "%": return "\(Int(value.rounded()))%"
        case "CNY": return String(format: "¥%.2f", value)
        case "GB", "MB", "TB", "KB": return String(format: value >= 100 ? "%.0f" : "%.1f", value) + " " + unit
        default: return String(format: "%.2f", value) + " " + unit
        }
    }
}
