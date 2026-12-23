import SwiftUI

/// VoiceOver for the bar: one element whose value says where the work is, and no
/// flood of updates while loading.
struct ProgressAccessibility: ViewModifier {
    let state: LiquidGlassProgressState
    /// When the bar has content (say, a domain), that content is the label.
    /// Without content the bar labels itself "Loading".
    let hasOwnLabel: Bool

    /// The progress VoiceOver reports. Updated at most once per
    /// `minimumInterval`, with a trailing update so the final value lands.
    @State private var reportedProgress: Double?
    @State private var lastReport: Date = .distantPast
    @State private var trailingReport: Task<Void, Never>?

    private static var minimumInterval: Duration { .seconds(1) }

    func body(content: Content) -> some View {
        content
            .accessibilityElement(children: .combine)
            .modifier(FallbackLabel(isNeeded: !hasOwnLabel))
            .accessibilityValue(valueText)
            .accessibilityAddTraits(state.isInFlight ? .updatesFrequently : [])
            .onChange(of: state, initial: true) { _, newState in
                handleChange(to: newState)
            }
    }

    private var valueText: Text {
        switch state {
        case .idle:
            Text("Not started")
        case .loading:
            Text(reportedProgress ?? 0, format: .percent.precision(.fractionLength(0)))
        }
    }

    private func handleChange(to newState: LiquidGlassProgressState) {
        trailingReport?.cancel()

        switch newState {
        case .loading:
            let progress = newState.clampedProgress ?? 0
            let elapsed = Date.now.timeIntervalSince(lastReport)
            let interval = Double(Self.minimumInterval.components.seconds)
            if reportedProgress == nil || elapsed >= interval || progress >= 1 {
                report(progress)
            } else {
                trailingReport = Task { @MainActor in
                    try? await Task.sleep(for: .seconds(interval - elapsed))
                    guard !Task.isCancelled else { return }
                    report(progress)
                }
            }

        case .idle:
            reportedProgress = nil
        }
    }

    private func report(_ progress: Double) {
        reportedProgress = progress
        lastReport = .now
    }
}

private struct FallbackLabel: ViewModifier {
    let isNeeded: Bool

    func body(content: Content) -> some View {
        if isNeeded {
            content.accessibilityLabel(Text("Loading"))
        } else {
            content
        }
    }
}
