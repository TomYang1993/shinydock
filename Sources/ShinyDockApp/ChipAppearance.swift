import AppKit
import ShinyDockCore
import SwiftUI

/// Resolved colors for one icon's chip.
struct ChipAppearance: Equatable {
    var text: Color
    var halo: Color?
    var scrim: Color?
    var scrimOpacity: Double

    static let fallback = ChipAppearance(text: .white, halo: .black, scrim: .black, scrimOpacity: 0.35)

    /// Auto rules, from the average color of the icon's lower part (where the chip sits):
    /// light icon (Grok, Notion) -> black text, white halo, faint white fade behind;
    /// dark or saturated icon (Claude orange, Xcode blue) -> white text, dark halo, faint dark fade.
    /// Per-app `styles` in config.json override any part.
    @MainActor
    static func resolve(bundleID: String, style: ChipStyle?) -> ChipAppearance {
        let luminance = IconPalette.lowerLuminance(bundleID: bundleID) ?? 0.3
        let lightIcon = luminance > 0.6
        var result = ChipAppearance(
            text: lightIcon ? .black : .white,
            halo: lightIcon ? .white : .black,
            scrim: lightIcon ? .white : .black,
            scrimOpacity: 0.35)

        if let text = style?.text, text != "auto", let color = Self.color(text) {
            result.text = color
            // Halo and scrim follow the opposite of the chosen text color.
            let darkText = Self.isDark(text)
            result.halo = darkText ? .white : .black
            result.scrim = darkText ? .white : .black
        }
        if let scrim = style?.scrim, scrim != "auto" {
            result.scrim = scrim == "none" ? nil : Self.color(scrim)
        }
        if let opacity = style?.scrimOpacity { result.scrimOpacity = min(max(opacity, 0), 1) }
        if style?.halo == false { result.halo = nil }
        return result
    }

    private static func color(_ value: String) -> Color? {
        switch value.lowercased() {
        case "black": return .black
        case "white": return .white
        default:
            guard let rgb = hexRGB(value) else { return nil }
            return Color(red: rgb.r, green: rgb.g, blue: rgb.b)
        }
    }

    private static func isDark(_ value: String) -> Bool {
        if value.lowercased() == "black" { return true }
        if value.lowercased() == "white" { return false }
        guard let rgb = hexRGB(value) else { return false }
        return 0.2126 * rgb.r + 0.7152 * rgb.g + 0.0722 * rgb.b < 0.5
    }

    private static func hexRGB(_ value: String) -> (r: Double, g: Double, b: Double)? {
        let hex = value.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard hex.count == 6, let n = UInt32(hex, radix: 16) else { return nil }
        return (Double((n >> 16) & 0xFF) / 255, Double((n >> 8) & 0xFF) / 255, Double(n & 0xFF) / 255)
    }
}

/// Samples an app's icon once (cached) to learn how light its lower part is.
@MainActor
enum IconPalette {
    private static var cache: [String: Double] = [:]

    static func lowerLuminance(bundleID: String) -> Double? {
        if let cached = cache[bundleID] { return cached }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        let size = 32
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
              let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        icon.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
        NSGraphicsContext.restoreGraphicsState()

        // Bitmap rows run top to bottom: sample the band where the chip sits (lower ~30%).
        var total = 0.0
        var count = 0.0
        for y in Int(Double(size) * 0.62)..<Int(Double(size) * 0.92) {
            for x in 3..<(size - 3) {
                guard let c = rep.colorAt(x: x, y: y), c.alphaComponent > 0.5 else { continue }
                total += 0.2126 * c.redComponent + 0.7152 * c.greenComponent + 0.0722 * c.blueComponent
                count += 1
            }
        }
        guard count > 0 else { return nil }
        let luminance = total / count
        cache[bundleID] = luminance
        return luminance
    }
}
