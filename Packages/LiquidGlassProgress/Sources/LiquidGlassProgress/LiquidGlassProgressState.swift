import Foundation

/// What a ``LiquidGlassProgressBar`` is showing.
///
/// Both states render on the same glass capsule; only the filament and the glow
/// under the glass change. Moving between states always animates from what is on
/// screen, so a new state can arrive at any moment, including mid-transition.
public enum LiquidGlassProgressState: Equatable, Sendable {
    /// Nothing in flight. The glass is at rest with no light in it. Returning
    /// here fades out the light of the previous load.
    case idle
    /// Work is in flight and `progress` of it is done, from `0` to `1`.
    ///
    /// Values outside `0...1` are clamped. Within one load the bar never moves
    /// backwards: a lower value than one already shown is ignored until the state
    /// returns to ``idle``. At `1` the light runs on round both end caps and holds
    /// until the state changes.
    case loading(progress: Double)
}

extension LiquidGlassProgressState {
    /// The progress fraction clamped to `0...1`, or `nil` when idle.
    /// `NaN` and negative infinity read as `0`; positive infinity reads as `1`.
    var clampedProgress: Double? {
        guard case .loading(let progress) = self else { return nil }
        guard progress.isFinite else { return progress == .infinity ? 1 : 0 }
        return min(max(progress, 0), 1)
    }

    /// Whether work is in flight, which is when the bar is worth re-reading often.
    var isInFlight: Bool {
        if case .loading = self { true } else { false }
    }
}
