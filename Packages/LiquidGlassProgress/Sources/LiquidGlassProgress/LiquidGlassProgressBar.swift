import SwiftUI

/// A Liquid Glass capsule whose rim lights up to show progress.
///
/// A 1pt filament runs along the bottom rim with light rising into the glass
/// beneath it. The glow sits under the native Liquid Glass, so the material
/// frosts and refracts it. Anything you put in `content` sits on the glass, the
/// way a URL field holds its domain and icons.
///
/// ```swift
/// LiquidGlassProgressBar(state: .loading(progress: 0.42)) {
///     Text("apple.com")
/// }
/// .tint(.blue)
/// ```
///
/// The bar fills the width it is offered and is 48pt tall (taller only if its
/// content needs more room). It draws in the environment's `tint`, adapts to
/// light and dark mode, and follows Reduce Motion, Reduce Transparency and
/// Increase Contrast.
public struct LiquidGlassProgressBar<Content: View>: View {
    private let state: LiquidGlassProgressState
    private let content: Content

    @State private var engine: GlowEngine
    @State private var cadence: GlowEngine.Cadence = .full

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Creates a bar showing `state`, with `content` on the glass.
    public init(state: LiquidGlassProgressState, @ViewBuilder content: () -> Content) {
        self.state = state
        self.content = content()
        _engine = State(initialValue: GlowEngine(state: state))
    }

    public var body: some View {
        let palette = GlowPalette.resolve(
            colorScheme: colorScheme,
            highContrast: reduceTransparency || contrast == .increased
        )

        TimelineView(.animation(minimumInterval: cadence == .pulsing ? 1.0 / 30.0 : nil, paused: cadence == .paused)) { timeline in
            let frame = nextFrame(at: timeline.date)
            capsule(frame: frame, palette: palette)
        }
        .modifier(ProgressAccessibility(state: state, hasOwnLabel: Content.self != EmptyView.self))
        .onChange(of: state) { _, newState in
            engine.apply(newState)
            cadence = .full
        }
        .onChange(of: reduceMotion) {
            cadence = .full
        }
    }

    private func capsule(frame: GlowFrame, palette: GlowPalette) -> some View {
        content
            .padding(.horizontal, Motion.contentInset)
            .frame(maxWidth: .infinity, minHeight: Motion.barHeight)
            .background {
                if palette.showsGlow, palette.glowOnGlass > 0 {
                    GlowField(frame: frame, palette: palette)
                        .opacity(palette.glowOnGlass)
                }
            }
            .glassEffect(.regular, in: Capsule())
            // Glow under the glass so the glass refracts it; filament on top.
            .background {
                if palette.showsGlow {
                    GlowField(frame: frame, palette: palette)
                }
            }
            .overlay {
                Filament(frame: frame, palette: palette)
            }
    }

    /// Advances the engine and matches the frame rate to what is moving: full
    /// rate for motion, a low rate while only the pulse moves, none at
    /// rest so an idle bar costs nothing. A new state or setting restarts it.
    private func nextFrame(at date: Date) -> GlowFrame {
        engine.reduceMotion = reduceMotion
        let frame = engine.frame(at: date)
        if engine.cadence != cadence {
            // State can't change mid-render; apply it right after this frame.
            Task { @MainActor in cadence = engine.cadence }
        }
        return frame
    }
}

extension LiquidGlassProgressBar where Content == EmptyView {
    /// Creates a bar showing `state`, with nothing on the glass.
    public init(state: LiquidGlassProgressState) {
        self.init(state: state) { EmptyView() }
    }
}
