import AppKit
import ShinyDockCore
import SwiftUI

/// The one hover look for AI tools: the icon fills like a battery with what's LEFT in the
/// shortest window (green, red at 20% left or less, like Apple's battery), as tinted glass with a bright
/// straight top edge. The fill is masked by the app's real icon, so it hugs the artwork's exact
/// shape and corners. One bold number, nothing else. Cloud-drive storage uses the same glass in
/// one neutral grey that never changes colour, filled to how FULL the drive is (% used).
///
/// Low (20% left or less) also needs a signal that works on red and orange icons, where a red
/// fill alone disappears. The person picks one per AI tool, on its page: a red pill behind the
/// number (default) or a gentle pulse of the whole icon while pointing at it.
enum LowQuotaStyle: String, CaseIterable {
    case pill, pulse
    /// The old app-wide choice, still the default for tools without their own.
    static let defaultsKey = "lowQuotaStyle"
    static func key(bundleID: String) -> String { "\(defaultsKey).\(bundleID)" }
    static var global: String {
        UserDefaults.standard.string(forKey: defaultsKey) ?? LowQuotaStyle.pill.rawValue
    }
}


struct LevelOverlay: View {
    let windows: [UsageWindow]
    let bundleID: String

    private var primary: UsageWindow { windows[0] }
    private var left: Double { max(0, min(1, 1 - primary.fraction)) }
    /// How high the glass fills, and the number on it: what's LEFT for AI usage (drains like a
    /// battery), what's USED for storage (fills up like a disk).
    /// DeepSeek's spend fills UP like storage, toward the daily limit.
    private var level: Double { neutral || spend ? max(0, min(1, primary.fraction)) : left }
    /// Cloud-drive storage ("Used" gauge) is one neutral glass at every level: a full drive
    /// isn't an emergency the way running out of AI usage is.
    private var neutral: Bool { primary.isStorage }
    /// Money spent today toward a limit: blue, orange from 80% of the limit, and the number
    /// on it is the money itself.
    private var spend: Bool { primary.isSpend }
    private var color: Color {
        if neutral { return Self.storageColor }
        if spend { return Self.spendColor(used: primary.fraction) }
        return Self.levelColor(used: primary.fraction)
    }
    private var isLow: Bool { !neutral && !spend && primary.fraction >= 0.8 }
    /// The number on the icon.
    private var label: String { primary.display ?? "\(Int((level * 100).rounded()))" }
    @AppStorage private var lowStyle: String
    /// This app's chosen look (glass fill or one of the dot designs), saved per app.
    @AppStorage private var styleRaw: String
    /// Settings' design picker draws each design without saving it.
    var styleOverride: OverlayStyle?

    init(windows: [UsageWindow], bundleID: String, style: OverlayStyle? = nil) {
        self.windows = windows
        self.bundleID = bundleID
        self.styleOverride = style
        _lowStyle = AppStorage(wrappedValue: LowQuotaStyle.global, LowQuotaStyle.key(bundleID: bundleID))
        _styleRaw = AppStorage(wrappedValue: "", OverlayStyle.key(bundleID: bundleID))
    }
    private var style: OverlayStyle { styleOverride ?? OverlayStyle.decode(styleRaw, ai: !neutral) }
    private var pulses: Bool { isLow && lowStyle == LowQuotaStyle.pulse.rawValue }
    private var pill: Bool { isLow && lowStyle != LowQuotaStyle.pulse.rawValue }

    var body: some View {
        if style.design == .glass {
            glass
        } else if style.design == .cover {
            // The picture shows as much as is spent: used for AI usage and DeepSeek's spend,
            // and for DeepSeek's budget, the part of the budget that's gone.
            CoverOverlay(reveal: neutral ? level : primary.fraction, label: primary.display ?? "\(label)%",
                         low: isLow, accent: spend ? Self.coinColor : nil,
                         bundleID: bundleID, style: style)
        } else {
            DotMatrixOverlay(level: level, neutral: neutral, low: isLow, bundleID: bundleID, style: style,
                             label: primary.display, accent: spend ? color : nil)
        }
    }

