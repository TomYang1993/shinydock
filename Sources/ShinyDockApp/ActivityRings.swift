import ShinyDockCore
import SwiftUI

/// Hover look for CPU & memory: thin concentric rings centered on the icon, Apple Watch style,
/// over a small dark glass disc so they read on any artwork. Outer ring = CPU (share of the
/// whole Mac, 0–100%), inner ring = memory (share of this Mac's RAM). Only the metrics the
/// person chose for this app are drawn; with one, it gets the outer ring on its own.
///
/// One number in the middle: whichever is higher in absolute percent, in that ring's colour,
/// so the colour says which one it is. With only one metric chosen, that metric's number.
struct ActivityRings: View {
    let cpuPercent: Double?
    let memoryBytes: Double?

    static let cpuColor = Color(red: 0.25, green: 0.82, blue: 1.0)
    static let memoryColor = Color(red: 0.72, green: 0.47, blue: 1.0)

    private var cpuFraction: Double? { cpuPercent.map { min(max($0 / 100, 0), 1) } }
    private var memoryFraction: Double? {
        memoryBytes.map { min(max($0 / Double(ProcessInfo.processInfo.physicalMemory), 0), 1) }
    }

    /// The headline percent and its colour.
    var headline: (percent: Double, color: Color) {
        let memoryPercent = memoryFraction.map { $0 * 100 }
        switch (cpuPercent, memoryPercent) {
        case let (cpu?, memory?): return cpu >= memory ? (cpu, Self.cpuColor) : (memory, Self.memoryColor)
        case let (cpu?, nil): return (cpu, Self.cpuColor)
        case let (nil, memory?): return (memory, Self.memoryColor)
        default: return (0, .white)
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let disc = side * 0.62
            let stroke = max(2.5, side * 0.06)
            let headline = headline
            ZStack {
                Circle().fill(.black.opacity(0.45)).frame(width: disc, height: disc)
                    .overlay(Circle().strokeBorder(.white.opacity(0.12), lineWidth: 0.5))
                if let cpuFraction {
                    ring(cpuFraction, color: Self.cpuColor, diameter: disc - stroke * 1.2, stroke: stroke)
                }
                if let memoryFraction {
                    // Inner ring when both are shown; the outer ring when memory is alone.
                    ring(memoryFraction, color: Self.memoryColor,
                         diameter: disc - stroke * (cpuFraction == nil ? 1.2 : 3.6), stroke: stroke)
                }
                Text(Self.number(headline.percent))
                    .font(.system(size: side * 0.17, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(headline.color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(width: disc - stroke * 6)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .shadow(color: .black.opacity(0.35), radius: 3)
        }
        .animation(.easeInOut(duration: 0.35), value: cpuFraction)
        .animation(.easeInOut(duration: 0.35), value: memoryFraction)
    }

    /// The centre number: a whole percent, 0–100, so it always fits on one line.
    static func number(_ percent: Double) -> String {
        guard percent.isFinite else { return "0" }
        return "\(Int(min(max(percent, 0), 100).rounded()))"
    }

    private func ring(_ fraction: Double, color: Color, diameter: CGFloat, stroke: CGFloat) -> some View {
        ZStack {
            Circle().stroke(color.opacity(0.22), lineWidth: stroke)
            Circle()
                .trim(from: 0, to: max(0.015, fraction))
                .stroke(color, style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: diameter, height: diameter)
    }

    /// CPU and memory from a process.usage snapshot; each is nil when hidden for this app.
    static func values(from metrics: [Metric]) -> (cpu: Double?, memory: Double?)? {
        var cpu: Double?, memory: Double?
        for metric in metrics {
            guard case .quantity(let label, let value, let unit) = metric else { continue }
            if label == "CPU" { cpu = value }
            if label == "Memory" { memory = value * (unit == "GB" ? 1_073_741_824 : 1_048_576) }
        }
        guard cpu != nil || memory != nil else { return nil }
        return (cpu, memory)
    }
}
