import AppKit
import ShinyDockCore
import SwiftUI

/// The one hover look for AI tools: the icon fills like a battery with what's LEFT in the
/// shortest window (green, amber from 75% used, red from 90%), as tinted glass with a bright
/// straight top edge. The fill is masked by the app's real icon, so it hugs the artwork's exact
/// shape and corners. One bold number; the weekly window is a small ring, no captions.
struct LevelOverlay: View {
    let windows: [UsageWindow]
    let bundleID: String

    private var primary: UsageWindow { windows[0] }
    private var weekly: UsageWindow? { windows.count > 1 ? windows.last : nil }
    private var left: Double { max(0, min(1, 1 - primary.fraction)) }
    private var color: Color { Self.levelColor(used: primary.fraction) }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            // Apple's icon grid: artwork sits ~10% in from each edge of the icon square.
            let art = CGRect(origin: .zero, size: size).insetBy(dx: size.width * 0.1, dy: size.height * 0.1)
            let level = art.height * left
            ZStack(alignment: .topLeading) {
                ZStack(alignment: .bottom) {
                    LinearGradient(colors: [color.opacity(0.4), color.opacity(0.62)], startPoint: .top, endPoint: .bottom)
                        .frame(height: level + (size.height - art.maxY))
                    LinearGradient(colors: [.white.opacity(0), .white.opacity(0.95), .white.opacity(0)],
                                   startPoint: .leading, endPoint: .trailing)
                        .frame(height: 1.5)
                        .offset(y: -(level + size.height - art.maxY) + 1)
                        .opacity(left > 0.01 && left < 0.99 ? 1 : 0)
                }
                .frame(width: size.width, height: size.height, alignment: .bottom)
                .mask { IconMask(bundleID: bundleID) }

                Text("\(Int((left * 100).rounded()))%")
                    .font(.system(size: art.width * 0.32, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.55), radius: 2, y: 1)
                    .shadow(color: .black.opacity(0.25), radius: 5)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: art.width * 0.9)
                    .position(x: art.midX, y: art.midY)

                if let weekly {
                    UsageRing(fraction: 1 - weekly.fraction, tint: Self.levelColor(used: weekly.fraction), track: .white)
                        .frame(width: art.width * 0.18, height: art.width * 0.18)
                        .shadow(color: .black.opacity(0.45), radius: 1.5)
                        .position(x: art.minX + art.width * 0.17, y: art.minY + art.width * 0.17)
                }
            }
        }
        .animation(.easeInOut(duration: 0.35), value: left)
    }

    /// Green while plenty is left, amber from 75% used, red from 90% used.
    static func levelColor(used: Double) -> Color {
        used >= 0.9 ? Color(red: 1, green: 0.27, blue: 0.23)
            : used >= 0.75 ? Color(red: 1, green: 0.66, blue: 0.1)
            : Color(red: 0.2, green: 0.84, blue: 0.42)
    }
}

/// The app's own icon used as an alpha mask; falls back to Apple's rounded-square shape.
private struct IconMask: View {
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
