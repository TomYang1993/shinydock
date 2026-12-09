import AppKit
import SwiftUI

/// How one app's hover overlay looks (AI usage or cloud-drive storage), chosen on its page in
/// Settings. "Glass fill" is the original look; the other six draw the level and the number as
/// a grid of dots, like a small LED matrix. Saved per app in UserDefaults as one JSON string.
struct OverlayStyle: Codable, Equatable {
    enum Design: String, Codable, CaseIterable, Identifiable {
        case glass, led, glassDots, readout, ring, wave, orb, cover
        var id: String { rawValue }
        var title: String {
            switch self {
            case .glass: return "Glass fill"
            case .led: return "LED panel"
            case .glassDots: return "Glass dots"
            case .readout: return "Readout strip"
            case .ring: return "Dot ring"
            case .wave: return "Halftone wave"
            case .orb: return "Dot orb"
            case .cover: return "Image cover"
            }
        }
    }
    /// The designs Settings offers for now; the others stay in code but hidden.
    static let offered: [Design] = [.glass, .led, .ring]
    /// AI tools also get "Image cover" (a picture that shows more as the usage is spent).
    static func offered(ai: Bool) -> [Design] { ai ? offered + [.cover] : offered }

    enum Palette: String, Codable, CaseIterable { case battery, white, tint }
    enum DotShape: String, Codable, CaseIterable { case round, square, fine }
    enum Motion: String, Codable, CaseIterable { case still, intro }

    var design: Design = .glass
    var palette: Palette = .battery
    var shape: DotShape = .round
    var motion: Motion = .intro
    /// How bright the lit dots are, 0.2...1.
    var strength: Double = 0.85
    /// How dark the glass behind the dots is, 0 (clear) ... 1.
    var backdrop: Double = 0.55
    /// "Image cover": the person's own picture (a file name in CoverImages.folder); nil = the
    /// picture that comes with SmartDock.
    var cover: String? = nil

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        design = (try? c.decodeIfPresent(Design.self, forKey: .design)) ?? .glass
        palette = (try? c.decodeIfPresent(Palette.self, forKey: .palette)) ?? .battery
        shape = (try? c.decodeIfPresent(DotShape.self, forKey: .shape)) ?? .round
        motion = (try? c.decodeIfPresent(Motion.self, forKey: .motion)) ?? .intro
        strength = (try? c.decodeIfPresent(Double.self, forKey: .strength)) ?? 0.85
        backdrop = (try? c.decodeIfPresent(Double.self, forKey: .backdrop)) ?? 0.55
        cover = try? c.decodeIfPresent(String.self, forKey: .cover)
    }

    static func key(bundleID: String) -> String { "overlayStyle.\(bundleID)" }

    /// An app's saved style. Nothing saved yet (or a design that's hidden now): AI tools get
    /// the LED panel, cloud drives keep the glass fill.
    static func decode(_ raw: String, ai: Bool) -> OverlayStyle {
        var style = OverlayStyle()
        if !raw.isEmpty, let saved = try? JSONDecoder().decode(OverlayStyle.self, from: Data(raw.utf8)) {
            style = saved
            if offered(ai: ai).contains(style.design) { return style }
        }
        style.design = ai ? .led : .glass
        return style
    }

    var encoded: String {
        guard let data = try? JSONEncoder().encode(self) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }
}

/// The six dot designs. Same rules as the glass fill: AI tools show % left and go red at 20% or
/// less, whatever the colour; cloud drives show % used, never red. The number sits on a small
/// dark plate so it reads over any icon artwork. "Intro" plays once when the overlay appears
/// (dots light up, ring sweeps, digits flicker in), then everything is still.
struct DotMatrixOverlay: View {
    /// What the dots fill to: % left for AI tools, % used for storage.
    let level: Double
    let neutral: Bool
    let low: Bool
    let bundleID: String
    let style: OverlayStyle
    /// Written instead of the percent (DeepSeek's spend: "1.8", "23k").
    var label: String? = nil
    /// Replaces the battery green/red (DeepSeek's spend: blue, orange near the limit).
    var accent: Color? = nil

