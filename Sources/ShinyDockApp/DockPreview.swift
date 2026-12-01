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
/// overlay appears, the value moves (usage drains and turns red, storage fills up), then the
/// cursor leaves and the icon is plain again. The rings take longer to teach their colours:
/// a CPU-heavy moment (only the outer ring), a memory-heavy one (only the inner ring), then
/// the everyday look with both, while the matching word in the caption lights up in its colour.
/// Only runs while Settings is open; with Reduce Motion it shows the still "pointing" frame.
struct LooksGuide: View {
    /// (look, bundle ID of an app that uses it, caption)
    let examples: [(look: OverlayLook, bundleID: String, caption: String)]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let ram = Double(ProcessInfo.processInfo.physicalMemory)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            HStack(alignment: .top, spacing: 26) {
                ForEach(Array(examples.enumerated()), id: \.offset) { index, example in
                    let frame = LoopFrame(time: time + Double(index) * 0.6,
                                          hold: example.look == .rings ? 7.5 : 3.1)
                    VStack(spacing: 6) {
                        icon(example, index: index, frame: frame, time: time)
                        caption(example, frame: frame)
                            .font(.caption2)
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
                      index: Int, frame: LoopFrame, time: TimeInterval) -> some View {
        if reduceMotion {
            return PreviewIcon(bundleID: example.bundleID, look: example.look, pointing: true, size: 52)
        }
        let used: Double
        switch (example.look, index) {
        case (.fill, 0): used = 0.10 + 0.78 * frame.progress   // 90% left draining to 12%: turns red
        case (.fill, _): used = 0.25 + 0.40 * frame.progress   // storage filling up
        default: used = 0
        }
        let rings = RingsScript(at: frame.held, wobble: sin(time * 2.3) * 0.5 + 0.5)
        return PreviewIcon(bundleID: example.bundleID, look: example.look,
                           cursor: frame.cursor, overlayOpacity: frame.overlay, used: used,
                           cpu: rings.cpu, memoryBytes: Self.ram * rings.memory, size: 52)
    }

    /// For the rings, "CPU" and "memory" light up in their ring colour while that ring plays.
    private func caption(_ example: (look: OverlayLook, bundleID: String, caption: String),
                         frame: LoopFrame) -> Text {
        guard example.look == .rings else { return Text(example.caption).foregroundColor(.secondary) }
        let rings = RingsScript(at: reduceMotion ? 99 : frame.held, wobble: 0.5)
        let cpu = frame.overlay > 0.5 || reduceMotion ? rings.cpuLit : false
        let memory = frame.overlay > 0.5 || reduceMotion ? rings.memoryLit : false
        return Text("Other apps\n").foregroundColor(.secondary)
            + Text("CPU").foregroundColor(cpu ? ActivityRings.cpuColor : .secondary).fontWeight(cpu ? .bold : .regular)
            + Text(" and ").foregroundColor(.secondary)
            + Text("memory").foregroundColor(memory ? ActivityRings.memoryColor : .secondary)
                .fontWeight(memory ? .bold : .regular)
    }
}

/// The rings' story over the held part of the loop (seconds since the overlay appeared):
/// CPU-heavy, then memory-heavy, then both at everyday levels.
struct RingsScript {
    /// CPU percent and memory as a share of RAM.
    let cpu: Double
    let memory: Double
    let cpuLit: Bool
    let memoryLit: Bool

    init(at seconds: Double, wobble: Double) {
        func ramp(_ from: Double, _ to: Double, _ start: Double, _ length: Double) -> Double {
            let x = max(0, min(1, (seconds - start) / length))
            return from + (to - from) * x * x * (3 - 2 * x)
        }
        switch seconds {
        case ..<2.5:   // CPU heavy: outer ring sweeps up, memory stays empty
            cpu = ramp(0, 82, 0, 1.2) + 6 * wobble * min(1, seconds)
            memory = 0
            cpuLit = true; memoryLit = false
        case ..<5:     // memory heavy: CPU falls away, inner ring fills
            cpu = ramp(82, 3, 2.5, 0.6)
            memory = ramp(0, 0.72, 2.6, 1.2)
            cpuLit = false; memoryLit = true
        default:       // everyday: both, moderate
            cpu = ramp(3, 24, 5, 0.8) + 10 * wobble * min(1, seconds - 5)
            memory = ramp(0.72, 0.3, 5, 0.8)
            cpuLit = true; memoryLit = true
        }
    }
}

/// Where one loop is: rest, cursor in, overlay in, value moves for `hold` seconds, all out.
struct LoopFrame {
    let seconds: TimeInterval
    let hold: TimeInterval

    init(time: TimeInterval, hold: TimeInterval) {
        self.hold = hold
        seconds = time.truncatingRemainder(dividingBy: 2.9 + hold)
    }

    private var overlayIn: Double { 1.6 }
    private var overlayOut: Double { 1.6 + hold }

    /// 0 off to the side, 1 on the icon.
    var cursor: Double {
        if seconds < 0.8 { return 0 }
        if seconds < 1.4 { return ease((seconds - 0.8) / 0.6) }
        if seconds < overlayOut + 0.1 { return 1 }
        if seconds < overlayOut + 0.7 { return 1 - ease((seconds - overlayOut - 0.1) / 0.6) }
        return 0
    }

    var overlay: Double {
        if seconds < 1.3 || seconds >= overlayOut + 0.3 { return 0 }
        if seconds < overlayIn { return (seconds - 1.3) / 0.3 }
        if seconds > overlayOut { return 1 - (seconds - overlayOut) / 0.3 }
        return 1
    }

    /// Seconds since the overlay was fully shown.
    var held: Double { max(0, seconds - overlayIn) }

    /// How far a simple value has moved, 0...1, held at the end until the overlay fades.
    var progress: Double { ease(min(1, held / 2.6)) }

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
