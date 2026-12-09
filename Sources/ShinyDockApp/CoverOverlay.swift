import AppKit
import SwiftUI

/// "Image cover": a picture (an avatar of the AI model, or anything the person likes) lies over
/// the icon like a cover, and the more of the usage is spent, the more of the picture shows. It
/// rises from the bottom like the glass fill, clipped to the icon's own shape, with the same
/// number on a small dark plate so it reads over any picture. Red plate at 20% left or less.
struct CoverOverlay: View {
    /// How much of the picture shows, 0...1: the part of the usage that's spent.
    let reveal: Double
    /// The number on the plate (same as the other looks: % left, or DeepSeek's money).
    let label: String
    let low: Bool
    /// Replaces the dark plate (DeepSeek's spend near its limit: orange).
    var accent: Color? = nil
    let bundleID: String
    let style: OverlayStyle

    @State private var shown: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let art = CGRect(origin: .zero, size: size).insetBy(dx: size.width * 0.1, dy: size.height * 0.1)
            let height = art.height * shown + (size.height - art.maxY)
            ZStack(alignment: .topLeading) {
                ZStack(alignment: .bottom) {
                    CoverImageView(image: CoverImages.image(for: style.cover, bundleID: bundleID), art: art, size: size)
                        .mask {
                            // A soft top edge, so the picture rises like a curtain, not a cut.
                            let edge = min(art.height * 0.06, height)
                            VStack(spacing: 0) {
                                Spacer(minLength: 0)
                                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                                    .frame(height: edge)
                                Color.black.frame(height: max(0, height - edge))
                            }
                        }
                    // A thin bright line along the top edge, like the glass fill's.
                    LinearGradient(colors: [.white.opacity(0), .white.opacity(0.9), .white.opacity(0)],
                                   startPoint: .leading, endPoint: .trailing)
                        .frame(height: 1.5)
                        .offset(y: -height + 1)
                        .opacity(shown > 0.01 && shown < 0.99 ? 1 : 0)
                }
                .frame(width: size.width, height: size.height, alignment: .bottom)
                .mask { IconMask(bundleID: bundleID) }

                Text(label)
                    .font(.system(size: art.width * 0.24, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, art.width * 0.07)
                    .padding(.vertical, art.width * 0.005)
                    .background {
                        Capsule().fill(plate)
                            .overlay(Capsule().strokeBorder(.white.opacity(low ? 1 : 0.35),
                                                            lineWidth: max(1, art.width * (low ? 0.025 : 0.012))))
                            .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
                    }
                    .frame(width: art.width * 0.98)
                    .position(x: art.midX, y: art.maxY - art.height * 0.16)
            }
        }
        .onAppear {
            if style.motion == .intro && !reduceMotion {
                shown = 0
                withAnimation(.easeOut(duration: 0.9)) { shown = clamped }
            } else {
                shown = clamped
            }
        }
        .onChange(of: reveal) { _, _ in
            withAnimation(.easeInOut(duration: 0.35)) { shown = clamped }
        }
    }

    private var clamped: Double { max(0, min(1, reveal)) }

    private var plate: Color {
        if low { return Color(red: 1, green: 0.23, blue: 0.19) }
        if let accent { return accent.opacity(0.92) }
        return Color.black.opacity(0.62)
    }
}

/// The picture, scaled to fill the icon's artwork square (clipped to it). Tall pictures keep their top (that's
/// where faces usually are); wide ones stay centred.
private struct CoverImageView: View {
    let image: NSImage?
    let art: CGRect
    let size: CGSize