    @State private var start = Date()
    @State private var introDone = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let color = dotColor
        let animate = style.motion == .intro && !reduceMotion && !introDone
        Group {
            if animate {
                TimelineView(.animation) { context in
                    canvas(color: color, t: context.date.timeIntervalSince(start))
                }
            } else {
                canvas(color: color, t: 100)
            }
        }
        // Clipped by the app's real icon, like the glass and cover looks: the backdrop reaches the
        // artwork's true edge (80.5% of the square, not the 80% grid), so no bright rim shows.
        .mask { IconMask(bundleID: bundleID) }
        .onAppear { start = Date() }
        .task {
            guard style.motion == .intro else { return }
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            introDone = true
        }
    }

    private var dotColor: Color {
        if let accent, style.palette == .battery { return accent }
        if !neutral && low { return Self.red }
        switch style.palette {
        case .battery: return neutral ? Color(white: 0.82) : Self.green
        case .white: return Color(white: 0.96)
        case .tint: return IconTint.color(bundleID: bundleID)
        }
    }

    static let green = Color(red: 0.2, green: 0.84, blue: 0.42)
    static let red = Color(red: 1, green: 0.27, blue: 0.23)

    private func canvas(color: Color, t: Double) -> some View {
        let painter = DotPainter(level: max(0, min(1, level)), style: style, color: color, t: t, label: label)
        return Canvas { context, size in painter.draw(in: &context, size: size) }
    }
}

/// Draws one frame. `t` is seconds since the overlay appeared (large when still).
private struct DotPainter {
    let level: Double
    let style: OverlayStyle
    let color: Color
    let t: Double
    let label: String?

    private struct Cell { let c: Int; let r: Int; let x: CGFloat; let y: CGFloat; var yb: Int }
    private struct Digits {
        var cells: Set<Int> = []
        var c0 = 0, r0 = 0, w = 0, h = 7
        func has(_ c: Int, _ r: Int) -> Bool { cells.contains(c * 1000 + r) }
    }

    private var n: Int { style.shape == .fine ? 25 : 17 }
    private var text: String {
        if let label { return label }
        let number = "\(Int((level * 100).rounded()))"
        return style.shape == .fine ? number + "%" : number
    }

    func draw(in ctx: inout GraphicsContext, size: CGSize) {
        // Apple's icon grid: the artwork sits ~10% in from each edge.
        let side = min(size.width, size.height)
        let art = CGRect(x: (size.width - side) / 2 + side * 0.1, y: (size.height - side) / 2 + side * 0.1,
                         width: side * 0.8, height: side * 0.8)
        let radius = art.width * 0.225
        switch style.design {
        case .glass, .cover: break
        case .led: led(&ctx, art, radius)
        case .glassDots: glassDots(&ctx, art, radius)
        case .readout: readout(&ctx, art, radius)
        case .ring: ring(&ctx, art, radius)
        case .wave: wave(&ctx, art, radius)
        case .orb: orb(&ctx, art, radius)
        }
    }

    // MARK: Designs

    private func led(_ ctx: inout GraphicsContext, _ art: CGRect, _ radius: CGFloat) {
        let (p, cells) = lattice(art, radius)
        let r = p * 0.36, lit = Int((level * Double(n)).rounded()), digits = layout(text)
        backdrop(&ctx, art, radius, style.backdrop * 0.75)
        for d in cells where !digits.has(d.c, d.r) {
            if d.yb < lit && t > Double(d.yb) * 0.03 {
                let a = style.strength * 0.9
                if d.yb == lit - 1 {
                    dot(&ctx, d.x, d.y, r, .white, a * 0.75)
                    dot(&ctx, d.x, d.y, r * 0.8, color, a * 0.5)
                } else {
                    dot(&ctx, d.x, d.y, r, color, a)
                }
            } else {
                dot(&ctx, d.x, d.y, r * 0.85, .white, 0.07 + 0.1 * style.strength)
            }
        }
        number(&ctx, art, p, cells, digits, plate: 0)
    }

