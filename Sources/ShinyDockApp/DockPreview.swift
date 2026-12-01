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
    /// For the animated guide: how far the cursor has arrived (0 off to the side, 1 on the
    /// icon) and how visible the overlay is. Both default to the `pointing` state.
    var cursor: Double?
    var overlayOpacity: Double?
    /// Share used, 0...1, for the fill. Ignored by other looks.
    var used: Double = 0.36
    var cpu: Double = 38
    var memoryBytes: Double = Double(ProcessInfo.processInfo.physicalMemory) * 0.18
    var text = "Working"
    var size: CGFloat = 64

    var body: some View {
        VStack(spacing: size * 0.06) {
            let arrived = cursor ?? (pointing ? 1 : 0)
            let shown = overlayOpacity ?? (pointing ? 1 : 0)
            ZStack {
                icon
                if shown > 0 { overlay.opacity(shown) }
            }
            .frame(width: size, height: size)
            .overlay(alignment: .bottomTrailing) {
                if arrived > 0 {
                    Image(systemName: "cursorarrow")
                        .font(.system(size: size * 0.26, weight: .semibold))
                        .foregroundStyle(.black)
                        .shadow(color: .white, radius: 0.5)
                        .shadow(color: .white, radius: 0.5)
                        .offset(x: size * 0.08 + (1 - arrived) * size * 0.7,
                                y: size * 0.12 + (1 - arrived) * size * 0.35)
                        .opacity(min(1, arrived * 3))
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

/// The three looks side by side, each on an app from your own Dock where possible, played as
/// a short loop so the meaning is obvious without words: the cursor glides onto the icon, the
/// overlay appears, the value moves (usage drains and turns red, storage fills up, the rings
/// sweep and CPU wanders), then the cursor leaves and the icon is plain again.
/// Only runs while Settings is open; with Reduce Motion it shows the still "pointing" frame.
struct LooksGuide: View {
    /// (look, bundle ID of an app that uses it, caption)
    let examples: [(look: OverlayLook, bundleID: String, caption: String)]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            HStack(alignment: .top, spacing: 26) {
                ForEach(Array(examples.enumerated()), id: \.offset) { index, example in
                    VStack(spacing: 6) {
                        icon(example, index: index, time: time)
                        Text(example.caption).font(.caption2).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center).frame(width: 92)
                    }
                }
            }
            .transaction { $0.disablesAnimations = true; $0.animation = nil }  // the clock drives every frame
        }
        .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .background(DockShelf())
    }

    private func icon(_ example: (look: OverlayLook, bundleID: String, caption: String),
                      index: Int, time: TimeInterval) -> some View {
        if reduceMotion {
            return PreviewIcon(bundleID: example.bundleID, look: example.look, pointing: true, size: 52)
        }
        let frame = LoopFrame(seconds: (time + Double(index) * 0.6).truncatingRemainder(dividingBy: LoopFrame.period))
        let used: Double
        switch (example.look, index) {
        case (.fill, 0): used = 0.10 + 0.78 * frame.progress   // 90% left draining to 12%: turns red
        case (.fill, _): used = 0.25 + 0.40 * frame.progress   // storage filling up
        default: used = 0
        }
        let wobble = sin(time * 2.3 + Double(index)) * 0.5 + 0.5
        return PreviewIcon(bundleID: example.bundleID, look: example.look,
                           cursor: frame.cursor, overlayOpacity: frame.overlay, used: used,
                           cpu: (12 + 40 * wobble) * frame.progress.squareRoot(),
                           memoryBytes: Double(ProcessInfo.processInfo.physicalMemory) * 0.28 * frame.progress,
                           size: 52)
    }
}

/// Where one 6-second loop is: rest, cursor in, overlay in, value moves, everything out.
struct LoopFrame {
    static let period: TimeInterval = 6
    let seconds: TimeInterval

    /// 0 off to the side, 1 on the icon.
    var cursor: Double {
        if seconds < 0.8 { return 0 }
        if seconds < 1.4 { return ease((seconds - 0.8) / 0.6) }
        if seconds < 4.8 { return 1 }
        if seconds < 5.4 { return 1 - ease((seconds - 4.8) / 0.6) }
        return 0
    }

    var overlay: Double {
        if seconds < 1.3 || seconds >= 5.0 { return 0 }
        if seconds < 1.6 { return (seconds - 1.3) / 0.3 }
        if seconds > 4.7 { return 1 - (seconds - 4.7) / 0.3 }
        return 1
    }

    /// How far the value has moved, 0...1, held at the end until the overlay fades.
    var progress: Double {
        if seconds < 1.6 { return 0 }
        return ease(min(1, (seconds - 1.6) / 2.6))
    }

    private func ease(_ x: Double) -> Double { x * x * (3 - 2 * x) }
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
