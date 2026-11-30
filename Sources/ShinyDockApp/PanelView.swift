import ShinyDockCore
import ShinyDockProviders
import SwiftUI

struct PanelView: View {
    @ObservedObject var store: SnapshotStore
    let refresh: (String) -> Void

    private var providerIDs: [String] {
        Array(Set(store.snapshots.keys).union(store.errors.keys)).sorted()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ShinyDock").font(.headline)

            if !DockAccessibility.isTrusted {
                Label("Grant Accessibility to draw on Dock icons and read native badges.",
                      systemImage: "hand.raised")
                    .font(.caption).foregroundStyle(.orange)
            }

            ForEach(providerIDs, id: \.self) { id in
                ProviderRow(id: id, snapshot: store.snapshots[id], error: store.errors[id], refresh: refresh)
            }

            let badges = DockAccessibility.items().filter { $0.badge != nil }
            if !badges.isEmpty {
                Divider()
                Text("Native badges").font(.subheadline)
                ForEach(badges, id: \.self) { item in
                    HStack { Text(item.title); Spacer(); Text(item.badge ?? "").monospacedDigit() }
                }
            }

            Divider()
            Button("Quit") { NSApplication.shared.terminate(nil) }
        }
        .padding(14)
        .frame(width: 320)
    }
}

private struct ProviderRow: View {
    let id: String
    let snapshot: Snapshot?
    let error: String?
    let refresh: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(id).font(.subheadline.weight(.semibold))
                if snapshot?.reliability == .unofficial {
                    Text("unofficial").font(.caption2).padding(.horizontal, 4)
                        .background(.yellow.opacity(0.25), in: Capsule())
                }
                Spacer()
                Button { refresh(id) } label: { Image(systemName: "arrow.clockwise") }
                    .buttonStyle(.borderless)
            }
            if let snapshot {
                ForEach(Array(snapshot.metrics.enumerated()), id: \.offset) { _, metric in
                    MetricLine(metric: metric)
                }
                Text("Updated \(snapshot.fetchedAt.formatted(.relative(presentation: .named)))")
                    .font(.caption2).foregroundStyle(.secondary)
            }
            if let error {
                Text(error).font(.caption).foregroundStyle(snapshot == nil ? .red : .orange)
            }
        }
    }
}

struct MetricLine: View {
    let metric: Metric

    var body: some View {
        switch metric {
        case .gauge(let label, let fraction, let resetsAt):
            HStack {
                Text(label).frame(width: 44, alignment: .leading)
                ProgressView(value: fraction).tint(fraction >= 0.9 ? .red : fraction >= 0.75 ? .orange : .accentColor)
                Text("\(Int((fraction * 100).rounded()))%").monospacedDigit().frame(width: 40, alignment: .trailing)
            }
            .font(.caption)
            .help(resetsAt.map { "Resets \($0.formatted(.relative(presentation: .named)))" } ?? "")
        case .quantity(let label, let value, let unit):
            Text("\(label): \(value, specifier: "%.2f") \(unit)").font(.caption)
        case .text(let label, let value):
            Text("\(label): \(value)").font(.caption)
        case .badge(let value):
            Text("Badge: \(value)").font(.caption)
        case .status(let status, let message):
            Label(message, systemImage: status == .ok ? "checkmark.circle" : "exclamationmark.circle")
                .font(.caption)
                .foregroundStyle(status >= .warning ? .orange : .primary)
        }
    }
}