    private func glassDots(_ ctx: inout GraphicsContext, _ art: CGRect, _ radius: CGFloat) {
        let (p, cells) = lattice(art, radius)
        let r = p * 0.38, lit = Int((level * Double(n)).rounded()), digits = layout(text)
        for d in cells where d.yb < lit {
            let delay = hash(Double(d.c)) * 0.25 + Double(d.yb) * 0.025
            let a = style.strength * 0.6 * ease((t - delay) / 0.15)
            if d.yb == lit - 1 { dot(&ctx, d.x, d.y, r, .white, a * 0.9) } else { dot(&ctx, d.x, d.y, r, color, a) }
        }
        number(&ctx, art, p, cells, digits, plate: 0.2 + style.backdrop * 0.5)
    }

    private func readout(_ ctx: inout GraphicsContext, _ art: CGRect, _ radius: CGFloat) {
        let (p, cells) = lattice(art, radius)
        let r = p * 0.38
        var shown = text
        if t < 0.55 {  // digits flicker through random numbers before settling
            let frame = Double(Int(t * 18))
            shown = String(text.enumerated().map { i, ch in
                ch == "%" ? ch : Character(String(Int(hash(frame, Double(i)) * 10)))
            })
        }
        let digits = layout(shown)
        let top = digits.r0 - 1, bar = digits.r0 + digits.h + 1
        let panel = CGRect(x: art.minX + p * 0.4, y: art.minY + CGFloat(top) * p,
                           width: art.width - p * 0.8, height: CGFloat(bar - top + 1) * p)
        ctx.fill(Path(roundedRect: panel, cornerRadius: p * 1.2, style: .continuous),
                 with: .color(Self.ink.opacity(0.5 + style.backdrop * 0.45)))
        let barCols = cells.filter { $0.r == bar }.map(\.c)
        let firstCol = barCols.min() ?? 0
        let litCount = Int((level * Double(barCols.count) * ease((t - 0.2) / 0.6)).rounded())
        for d in cells where d.r >= top && d.r <= bar {
            if d.r == bar {
                let on = d.c - firstCol < litCount
                dot(&ctx, d.x, d.y, r * 0.8, on ? color : .white, on ? style.strength : 0.12)
            } else if digits.has(d.c, d.r) {
                dot(&ctx, d.x, d.y, r * 1.05, color, max(style.strength, 0.35))
            } else {
                dot(&ctx, d.x, d.y, r * 0.8, .white, 0.1)
            }
        }
    }

    private func ring(_ ctx: inout GraphicsContext, _ art: CGRect, _ radius: CGFloat) {
        let inset = art.width * 0.045
        let path = perimeter(art.insetBy(dx: inset, dy: inset), radius: max(0, radius - inset))
        let count = n >= 25 ? 44 : 32
        let r = art.width * (n >= 25 ? 0.022 : 0.03)
        backdrop(&ctx, art, radius, style.backdrop * 0.5)
        let lit = level * Double(count) * ease(t / 0.9)
        for (k, point) in sample(path, count: count).enumerated() {
            let on = Double(k) < lit
            dot(&ctx, point.x, point.y, r, on ? color : .white, on ? style.strength : 0.16)
        }
        let (p, cells) = lattice(art, radius)
        number(&ctx, art, p, cells, layout(text), plate: 0)
    }

    private func wave(_ ctx: inout GraphicsContext, _ art: CGRect, _ radius: CGFloat) {
        let (p, cells) = lattice(art, radius)
        let r = p * 0.48, digits = layout(text)
        backdrop(&ctx, art, radius, style.backdrop * 0.4)
        let surface = level * Double(n) * ease(t / 0.9)
        for d in cells where !digits.has(d.c, d.r) {
            let depth = surface - (Double(d.yb) + 0.5)
            if depth > 0 {
                let k = 0.45 + 0.55 * clamp(depth / (Double(n) * 0.3))
                dot(&ctx, d.x, d.y, r * k, color, style.strength * (0.55 + 0.45 * k))
            } else {
                dot(&ctx, d.x, d.y, r * 0.18 * (1 + clamp(1 + depth / 2)), .white, 0.25)
            }
        }
        number(&ctx, art, p, cells, digits, plate: 0.35)
    }

