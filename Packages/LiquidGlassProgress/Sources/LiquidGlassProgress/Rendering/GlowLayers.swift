import SwiftUI

/// Light rising from the rim. Drawn *under* the Liquid Glass, so the glass frosts
/// and refracts it and it reads as light inside the material.
struct GlowField: View {
    let frame: GlowFrame
    let palette: GlowPalette

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                // The wash that rises to ~75% of the height.
                TintPlane(lift: palette.glowLift)
                    .mask {
                        LinearGradient(stops: palette.riseStops, startPoint: .top, endPoint: .bottom)
                    }
                // The bright band right on the rim.
                TintPlane(lift: palette.glowLift)
                    .frame(height: Motion.glowCoreHeight)
                    .opacity(palette.coreOpacity)
                    .blur(radius: palette.coreBlur)
                    .offset(y: 1)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .mask {
                SpanMask(spans: frame.spans, layer: .glow, width: proxy.size.width)
            }
        }
        .clipShape(Capsule())
        .opacity(frame.glowLevel)
        .blendMode(palette.glowBlend)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The 1pt line riding the bottom rim, over a soft bloom. Drawn *above* the glass
/// so it stays crisp, and clipped to the capsule so the bloom's blur never
/// spills past the glass edge (it showed as a blue smudge under the end caps).
struct Filament: View {
    let frame: GlowFrame
    let palette: GlowPalette

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                if palette.showsBloom {
                    TintPlane(lift: palette.bloomLift)
                        .opacity(palette.bloomOpacity)
                        .mask {
                            Capsule()
                                .strokeBorder(style: StrokeStyle(lineWidth: palette.bloomWidth))
                                .blur(radius: palette.bloomBlur)
                        }
                }
                TintPlane(lift: palette.filamentLift)
                    .mask {
                        Capsule()
                            .strokeBorder(style: StrokeStyle(lineWidth: palette.filamentWidth))
                    }
            }
            .mask {
                RimMask()
                    .mask {
                        SpanMask(spans: frame.spans, layer: .line, width: proxy.size.width)
                    }
            }
        }
        .clipShape(Capsule())
        .opacity(frame.filamentLevel)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
