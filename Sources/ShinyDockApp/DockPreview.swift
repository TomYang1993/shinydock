import AppKit
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

/// What an app shows on its Dock icon, drawn with the real overlay views so Settings teaches
/// by picture: the glass fill for usage and storage, activity rings for CPU and memory.
enum OverlayLook: Equatable {
    /// `cpu` and `memory` are the rings with only one metric chosen (used by the guide).
    /// `storage` is the fill in neutral grey, for cloud drives.
    case fill, storage, rings, cpu, memory, label

    init(kind: String) {
        switch kind {
        case "process.usage": self = .rings
        case "pikpak.storage": self = .storage
        case "claude.usage", "claude.statusline", "codex.usage", "grokbot.usage", "antigravity.usage", "dsh.usage": self = .fill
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
    var cpu: Double? = 38
    var memoryBytes: Double? = Double(ProcessInfo.processInfo.physicalMemory) * 0.18
    var text = "Working"
    var size: CGFloat = 64
    /// Draw the fill in this look instead of the app's saved one (Settings' design picker).
    var style: OverlayStyle?
    /// Draw this exact window instead of one made from `used` (DeepSeek's spend).
    var window: UsageWindow?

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
        case .fill, .storage:
            LevelOverlay(windows: [window ?? UsageWindow(label: look == .storage ? "Used" : "5h", fraction: used,
                                                         resetsAt: nil, minutes: 300)],
                         bundleID: bundleID, style: style)
        case .rings:
            ActivityRings(cpuPercent: cpu, memoryBytes: memoryBytes)
        case .cpu:
            ActivityRings(cpuPercent: cpu, memoryBytes: nil)
        case .memory:
            ActivityRings(cpuPercent: nil, memoryBytes: memoryBytes)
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
/// Live values are used when SmartDock has them, otherwise sample ones.
struct DockPreview: View {
    let bundleID: String
    let look: OverlayLook
    var metrics: [Metric] = []

    private var used: Double { UsageWindow.from(metrics).first?.fraction ?? 0.36 }
    private var rings: (cpu: Double?, memory: Double?)? { ActivityRings.values(from: metrics) }

    var body: some View {
        HStack(alignment: .top, spacing: 28) {
            frame("Default") { PreviewIcon(bundleID: bundleID, look: look) }
            frame("On hover") {
                PreviewIcon(bundleID: bundleID, look: look, pointing: true, used: min(used, 0.79),
                            cpu: rings.map { $0.cpu } ?? 38,
                            memoryBytes: rings.map { $0.memory }
                                ?? Double(ProcessInfo.processInfo.physicalMemory) * 0.18,
                            text: text)
            }
            switch look {
            case .fill:
                frame("Running low") { PreviewIcon(bundleID: bundleID, look: .fill, pointing: true, used: 0.88) }
            case .storage:
                frame("Nearly full") { PreviewIcon(bundleID: bundleID, look: .storage, pointing: true, used: 0.88) }
            case .rings, .cpu, .memory:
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

/// Every look side by side, each on an app from your own Dock where possible, played as a
/// short loop so the meaning is obvious without words: the cursor glides onto the icon, the
/// overlay appears, the value moves, then the cursor leaves and the icon is plain again.
/// - AI tools: usage drains and turns red. Cloud drives: storage fills up in neutral grey.
/// - CPU & memory gets three icons so the colours teach themselves: CPU only (blue ring and
///   blue number), memory only (purple), and both, where memory climbs past CPU and the
///   number switches to purple: the higher one is always the one shown.
/// Plays for a few loops each time Settings becomes the key window, then rests on the still
/// "pointing" frame (also shown with Reduce Motion): redrawing it at 30 fps costs ~25% CPU.
struct LooksGuide: View {
    /// (look, bundle ID of an app that uses it, caption)
    let examples: [(look: OverlayLook, bundleID: String, caption: String)]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.controlActiveState) private var activeState
    @State private var playing = false

    private static let ram = Double(ProcessInfo.processInfo.physicalMemory)

    var body: some View {
        let still = reduceMotion || !playing
        TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            HStack(alignment: .top, spacing: 22) {
                ForEach(Array(examples.enumerated()), id: \.offset) { index, example in
                    let frame = LoopFrame(time: time + Double(index) * 0.6, hold: example.look == .rings ? 4.2 : 3.1)
                    VStack(spacing: 6) {
                        icon(example, index: index, frame: frame, time: time, still: still)
                        caption(example)
                            .font(.caption2)
                            .multilineTextAlignment(.center).frame(width: 88)
                    }
                }
            }
            .transaction { $0.disablesAnimations = true; $0.animation = nil }  // the clock drives every frame
        }
        .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .background(DockShelf())
        .task(id: activeState) {
            playing = activeState == .key
            guard playing else { return }
            try? await Task.sleep(for: .seconds(16))  // about two loops
            playing = false
        }
    }

    private func icon(_ example: (look: OverlayLook, bundleID: String, caption: String),
                      index: Int, frame: LoopFrame, time: TimeInterval, still: Bool) -> some View {
        if still {
            return PreviewIcon(bundleID: example.bundleID, look: example.look, pointing: true,
                               cpu: 42, memoryBytes: Self.ram * 0.3, size: 52)
        }
        let p = frame.progress
        let wobble = sin(time * 2.3 + Double(index)) * 0.5 + 0.5
        var used = 0.0, cpu = 0.0, memory = 0.0
        switch example.look {
        case .fill:
            used = 0.10 + 0.78 * p   // 90% left draining to 12%: turns red
        case .storage:
            used = 0.25 + 0.40 * p   // storage filling up, always the same grey
        case .cpu:
            cpu = (8 + 60 * p) + 6 * wobble * p
        case .memory:
            memory = 0.05 + 0.55 * p
        case .rings:
            // CPU starts higher; memory climbs past it, and the number turns purple.
            cpu = 46 - 22 * p + 4 * wobble * p
            memory = 0.12 + 0.50 * p
        case .label:
            break
        }
        return PreviewIcon(bundleID: example.bundleID, look: example.look,
                           cursor: frame.cursor, overlayOpacity: frame.overlay, used: used,
                           cpu: cpu, memoryBytes: Self.ram * memory, size: 52)
    }

    /// Ring captions name their metric in its ring colour.
    private func caption(_ example: (look: OverlayLook, bundleID: String, caption: String)) -> Text {
        let cpu = Text("CPU").foregroundStyle(ActivityRings.cpuColor).fontWeight(.bold)
        let memory = Text("memory").foregroundStyle(ActivityRings.memoryColor).fontWeight(.bold)
        let other = Text("Other apps\n").foregroundStyle(.secondary)
        switch example.look {
        case .cpu: return other + cpu
        case .memory: return other + memory
        case .rings: return other + cpu + Text(" + ").foregroundStyle(.secondary) + memory
        default: return Text(example.caption).foregroundStyle(.secondary)
        }
    }
}

/// Live AI usage on a strip of Dock, one icon per AI tool, in the order given. A tool with
/// no reading yet shows its plain icon.
struct AIUsageRow: View {
    let items: [(bundleID: String, used: Double?)]

    var body: some View {
        HStack(alignment: .top, spacing: 22) {
            ForEach(items, id: \.bundleID) { item in
                VStack(spacing: 6) {
                    PreviewIcon(bundleID: item.bundleID, look: .fill, cursor: 0,
                                overlayOpacity: item.used == nil ? 0 : 1, used: item.used ?? 0, size: 52)
                    // The icon's own badge shows the percent; only a missing reading needs words.
                    Text(item.used == nil ? "No data yet" : " ")
                        .font(.caption2).foregroundStyle(.secondary).frame(width: 88)
                }
            }
        }
        .padding(.horizontal, 18)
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
struct DockShelf: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(.ultraThinMaterial)
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
    }
}

/// DeepSeek showing today's spend: sample icons for Settings, filled to `used` of the daily
/// limit with the matching amount written on them. nil when DeepSeek shows its budget (or
/// it isn't DeepSeek), so the usual "% left" samples apply.
enum DeepSeekPreview {
    static func window(kind: String, options: [String: String]?, used: Double) -> UsageWindow? {
        guard kind == "dsh.usage" else { return nil }
        let settings = DeepSeekDisplay.Settings(options: options)
        guard settings.mode == .today else { return nil }
        return UsageWindow(label: DeepSeekDisplay.dailyLabel, fraction: used, resetsAt: nil, minutes: .max,
                           display: DeepSeekDisplay.short(used * settings.dailyLimit))
    }
}
