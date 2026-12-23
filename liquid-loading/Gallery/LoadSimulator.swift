import LiquidGlassProgress
import SwiftUI

/// Feeds the bar a realistic page load: irregular bursts, a stale lower value
/// the bar must ignore, and a pause around the middle where the glow breathes.
/// The finished load holds at 100% for a moment, then returns to idle so the
/// light fades, as a page load does.
@Observable
@MainActor
final class LoadSimulator {
    private(set) var state: LiquidGlassProgressState = .idle

    private var task: Task<Void, Never>?

    /// Starts a new load, replacing any load in flight (like hitting reload).
    func reload() {
        task?.cancel()
        task = Task { await play() }
    }

    private func play() async {
        // Each run is a new load, so start from idle (the bar fades the old one out).
        if state != .idle {
            state = .idle
            guard await wait(0.4) else { return }
        }

        // (progress, pause after it). Irregular callbacks, including a jump
        // from 0.18 to 0.42 and a stale 0.40, then a stall at 53% long enough
        // for the glow to breathe, then a quick run to the end.
        let script: [(progress: Double, pause: Double)] = [
            (0.05, 0.35), (0.12, 0.1), (0.18, 0.08), (0.42, 0.25),
            (0.40, 0.1), (0.50, 0.2), (0.53, 2.0),
            (0.85, 0.25), (0.90, 0.15), (0.97, 0.3), (1, 0.8),
        ]
        for step in script {
            state = .loading(progress: step.progress)
            guard await wait(step.pause) else { return }
        }
        state = .idle
    }

    private func wait(_ seconds: Double) async -> Bool {
        try? await Task.sleep(for: .seconds(seconds))
        return !Task.isCancelled
    }
}
