#if DEBUG
import SwiftUI

// Previews laid out like the Figma frames, so each state can be checked against
// the mockup at a glance. The content mirrors the Figma URL field.

private struct PreviewField: View {
    var body: some View {
        ZStack {
            Text("apple.com")
                .font(.body.weight(.medium))
            HStack {
                Image(systemName: "text.below.photo")
                Spacer()
                Image(systemName: "arrow.clockwise")
            }
            .font(.body.weight(.medium))
        }
        .foregroundStyle(.primary)
    }
}

private struct PreviewBar: View {
    var state: LiquidGlassProgressState
    var body: some View {
        LiquidGlassProgressBar(state: state) { PreviewField() }
            .frame(width: 232)
    }
}

private struct ProgressRow: View {
    var body: some View {
        HStack(spacing: 24) {
            ForEach([0.08, 0.35, 0.62, 0.9, 1.0], id: \.self) { progress in
                VStack(spacing: 10) {
                    PreviewBar(state: .loading(progress: progress))
                    Text(progress, format: .percent)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(24)
    }
}

private struct StateColumn: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            row("Idle", .idle)
            row("Loading · 62%", .loading(progress: 0.62))
            row("Loading · 100% (light wraps the caps)", .loading(progress: 1))
        }
        .padding(24)
    }

    private func row(_ title: String, _ state: LiquidGlassProgressState) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            PreviewBar(state: state)
        }
    }
}

/// A load that steps forward, then resets and starts again.
private struct SteppingLoad: View {
    @State private var state: LiquidGlassProgressState = .idle
    var body: some View {
        PreviewBar(state: state)
            .task {
                while !Task.isCancelled {
                    for step in [0.2, 0.45, 0.7, 1.0] {
                        state = .loading(progress: step)
                        try? await Task.sleep(for: .milliseconds(900))
                    }
                    state = .idle
                    try? await Task.sleep(for: .milliseconds(900))
                }
            }
    }
}

#Preview("Progress · Dark", traits: .sizeThatFitsLayout) {
    ProgressRow()
        .background(.black)
        .preferredColorScheme(.dark)
}

#Preview("Progress · Light", traits: .sizeThatFitsLayout) {
    ProgressRow()
        .background(.white)
        .preferredColorScheme(.light)
}

#Preview("States · Dark", traits: .sizeThatFitsLayout) {
    StateColumn()
        .background(Color(white: 0.08))
        .preferredColorScheme(.dark)
}

#Preview("States · Light", traits: .sizeThatFitsLayout) {
    StateColumn()
        .background(Color(white: 0.96))
        .preferredColorScheme(.light)
}

#Preview("Tints", traits: .sizeThatFitsLayout) {
    let tints: [(String, Color)] = [
        ("Blue", .blue),
        ("Page tint", Color(red: 1, green: 0.361, blue: 0.553)),
        ("Warm", Color(red: 1, green: 0.416, blue: 0.239)),
    ]
    HStack(spacing: 24) {
        ForEach(tints, id: \.0) { name, color in
            VStack(spacing: 12) {
                PreviewBar(state: .loading(progress: 0.62))
                    .padding(16)
                    .background(.black)
                    .environment(\.colorScheme, .dark)
                PreviewBar(state: .loading(progress: 0.62))
                    .padding(16)
                    .background(Color(red: 0.98, green: 0.86, blue: 0.9))
                    .environment(\.colorScheme, .light)
                Text(name).font(.caption)
            }
            .tint(color)
        }
    }
    .padding(24)
}

#Preview("Increase Contrast", traits: .sizeThatFitsLayout) {
    VStack(spacing: 16) {
        PreviewBar(state: .loading(progress: 0.62))
        PreviewBar(state: .loading(progress: 1))
    }
    .padding(24)
    .environment(\._colorSchemeContrast, .increased)
}

#Preview("Stepping load", traits: .sizeThatFitsLayout) {
    SteppingLoad()
        .padding(24)
}

#Preview("Reduce Motion · Stepping load", traits: .sizeThatFitsLayout) {
    SteppingLoad()
        .padding(24)
        .environment(\._accessibilityReduceMotion, true)
}
#endif