    var body: some View {
        if let image, image.size.width > 0, image.size.height > 0 {
            let scale = max(art.width / image.size.width, art.height / image.size.height)
            let w = image.size.width * scale, h = image.size.height * scale
            // Exactly the artwork square, so a square picture shows whole, edge to edge.
            Image(nsImage: image)
                .resizable()
                .interpolation(.high)
                .frame(width: w, height: h)
                .position(x: art.midX, y: art.midY + (h > w ? (h - art.height) * 0.3 : 0))
                .frame(width: size.width, height: size.height)
                .mask {
                    Rectangle().frame(width: art.width, height: art.height).position(x: art.midX, y: art.midY)
                }
        } else {
            LinearGradient(colors: [Color(red: 0.36, green: 0.42, blue: 0.95), Color(red: 0.62, green: 0.38, blue: 0.95)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

/// Where cover pictures come from: the default bundled with SmartDock for each AI tool, or a copy of the person's
/// own picture in Application Support (so moving or deleting the original doesn't matter).
@MainActor
enum CoverImages {
    private static var cache: [String: NSImage] = [:]

    /// The picture for a saved cover file name; nil or missing falls back to this app's default.
    static func image(for name: String?, bundleID: String) -> NSImage? {
        if let name, !name.isEmpty, let image = load(folder.appendingPathComponent(name)) { return image }
        return defaultImage(bundleID: bundleID)
    }

    /// The picture that comes with SmartDock for this AI tool (Resources/Covers/<name>.png or
    /// .jpg); tools without one get SmartDock's own icon.
    static func defaultImage(bundleID: String) -> NSImage? {
        if let name = defaultName(bundleID: bundleID) {
            for ext in ["png", "jpg", "jpeg"] {
                if let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Covers"),
                   let image = load(url) { return image }
            }
        }
        return smartDockArtwork
    }

    /// SmartDock's own icon without the empty margin around it (Apple's icon grid keeps the
    /// artwork in the middle 824 of 1024 points), so it fills the icon like the pictures do.
    private static var smartDockArtwork: NSImage? {
        if let cached = cache["smartdock-artwork"] { return cached }
        guard let icon = NSApp.applicationIconImage else { return nil }
        let side: CGFloat = 1024
        let inset = side * 100 / 1024
        let artwork = NSImage(size: NSSize(width: side - inset * 2, height: side - inset * 2), flipped: false) { rect in
            icon.draw(in: NSRect(x: -inset, y: -inset, width: side, height: side),
                      from: .zero, operation: .copy, fraction: 1)
            return true
        }
        cache["smartdock-artwork"] = artwork
        return artwork
    }

    /// Which bundled default an app uses, by its bundle ID.
    static func defaultName(bundleID: String) -> String? {
        let id = bundleID.lowercased()
        if id.contains("anthropic") || id.contains("claude") { return "claude" }
        if id == "com.openai.chat" || id == "com.openai.codex" || id.contains("chatgpt") { return "chatgpt" }
        if id.contains("antigravity") { return "antigravity" }
        if id.contains("deepseek") { return "deepseek" }
        if id.contains("grok") || id == "com.anysphere.sand" { return "grok" }
        return nil
    }

    static var folder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let app = Bundle.main.bundleIdentifier ?? "SmartDock"
        return base.appendingPathComponent(app, isDirectory: true).appendingPathComponent("Covers", isDirectory: true)
    }

    /// Copies the chosen picture in, shrunk to at most 1024 px on its long side, and returns the
    /// new file's name. The previous custom picture for this app (if any) is removed.
    static func importImage(from url: URL, bundleID: String, replacing old: String?) -> String? {
        guard let source = NSImage(contentsOf: url), source.size.width > 0, source.size.height > 0 else { return nil }
        let longest = max(source.size.width, source.size.height)
        let scale = min(1, 1024 / longest)
        let target = NSSize(width: (source.size.width * scale).rounded(), height: (source.size.height * scale).rounded())
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(target.width), pixelsHigh: Int(target.height),
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        rep.size = target
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSGraphicsContext.current?.imageInterpolation = .high
        source.draw(in: NSRect(origin: .zero, size: target), from: .zero, operation: .copy, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()
        guard let data = rep.representation(using: .png, properties: [:]) else { return nil }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let safe = bundleID.replacingOccurrences(of: "/", with: "_")
            let name = "\(safe)-\(UUID().uuidString.prefix(8)).png"
            try data.write(to: folder.appendingPathComponent(name), options: .atomic)
            remove(old)
            return name
        } catch {
            return nil
        }
    }

    /// Deletes a custom picture SmartDock copied in earlier.
    static func remove(_ name: String?) {
        guard let name, !name.isEmpty, !name.contains("/") else { return }
        let url = folder.appendingPathComponent(name)
        cache[url.path] = nil
        try? FileManager.default.removeItem(at: url)
    }

    private static func load(_ url: URL) -> NSImage? {
        if let cached = cache[url.path] { return cached }
        guard let image = NSImage(contentsOf: url) else { return nil }
        cache[url.path] = image
        return image
    }
}
