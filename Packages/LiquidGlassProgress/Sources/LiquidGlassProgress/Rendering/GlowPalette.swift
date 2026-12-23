import SwiftUI

/// Per-appearance paint values, taken from the Figma Dark and Light frames.
///
/// Colours are not stored here: everything is drawn in the environment's tint.
/// Figma's lighter line colour (#5CB8FF for Accents/Blue #0091FF, #FF97B6 for
/// #FF5C8D, #FFA083 for #FF6A3D) is the tint mixed 36% toward white in every
/// case, so `lift` is that mix amount and any tint gets a matching light colour.
struct GlowPalette: Equatable {
    /// How far the glow colour is lifted toward white.
    var glowLift: Double
    /// Vertical opacity of the glow rising from the rim (top to bottom).
    var riseStops: [Gradient.Stop]
    var coreOpacity: Double
    var coreBlur: CGFloat
    var glowBlend: BlendMode

    var bloomWidth: CGFloat
    var bloomLift: Double
    var bloomOpacity: Double
    var bloomBlur: CGFloat

    var filamentWidth: CGFloat
    var filamentLift: Double

    var showsGlow: Bool
    var showsBloom: Bool

    /// How much of the glow is repeated on top of the glass, under the content.
    /// Light mode only: light glass washes out and cyan-shifts what's beneath it.
    var glowOnGlass: Double = 0

    static let lightLift = 0.36

    /// Dark: deep glow added with Plus Lighter, a 2pt bloom, and the 1pt line
    /// lifted toward white so it reads as emissive.
    static let dark = GlowPalette(
        glowLift: 0.15,
        riseStops: [
            .init(color: .clear, location: 0),
            .init(color: .clear, location: 0.25),
            .init(color: .white.opacity(0.24), location: 0.62),
            .init(color: .white.opacity(0.62), location: 1),
        ],
        coreOpacity: 0.75,
        coreBlur: 2.5,
        glowBlend: .plusLighter,
        bloomWidth: 2,
        bloomLift: 0,
        bloomOpacity: 0.9,
        bloomBlur: 1.25,
        filamentWidth: 1,
        filamentLift: lightLift,
        showsGlow: true,
        showsBloom: true
    )

    /// Light: the same rise as dark (clear in the top quarter, building to the
    /// rim), a thin full-tint bloom, and the 1pt line in the tint itself.
    ///
    /// Native light-mode glass lifts anything beneath it to near white and, as
    /// the blue channel clips, shifts it toward cyan (hue ~231° for systemBlue
    /// against ~266° in dark mode). A glow drawn only under the glass therefore
    /// reads as a pale cyan haze, however dense it is. So in light mode 35% of
    /// the glow is repeated on top of the glass, under the content
    /// (`glowOnGlass`), where it keeps the tint's hue; the part under the glass
    /// still gives the refraction. Measured on the Flat background, the result
    /// matches dark mode's falloff and chroma (see DECISIONS.md). The line is the
    /// tint unlifted: system colours already have a darker light-mode variant for
    /// contrast on light surfaces.
    static let light = GlowPalette(
        glowLift: 0.15,
        riseStops: [
            .init(color: .clear, location: 0),
            .init(color: .clear, location: 0.25),
            .init(color: .white.opacity(0.38), location: 0.62),
            .init(color: .white.opacity(0.8), location: 0.86),
            .init(color: .white.opacity(0.85), location: 1),
        ],
        coreOpacity: 0.25,
        coreBlur: 4,
        glowBlend: .normal,
        bloomWidth: 2,
        bloomLift: 0,
        bloomOpacity: 0.7,
        bloomBlur: 1.5,
        filamentWidth: 1,
        filamentLift: 0,
        showsGlow: true,
        showsBloom: true,
        glowOnGlass: 0.35
    )

    /// Reduce Transparency or Increase Contrast: no glow, and the filament
    /// becomes a 2pt solid rim stroke in the tint itself.
    static func highContrast(base: GlowPalette) -> GlowPalette {
        var palette = base
        palette.showsGlow = false
        palette.showsBloom = false
        palette.filamentWidth = 2
        palette.filamentLift = 0
        return palette
    }

    static func resolve(colorScheme: ColorScheme, highContrast: Bool) -> GlowPalette {
        let base: GlowPalette = colorScheme == .dark ? .dark : .light
        return highContrast ? .highContrast(base: base) : base
    }
}
