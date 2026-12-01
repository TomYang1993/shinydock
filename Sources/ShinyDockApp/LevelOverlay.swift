import ShinyDockCore
import SwiftUI

/// How a hovered AI-tool icon shows its limit. All variants read like a battery: the level is
/// what's LEFT in the shortest window, green, then amber, then red as it runs low; one bold
/// centered number; the longest (weekly) window as a small ring in the top-left corner (the
/// top-right stays free for Apple's badges). Everything is clipped to the icon's own shape.
enum HoverLook: String, CaseIterable, Identifiable {
    case glass, battery, frosted, edge, rows

    var id: String { rawValue }

    var title: String {
        switch self {
        case .glass: "Glass fill"
        case .battery: "Battery bar"
        case .frosted: "Frosted fill"
        case .edge: "Edge line"
        case .rows: "Compact rows"
        }
    }

    static var current: HoverLook {
        UserDefaults.standard.string(forKey: "hoverLook").flatMap(HoverLook.init) ?? .glass
    }
}

struct LevelOverlay: View {
    let windows: [UsageWindow]
    let look: HoverLook

    private var primary: UsageWindow { windows[0] }
    private var weekly: UsageWindow? { windows.count > 1 ? windows.last : nil }
    private var left: Double { max(0, min(1, 1 - primary.fraction)) }
    private var color: Color { Self.levelColor(used: primary.fraction) }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let shape = RoundedRectangle(cornerRadius: size.width * 0.225, style: .continuous)
            ZStack {
                switch look {
                case .glass: glass(size)
                case .battery: battery(size)
                case .frosted: frosted(size)
                case .edge, .rows: edge(size)
                }
                if look != .battery { number(size).position(x: size.width / 2, y: size.height * 0.54) }
                if let weekly {
                    UsageRing(fraction: 1 - weekly.fraction, tint: Self.levelColor(used: weekly.fraction), track: .white)
                        .frame(width: size.width * 0.16, height: size.width * 0.16)
                        .shadow(color: .black.opacity(0.45), radius: 1.5)
                        .position(x: size.width * 0.17, y: size.width * 0.17)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipShape(shape)
            .overlay(shape.strokeBorder(.white.opacity(0.22), lineWidth: 0.75))
        }
        .animation(.easeInOut(duration: 0.35), value: left)
    }

    // MARK: Variants

    /// Translucent tinted liquid up to the level, artwork visible through it, bright top edge.
    private func glass(_ size: CGSize) -> some View {
        let level = size.height * left
        return ZStack(alignment: .bottom) {
            LinearGradient(colors: [color.opacity(0.42), color.opacity(0.62)], startPoint: .top, endPoint: .bottom)
                .frame(height: level)
            highlight(width: size.width).offset(y: -level + 1)
        }
        .frame(width: size.width, height: size.height, alignment: .bottom)
    }

    /// Frosted glass up to the level (blurs the artwork), faint tint and a soft glowing edge.
    private func frosted(_ size: CGSize) -> some View {
        let level = size.height * left
        return ZStack(alignment: .bottom) {
            Rectangle().fill(.ultraThinMaterial).frame(height: level)
            color.opacity(0.28).frame(height: level)
            highlight(width: size.width)
                .shadow(color: color.opacity(0.9), radius: 4)
                .offset(y: -level + 1)
        }
        .frame(width: size.width, height: size.height, alignment: .bottom)
    }

    /// Just a bright line across the icon at the level, with a whisper of tint below it.
    private func edge(_ size: CGSize) -> some View {
        let level = size.height * left
        return ZStack(alignment: .bottom) {
            LinearGradient(colors: [color.opacity(0.22), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: min(level, size.height * 0.25))
                .offset(y: -(level - min(level, size.height * 0.25)))
            Rectangle().fill(color).frame(height: 2)
                .shadow(color: color, radius: 3)
                .offset(y: -level + 1)
        }
        .frame(width: size.width, height: size.height, alignment: .bottom)
    }

    /// A real battery standing inside the icon: outlined body, cap, fill from the bottom,
    /// number beside it. A soft shade behind keeps it readable on any icon.
    private func battery(_ size: CGSize) -> some View {
        let bodyWidth = size.width * 0.26, bodyHeight = size.height * 0.6
        let inner = bodyHeight - 4
        return ZStack {
            Color.black.opacity(0.28)
            HStack(spacing: size.width * 0.06) {
                VStack(spacing: 1.5) {
                    RoundedRectangle(cornerRadius: 1.5).fill(.white.opacity(0.9))
                        .frame(width: bodyWidth * 0.4, height: 2.5)
                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: bodyWidth * 0.22, style: .continuous)
                            .strokeBorder(.white.opacity(0.9), lineWidth: 1.5)
                        RoundedRectangle(cornerRadius: bodyWidth * 0.14, style: .continuous)
                            .fill(color)
                            .frame(height: max(2, inner * left))
                            .padding(2.5)
                    }
                    .frame(width: bodyWidth, height: bodyHeight)
                }
                number(size)
            }
        }
    }

    // MARK: Pieces

    private func highlight(width: CGFloat) -> some View {
        LinearGradient(colors: [.white.opacity(0), .white.opacity(0.95), .white.opacity(0)],
                       startPoint: .leading, endPoint: .trailing)
            .frame(width: width, height: 1.5)
    }

    private func number(_ size: CGSize) -> some View {
        VStack(spacing: 0) {
            Text("\(Int((left * 100).rounded()))%")
                .font(.system(size: size.width * 0.26, weight: .heavy, design: .rounded))
                .monospacedDigit()
            Text("\(primary.label) left")
                .font(.system(size: max(7, size.width * 0.1), weight: .semibold, design: .rounded))
                .opacity(0.85)
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.55), radius: 2, y: 1)
        .shadow(color: .black.opacity(0.25), radius: 5)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }

    /// Green while plenty is left, amber from 75% used, red from 90% used.
    static func levelColor(used: Double) -> Color {
        used >= 0.9 ? Color(red: 1, green: 0.27, blue: 0.23)
            : used >= 0.75 ? Color(red: 1, green: 0.66, blue: 0.1)
            : Color(red: 0.2, green: 0.84, blue: 0.42)
    }
}
