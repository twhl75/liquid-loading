import Foundation

/// Everything the renderer needs to draw one frame. Positions are fractions of the
/// capsule's width; the renderer turns them into points and adds the feathers.
struct GlowFrame: Equatable, Sendable {
    /// Stretches of rim that are lit. Their masks are stacked, so overlapping
    /// spans crossfade into each other.
    var spans: [GlowSpan] = []
    /// Glow opacity: pulses while loading, fades on a reset.
    var glowLevel: Double = 1
    /// Filament opacity. Only resets dim it.
    var filamentLevel: Double = 1

    static let empty = GlowFrame()
}

struct GlowSpan: Equatable, Sendable, Identifiable {
    enum ID: Hashable, Sendable {
        /// The fill.
        case fill
        /// Under Reduce Motion, the fill as it was before the latest step, kept
        /// underneath while the new stretch fades in.
        case fillStepBase
    }

    enum Shape: Equatable, Sendable {
        /// Lit from the leading edge up to a head. `wrap` (0...1) pushes the
        /// feathered head past the trailing cap so the whole rim lights.
        case leading(lineHead: Double, glowHead: Double, wrap: Double)
    }

    var id: ID
    var shape: Shape
    var opacity: Double
}
