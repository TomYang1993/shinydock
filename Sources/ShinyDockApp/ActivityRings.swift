import ShinyDockCore
import SwiftUI

/// Hover look for CPU & memory: two thin concentric rings centered on the icon, Apple Watch
/// style, over a small dark glass disc so they read on any artwork. Outer ring = CPU (share
/// of one core, capped at 100%), inner ring = memory (share of this Mac's RAM). The only
/// text is the CPU percent in the middle.
struct ActivityRings: View {
    let cpuPercent: Double
    let memoryBytes: Double

    static let cpuColor = Color(red: 0.25, green: 0.82, blue: 1.0)
    static let memoryColor = Color(red: 0.72, green: 0.47, blue: 1.0)

    private var cpuFraction: Double { min(max(cpuPercent / 100, 0), 1) }
    private var memoryFraction: Double {
        min(max(memoryBytes / Double(ProcessInfo.processInfo.physicalMemory), 0), 1)
    }

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let disc = side * 0.62
            let stroke = max(2.5, side * 0.06)
            ZStack {
                Circle().fill(.black.opacity(0.45)).frame(width: disc, height: disc)
                    .overlay(Circle().strokeBorder(.white.opacity(0.12), lineWidth: 0.5))
                ring(cpuFraction, color: Self.cpuColor, diameter: disc - stroke * 1.2, stroke: stroke)
                ring(memoryFraction, color: Self.memoryColor, diameter: disc - stroke * 3.6, stroke: stroke)
                Text("\(Int(cpuPercent.rounded()))")
                    .font(.system(size: side * 0.17, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.5)
                    .frame(width: disc - stroke * 6)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .shadow(color: .black.opacity(0.35), radius: 3)
        }
        .animation(.easeInOut(duration: 0.35), value: cpuFraction)
        .animation(.easeInOut(duration: 0.35), value: memoryFraction)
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

    /// CPU and memory from a process.usage snapshot, if present.
    static func values(from metrics: [Metric]) -> (cpu: Double, memory: Double)? {
        var cpu: Double?, memory: Double?
        for metric in metrics {
            guard case .quantity(let label, let value, let unit) = metric else { continue }
            if label == "CPU" { cpu = value }
            if label == "Memory" { memory = value * (unit == "GB" ? 1_073_741_824 : 1_048_576) }
        }
        guard cpu != nil || memory != nil else { return nil }
        return (cpu ?? 0, memory ?? 0)
    }
}