    private func orb(_ ctx: inout GraphicsContext, _ art: CGRect, _ radius: CGFloat) {
        let (p, cells) = lattice(art, radius)
        let r = p * 0.4, digits = layout(text)
        let center = Double(n - 1) / 2, maxDist = Double(n) * 0.5, lit = level * Double(n)
        backdrop(&ctx, art, radius, style.backdrop * 0.45)
        for d in cells where !digits.has(d.c, d.r) {
            let dist = hypot(Double(d.c) - center, Double(d.r) - center)
            guard dist <= maxDist else { continue }
            let appear = ease((t - dist * 0.045) / 0.18)
            let on = Double(d.yb) < lit
            let a = on ? style.strength * (1 - 0.55 * dist / maxDist) : 0.1
            dot(&ctx, d.x, d.y, on ? r : r * 0.7, on ? color : .white, a * appear)
        }
        number(&ctx, art, p, cells, digits, plate: 0)
    }

    // MARK: Parts

    private static let ink = Color(red: 0.03, green: 0.03, blue: 0.05)

    /// The grid's dot centres that fall inside the icon's rounded square.
    private func lattice(_ art: CGRect, _ radius: CGFloat) -> (CGFloat, [Cell]) {
        let p = art.width / CGFloat(n)
        var cells: [Cell] = []
        for r in 0..<n {
            for c in 0..<n {
                let x = art.minX + (CGFloat(c) + 0.5) * p, y = art.minY + (CGFloat(r) + 0.5) * p
                if inside(art, radius, x, y, margin: p * 0.3) {
                    cells.append(Cell(c: c, r: r, x: x, y: y, yb: n - 1 - r))
                }
            }
        }
        return (p, cells)
    }

