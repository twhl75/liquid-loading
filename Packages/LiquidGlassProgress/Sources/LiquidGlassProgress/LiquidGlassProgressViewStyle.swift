import SwiftUI

/// Draws a standard `ProgressView` as a ``LiquidGlassProgressBar``.
///
/// ```swift
/// ProgressView(value: download.fraction) { Text("apple.com") }
///     .progressViewStyle(.liquidGlass)
/// ```
///
/// A `ProgressView` with a value becomes ``LiquidGlassProgressState/loading(progress:)``.
/// One without a value shows plain glass (``LiquidGlassProgressState/idle``),
/// since the bar has no treatment for work of unknown length. Its label sits on
/// the glass.
public struct LiquidGlassProgressViewStyle: ProgressViewStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        let state: LiquidGlassProgressState = configuration.fractionCompleted
            .map { .loading(progress: $0) } ?? .idle
        LiquidGlassProgressBar(state: state) {
            configuration.label
        }
    }
}

extension ProgressViewStyle where Self == LiquidGlassProgressViewStyle {
    /// A Liquid Glass capsule whose rim lights up to show progress.
    public static var liquidGlass: LiquidGlassProgressViewStyle { .init() }
}
