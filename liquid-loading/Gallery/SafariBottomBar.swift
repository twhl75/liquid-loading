import LiquidGlassProgress
import SwiftUI

/// The Figma "Safari Bottom Bar · Glow Loading" component: back, URL field, more.
/// The URL field is the progress bar; the two circles are plain Liquid Glass.
/// Reload starts a page load; More opens the demo's options.
struct SafariBottomBar: View {
    var state: LiquidGlassProgressState
    var domain = "apple.com"
    var onReload: () -> Void = {}
    var onMore: () -> Void = {}

    var body: some View {
        HStack(spacing: 9) {
            GlassCircleButton(systemImage: "chevron.left", label: "Back")
            LiquidGlassProgressBar(state: state) {
                AddressField(domain: domain, onReload: onReload)
            }
            // The bar reads as one VoiceOver element, so reload is offered as
            // its action rather than as a separate button inside it.
            .accessibilityAction(named: "Reload", onReload)
            GlassCircleButton(systemImage: "ellipsis", label: "Options", action: onMore)
        }
        .padding(.horizontal, 28)
    }
}

/// Page glyph, domain and reload glyph, laid out as in Figma: icons 14pt from
/// the capsule ends (the bar adds that inset), the domain centred.
private struct AddressField: View {
    var domain: String
    var onReload: () -> Void

    var body: some View {
        ZStack {
            Text(domain)
                .font(.body.weight(.medium))
                .lineLimit(1)
                .padding(.horizontal, 28)
            HStack {
                Image("PageGlyph")
                Spacer()
                Button(action: onReload) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 16, weight: .medium))
                        // A 44pt target, centred on the glyph's spot in Figma.
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.trailing, -14)
            }
            .accessibilityHidden(true)
        }
        .foregroundStyle(.primary)
    }
}

struct GlassCircleButton: View {
    var systemImage: String
    var label: LocalizedStringKey
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 19, weight: .medium))
                .frame(width: 48, height: 48)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: Circle())
        .accessibilityLabel(label)
    }
}

#Preview("Safari bar · 62%") {
    ZStack {
        Wallpaper(kind: .night).ignoresSafeArea()
        SafariBottomBar(state: .loading(progress: 0.62))
    }
    .preferredColorScheme(.dark)
}
