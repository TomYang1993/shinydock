import CoreGraphics
import Foundation

/// Decides when the Dock is "static" so overlay chips may show.
///
/// Chips are only for a resting Dock. Any of these counts as change and hides them:
/// an icon added, removed or dragged to a new slot, the Dock resizing or moving,
/// magnification (icons of different widths), or the Dock auto-hiding (no items).
/// After the geometry has been unchanged for `ticksToSettle` polls, the Dock is settled.
/// A badge count changing is not a geometry change and does not hide chips.
///
/// Some movement never shows up in the geometry: an icon bouncing while its app launches
/// is drawn by the Dock only, its Accessibility frame stays put. For those the caller passes
/// `hold: true`, which counts as change, so chips come back only after the hold ends and the
/// geometry has then been still for `ticksToSettle` more polls.
public struct DockSettleTracker {
    public enum Phase: Equatable, Sendable { case settled, changing }

    public private(set) var phase: Phase = .changing
    public let ticksToSettle: Int
    private var lastGeometry: [String] = []
    private var stableTicks = 0

    public init(ticksToSettle: Int = 2) {
        self.ticksToSettle = ticksToSettle
    }

    /// Geometry fingerprint used to detect any rearrangement between two reads.
    public static func geometry(of items: [DockItem]) -> [String] {
        items.map { "\($0.url?.path ?? $0.title)|\($0.frame.debugDescription)" }
    }

    @discardableResult
    public mutating func update(_ items: [DockItem], hold: Bool = false) -> Phase {
        let geometry = Self.geometry(of: items)
        let widths = items.map(\.frame.width)
        let magnifying = (widths.max() ?? 0) > (widths.min() ?? 0) * 1.08

        if !hold, !items.isEmpty, !magnifying, geometry == lastGeometry {
            stableTicks += 1
        } else {
            stableTicks = 0
        }
        // After a hold, the next read counts as first sight: the Dock often shifts icons
        // right as a launch finishes, so we want two fresh equal reads.
        lastGeometry = hold ? [] : geometry
        phase = stableTicks >= ticksToSettle ? .settled : .changing
        return phase
    }
}