    private func inside(_ art: CGRect, _ radius: CGFloat, _ x: CGFloat, _ y: CGFloat, margin m: CGFloat) -> Bool {
        let box = art.insetBy(dx: m, dy: m), r = max(0, radius - m)
        guard box.contains(CGPoint(x: x, y: y)) else { return false }
        let cx = min(max(x, box.minX + r), box.maxX - r), cy = min(max(y, box.minY + r), box.maxY - r)
        return (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r
    }

    /// Where the number's dots go, centred on the grid. Uses the widest dot font (5, 4 or 3
    /// dots wide, all 7 tall) whose number plus its plate stays inside the middle 80% of the
    /// icon, so "100" never runs off the edge. Glyphs can differ in width (the "." is one dot).
    private func layout(_ string: String) -> Digits {
        var digits = Digits()
        let chars = string.filter { Self.font5[$0] != nil }
        func width(_ font: [Character: [String]]) -> Int {
            chars.reduce(0) { $0 + (font[$1]?.first?.count ?? 0) + 1 } - 1
        }
        let font = [Self.font5, Self.font4, Self.font3].first { font in
            Double(width(font) + 2) <= Double(n) * 0.8
        } ?? Self.font3
        var points: [(Int, Int)] = []
        var x = 0
        for ch in chars {
            guard let glyph = font[ch] else { continue }
            for (y, row) in glyph.enumerated() {
                for (i, bit) in row.enumerated() where bit == "1" { points.append((x + i, y)) }
            }
            x += (glyph.first?.count ?? 0) + 1
        }
        digits.w = max(0, x - 1)
        digits.c0 = (n - digits.w) / 2
        digits.r0 = (n - digits.h) / 2
        digits.cells = Set(points.map { ($0.0 + digits.c0) * 1000 + ($0.1 + digits.r0) })
        return digits
    }

    /// The number: a dark plate, then bright white dots that flicker on during the intro.
    private func number(_ ctx: inout GraphicsContext, _ art: CGRect, _ p: CGFloat, _ cells: [Cell],
                        _ digits: Digits, plate: Double) {
        let alpha = max(plate, 0.4 + style.backdrop * 0.45) * ease(t / 0.25)
        let rect = CGRect(x: art.minX + CGFloat(digits.c0 - 1) * p, y: art.minY + CGFloat(digits.r0 - 1) * p,
                          width: CGFloat(digits.w + 2) * p, height: CGFloat(digits.h + 2) * p)
        ctx.fill(Path(roundedRect: rect, cornerRadius: p * 0.9, style: .continuous), with: .color(Self.ink.opacity(alpha)))
        for d in cells where digits.has(d.c, d.r) {
            let shown = ease((t - 0.25 - hash(Double(d.c), Double(d.r)) * 0.35) / 0.12)
            dot(&ctx, d.x, d.y, p * 0.36 * 1.08, .white, shown)
        }
    }

    private func backdrop(_ ctx: inout GraphicsContext, _ art: CGRect, _ radius: CGFloat, _ alpha: Double) {
        guard alpha > 0 else { return }
        // The whole icon square; the view's icon mask gives it the artwork's exact shape.
        ctx.fill(Path(art.insetBy(dx: -art.width / 8, dy: -art.height / 8)), with: .color(Self.ink.opacity(alpha)))
    }

    private func dot(_ ctx: inout GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Color, _ alpha: Double) {
        guard alpha > 0.003, r > 0 else { return }
        let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
        let path = style.shape == .square
            ? Path(roundedRect: rect, cornerRadius: r * 0.35, style: .continuous)
            : Path(ellipseIn: rect)
        ctx.fill(path, with: .color(color.opacity(min(1, alpha))))
    }

    /// The rounded square's outline as a dense polyline, from top centre, clockwise.
    private func perimeter(_ box: CGRect, radius r: CGFloat) -> [CGPoint] {
        var pts: [CGPoint] = []
        func line(_ a: CGPoint, _ b: CGPoint) {
            for i in 0...40 { let f = CGFloat(i) / 40; pts.append(CGPoint(x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f)) }
        }
        func arc(_ cx: CGFloat, _ cy: CGFloat, from start: Double) {
            for i in 0...20 {
                let a = start + Double(i) / 20 * .pi / 2
                pts.append(CGPoint(x: cx + CGFloat(cos(a)) * r, y: cy + CGFloat(sin(a)) * r))
            }
        }
        let (x0, y0, x1, y1) = (box.minX, box.minY, box.maxX, box.maxY)
        line(CGPoint(x: box.midX, y: y0), CGPoint(x: x1 - r, y: y0))
        arc(x1 - r, y0 + r, from: -.pi / 2)
        line(CGPoint(x: x1, y: y0 + r), CGPoint(x: x1, y: y1 - r))
        arc(x1 - r, y1 - r, from: 0)
        line(CGPoint(x: x1 - r, y: y1), CGPoint(x: x0 + r, y: y1))
        arc(x0 + r, y1 - r, from: .pi / 2)
        line(CGPoint(x: x0, y: y1 - r), CGPoint(x: x0, y: y0 + r))
        arc(x0 + r, y0 + r, from: .pi)
        line(CGPoint(x: x0 + r, y: y0), CGPoint(x: box.midX, y: y0))
        return pts
    }

    /// `count` points evenly spaced along a polyline.
    private func sample(_ pts: [CGPoint], count: Int) -> [CGPoint] {
        guard pts.count > 1 else { return [] }
        var lengths: [CGFloat] = [0]
        for i in 1..<pts.count { lengths.append(lengths[i - 1] + hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y)) }
        let total = lengths.last ?? 0
        var out: [CGPoint] = [], j = 0
        for k in 0..<count {
            let want = CGFloat(k) / CGFloat(count) * total
            while j < pts.count - 2 && lengths[j + 1] < want { j += 1 }
            let span = lengths[j + 1] - lengths[j]
            let f = span > 0 ? (want - lengths[j]) / span : 0
            out.append(CGPoint(x: pts[j].x + (pts[j + 1].x - pts[j].x) * f, y: pts[j].y + (pts[j + 1].y - pts[j].y) * f))
        }
        return out
    }

    private func ease(_ x: Double) -> Double { x <= 0 ? 0 : x >= 1 ? 1 : 1 - pow(1 - x, 3) }
    private func clamp(_ x: Double) -> Double { max(0, min(1, x)) }
    private func hash(_ a: Double, _ b: Double = 0) -> Double {
        let x = sin(a * 127.1 + b * 311.7) * 43758.5453
        return x - x.rounded(.down)
    }

