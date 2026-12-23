import SwiftUI

/// A solid plane of the environment's tint, optionally lifted toward white.
///
/// SwiftUI does not expose the tint as a `Color`, so the lift is done by
/// compositing: an opaque tint with white at `lift` opacity on top is exactly
/// the tint mixed `lift` toward white. Shapes are cut out of this plane with
/// masks, which keeps the colour exact even where the shape is soft.
struct TintPlane: View {
    var lift: Double

    var body: some View {
        Rectangle()
            .fill(.tint)
            .overlay(Color.white.opacity(lift))
    }
}

/// Hides the filament on the upper part of the rim, so it runs along the bottom
/// and fades out a quarter of the way up each end cap.
struct RimMask: View {
    var body: some View {
        LinearGradient(
            stops: [
                .init(color: .clear, location: 0),
                .init(color: .clear, location: Motion.rimFadeStart),
                .init(color: .white, location: Motion.rimFadeEnd),
                .init(color: .white, location: 1),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

/// The horizontal mask for the lit spans. Each span becomes a feathered gradient;
/// spans are stacked so they crossfade where they overlap.
struct SpanMask: View {
    enum Layer {
        /// The filament: a crisp head that feathers over 22pt.
        case line
        /// The glow: spills 16pt past the head and feathers over 62pt.
        case glow
    }

    let spans: [GlowSpan]
    let layer: Layer
    let width: CGFloat

    var body: some View {
        ZStack {
            ForEach(spans) { span in
                gradient(for: span.shape)
                    .opacity(span.opacity)
            }
        }
    }

    @ViewBuilder
    private func gradient(for shape: GlowSpan.Shape) -> some View {
        let w = max(width, 1)
        switch shape {
        case let .leading(lineHead, glowHead, wrap):
            let (end, ramp) = leadingEdge(lineHead: lineHead, glowHead: glowHead, wrap: wrap, width: w)
            LinearGradient(
                colors: [.white, .clear],
                startPoint: UnitPoint(x: (end - ramp) / w, y: 0.5),
                endPoint: UnitPoint(x: end / w, y: 0.5)
            )
        }
    }

    /// Where the lit stretch ends, and how long its fade is, in points.
    private func leadingEdge(lineHead: Double, glowHead: Double, wrap: Double, width w: CGFloat) -> (end: CGFloat, ramp: CGFloat) {
        switch layer {
        case .line:
            let ramp = Motion.lineFeather
            return (lineHead * w + wrap * ramp, ramp)
        case .glow:
            let ramp = Motion.glowFeather
            // Grow the lead in from nothing so a load at 0% shows no light yet.
            let lead = Motion.glowLead * min(1, glowHead * w / Motion.lineFeather)
            return (glowHead * w + lead + wrap * ramp, ramp)
        }
    }
}
