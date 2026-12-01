import AppKit
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

/// What an app shows on its Dock icon, drawn with the real overlay views so Settings teaches
/// by picture: the glass fill for usage and storage, activity rings for CPU and memory.
enum OverlayLook: Equatable {
    case fill, rings, label

    init(kind: String) {
        switch kind {
        case "process.usage": self = .rings
        case "claude.usage", "claude.statusline", "codex.usage", "grokbot.usage", "rclone.about": self = .fill
        default: self = .label
        }
    }
}

/// One Dock icon with (or without) its hover overlay, on a little piece of Dock.
struct PreviewIcon: View {
    let bundleID: String
    let look: OverlayLook
    var pointing = false
    /// Share used, 0...1, for the fill. Ignored by other looks.
    var used: Double = 0.36
    var cpu: Double = 38
    var memoryBytes: Double = Double(ProcessInfo.processInfo.physicalMemory) * 0.18
    var text = "Working"
    var size: CGFloat = 64

    var body: some View {
        VStack(spacing: size * 0.06) {
            ZStack {
                icon
                if pointing { overlay }
            }
            .frame(width: size, height: size)
            .overlay(alignment: .bottomTrailing) {
                if pointing {
                    Image(systemName: "cursorarrow")
                        .font(.system(size: size * 0.26, weight: .semibold))
                        .foregroundStyle(.black)
                        .shadow(color: .white, radius: 0.5)
                        .shadow(color: .white, radius: 0.5)
                        .offset(x: size * 0.08, y: size * 0.12)
                }
            }
            Circle().fill(Color.primary.opacity(0.55)).frame(width: 4, height: 4)  // the running dot
        }
    }

    @ViewBuilder private var icon: some View {
        if let image = IconImages.icon(bundleID: bundleID) {
            Image(nsImage: image).resizable().interpolation(.high)
        } else {
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .fill(Color.gray.opacity(0.35))
                .padding(size * 0.1)
        }
    }

    @ViewBuilder private var overlay: some View {
        switch look {
        case .fill:
            LevelOverlay(windows: [UsageWindow(label: "5h", fraction: used, resetsAt: nil, minutes: 300)],
                         bundleID: bundleID)
        case .rings:
            ActivityRings(cpuPercent: cpu, memoryBytes: memoryBytes)
        case .label:
            Text(text)
                .font(.system(size: size * 0.15, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, size * 0.06).padding(.vertical, size * 0.03)
                .background(Capsule().fill(.black.opacity(0.55)))
                .frame(width: size * 0.8)
                .offset(y: size * 0.22)
        }
    }
}

/// A strip of Dock showing one app: at rest, when pointed at, and (for the fill) almost out.
/// Live values are used when ShinyDock has them, otherwise sample ones.
struct DockPreview: View {
    let bundleID: String
    let look: OverlayLook
    var metrics: [Metric] = []

    private var used: Double { UsageWindow.from(metrics).first?.fraction ?? 0.36 }
    private var rings: (cpu: Double, memory: Double)? { ActivityRings.values(from: metrics) }

    var body: some View {
        HStack(alignment: .top, spacing: 28) {
            frame("Resting") { PreviewIcon(bundleID: bundleID, look: look) }
            frame("Pointing") {
                PreviewIcon(bundleID: bundleID, look: look, pointing: true, used: min(used, 0.79),
                            cpu: rings?.cpu ?? 38,
                            memoryBytes: rings?.memory ?? Double(ProcessInfo.processInfo.physicalMemory) * 0.18,
                            text: text)
            }
            switch look {
            case .fill:
                frame("Almost out") { PreviewIcon(bundleID: bundleID, look: .fill, pointing: true, used: 0.88) }
            case .rings:
                VStack(alignment: .leading, spacing: 8) {
                    legend("CPU", color: ActivityRings.cpuColor)
                    legend("Memory", color: ActivityRings.memoryColor)
                }
                .padding(.top, 18)
            case .label:
                EmptyView()
            }
        }
        .padding(.horizontal, 22).padding(.top, 16).padding(.bottom, 10)
        .frame(maxWidth: .infinity)
        .background(DockShelf())
    }

    private var text: String {
        for metric in metrics {
            if case .text(_, let value) = metric { return value }
        }
        return "MyProject"
    }

    private func frame<Content: View>(_ caption: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 6) {
            content()
            Text(caption).font(.caption2).foregroundStyle(.secondary)
        }
    }

    private func legend(_ title: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().strokeBorder(color, lineWidth: 3).frame(width: 14, height: 14)
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// The three looks side by side, each on an app from your own Dock where possible.
struct LooksGuide: View {
    /// (look, bundle ID of an app that uses it, caption)
    let examples: [(look: OverlayLook, bundleID: String, caption: String)]

    var body: some View {
        HStack(alignment: .top, spacing: 26) {
            ForEach(Array(examples.enumerated()), id: \.offset) { _, example in
                VStack(spacing: 6) {
                    PreviewIcon(bundleID: example.bundleID, look: example.look, pointing: true, size: 52)
                    Text(example.caption).font(.caption2).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center).frame(width: 92)
                }
            }
        }
        .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .background(DockShelf())
    }
}

/// A translucent slab like the Dock itself.
private struct DockShelf: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(.ultraThinMaterial)
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
    }
}