    private var glass: some View {
        GeometryReader { geometry in
            let size = geometry.size
            // Apple's icon grid: artwork sits ~10% in from each edge of the icon square.
            let art = CGRect(origin: .zero, size: size).insetBy(dx: size.width * 0.1, dy: size.height * 0.1)
            let level = art.height * self.level
            ZStack(alignment: .topLeading) {
                ZStack(alignment: .bottom) {
                    LinearGradient(colors: [color.opacity(0.4), color.opacity(0.62)], startPoint: .top, endPoint: .bottom)
                        .frame(height: level + (size.height - art.maxY))
                    LinearGradient(colors: [.white.opacity(0), .white.opacity(0.95), .white.opacity(0)],
                                   startPoint: .leading, endPoint: .trailing)
                        .frame(height: 1.5)
                        .offset(y: -(level + size.height - art.maxY) + 1)
                        .opacity(self.level > 0.01 && self.level < 0.99 ? 1 : 0)
                }
                .frame(width: size.width, height: size.height, alignment: .bottom)
                .mask { IconMask(bundleID: bundleID) }

                // Pulse: the whole icon glows red and fades, about once a second and a half,
                // and the fill brightens with it. Runs only while this low icon is pointed at.
                if pulses {
                    TimelineView(.animation(minimumInterval: 1 / 30)) { context in
                        let phase = context.date.timeIntervalSinceReferenceDate * 2 * .pi / 1.5
                        let glow = (sin(phase) + 1) / 2
                        ZStack(alignment: .bottom) {
                            Color(red: 1, green: 0.23, blue: 0.19).opacity(0.38 * glow)
                            Color(red: 1, green: 0.23, blue: 0.19).opacity(0.55 * glow)
                                .frame(height: level + (size.height - art.maxY))
                        }
                        .frame(width: size.width, height: size.height)
                        .mask { IconMask(bundleID: bundleID) }
                    }
                }

                Text(primary.display ?? "\(label)%")
                    .font(.system(size: art.width * (pill ? 0.28 : 0.32), weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(pill ? 0 : 0.55), radius: 2, y: 1)
                    .shadow(color: .black.opacity(pill ? 0 : 0.25), radius: 5)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, pill ? art.width * 0.08 : 0)
                    .padding(.vertical, pill ? art.width * 0.01 : 0)
                    .background {
                        // Pill: solid red with a white edge reads on any icon colour.
                        if pill {
                            Capsule().fill(Color(red: 1, green: 0.23, blue: 0.19))
                                .overlay(Capsule().strokeBorder(.white, lineWidth: max(1.5, art.width * 0.025)))
                                .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
                        }
                    }
                    .frame(width: art.width * 0.98)
                    .position(x: art.midX, y: art.midY)

            }
        }
        .animation(.easeInOut(duration: 0.35), value: level)
    }

    /// DeepSeek's spend on the picture: the number always sits on a gold coin.
    static let coinColor = Color(red: 1, green: 0.7, blue: 0.25)

    /// Spend toward a daily limit: blue, then orange from 80% of the limit.
    static func spendColor(used: Double) -> Color {
        used >= 0.8 ? coinColor : Color(red: 0.37, green: 0.66, blue: 1)
    }

    /// Storage: a light, neutral grey glass, the same at every level.
    static let storageColor = Color(white: 0.82)

    /// Like Apple's battery: green, then red at 20% left or less.
    static func levelColor(used: Double) -> Color {
        used >= 0.8 ? Color(red: 1, green: 0.27, blue: 0.23) : Color(red: 0.2, green: 0.84, blue: 0.42)
    }
}

/// The app's own icon used as an alpha mask; falls back to Apple's rounded-square shape.
struct IconMask: View {
    let bundleID: String

    var body: some View {
        if let image = IconImages.icon(bundleID: bundleID) {
            Image(nsImage: image).resizable().interpolation(.high)
        } else {
            GeometryReader { geometry in
                RoundedRectangle(cornerRadius: geometry.size.width * 0.18, style: .continuous)
                    .inset(by: geometry.size.width * 0.1)
            }
        }
    }
}

@MainActor
enum IconImages {
    private static var cache: [String: NSImage] = [:]

    static func icon(bundleID: String) -> NSImage? {
        if let cached = cache[bundleID] { return cached }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        let image = NSWorkspace.shared.icon(forFile: url.path)
        cache[bundleID] = image
        return image
    }
}