    private static let font5: [Character: [String]] = [
        "0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
        "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
        "2": ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
        "3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
        "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
        "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
        "6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
        "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
        "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
        "9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
        "%": ["11001", "11010", "00010", "00100", "01000", "01011", "10011"],
        ".": ["0", "0", "0", "0", "0", "0", "1"],
        "k": ["10000", "10000", "10010", "10100", "11000", "10100", "10010"],
        "m": ["00000", "00000", "11010", "10101", "10101", "10001", "10001"],
    ]
    private static let font4: [Character: [String]] = [
        "0": ["0110", "1001", "1001", "1001", "1001", "1001", "0110"],
        "1": ["0010", "0110", "0010", "0010", "0010", "0010", "0111"],
        "2": ["0110", "1001", "0001", "0010", "0100", "1000", "1111"],
        "3": ["1110", "0001", "0001", "0110", "0001", "0001", "1110"],
        "4": ["0010", "0110", "1010", "1010", "1111", "0010", "0010"],
        "5": ["1111", "1000", "1110", "0001", "0001", "1001", "0110"],
        "6": ["0110", "1000", "1000", "1110", "1001", "1001", "0110"],
        "7": ["1111", "0001", "0010", "0010", "0100", "0100", "0100"],
        "8": ["0110", "1001", "1001", "0110", "1001", "1001", "0110"],
        "9": ["0110", "1001", "1001", "0111", "0001", "0001", "0110"],
        "%": ["1001", "1001", "0010", "0110", "0100", "1001", "1001"],
        ".": ["0", "0", "0", "0", "0", "0", "1"],
        "k": ["1000", "1000", "1001", "1010", "1100", "1010", "1001"],
        "m": ["0000", "0000", "1010", "1111", "1001", "1001", "1001"],
    ]
    private static let font3: [Character: [String]] = [
        "0": ["111", "101", "101", "101", "101", "101", "111"],
        "1": ["010", "110", "010", "010", "010", "010", "111"],
        "2": ["111", "001", "001", "111", "100", "100", "111"],
        "3": ["111", "001", "001", "111", "001", "001", "111"],
        "4": ["101", "101", "101", "111", "001", "001", "001"],
        "5": ["111", "100", "100", "111", "001", "001", "111"],
        "6": ["111", "100", "100", "111", "101", "101", "111"],
        "7": ["111", "001", "001", "010", "010", "010", "010"],
        "8": ["111", "101", "101", "111", "101", "101", "111"],
        "9": ["111", "101", "101", "111", "001", "001", "111"],
        "%": ["101", "001", "010", "010", "010", "100", "101"],
        ".": ["0", "0", "0", "0", "0", "0", "1"],
        "k": ["100", "100", "101", "110", "110", "101", "101"],
        "m": ["000", "000", "110", "111", "101", "101", "101"],
    ]
}

/// A light version of an app icon's main colour, for the "Icon tint" dot colour.
@MainActor
enum IconTint {
    private static var cache: [String: Color] = [:]

    static func color(bundleID: String) -> Color {
        if let cached = cache[bundleID] { return cached }
        var result = Color(red: 0.75, green: 0.87, blue: 1)
        let side = 24
        if let image = IconImages.icon(bundleID: bundleID),
           let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8,
                                      samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            image.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
            NSGraphicsContext.restoreGraphicsState()
            var red = 0.0, green = 0.0, blue = 0.0, total = 0.0
            for x in 0..<side {
                for y in 0..<side {
                    guard let c = rep.colorAt(x: x, y: y), c.alphaComponent > 0.5 else { continue }
                    let r = Double(c.redComponent), g = Double(c.greenComponent), b = Double(c.blueComponent)
                    // Colourful pixels count most, so a white glyph doesn't wash the tint out.
                    let weight = 0.03 + (max(r, g, b) - min(r, g, b))
                    red += r * weight; green += g * weight; blue += b * weight; total += weight
                }
            }
            if total > 0 {
                red /= total; green /= total; blue /= total
                let top = max(red, green, blue, 0.01)
                // Full brightness, then a little white so it glows on dark glass.
                func lift(_ v: Double) -> Double { min(1, v / top) * 0.7 + 0.3 }
                result = Color(red: lift(red), green: lift(green), blue: lift(blue))
            }
        }
        cache[bundleID] = result
        return result
    }
}
