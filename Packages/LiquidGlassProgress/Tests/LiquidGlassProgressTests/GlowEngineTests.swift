import Testing
@testable import LiquidGlassProgress

/// The engine is where the PRODUCT.md rules live, so they are tested here at a
/// 120 Hz frame step rather than by eye.
@MainActor
struct GlowEngineTests {
    private let frameStep = 1.0 / 120.0

    /// Runs the engine for `seconds` and returns each frame's filament head.
    private func run(_ engine: GlowEngine, for seconds: Double) -> [Double] {
        var heads: [Double] = []
        for _ in 0..<Int((seconds / frameStep).rounded()) {
            _ = engine.advance(by: frameStep)
            heads.append(engine.head.value)
        }
        return heads
    }

    private func fillSpan(_ frame: GlowFrame) -> GlowSpan? {
        frame.spans.first { $0.id == .fill }
    }

    @Test func progressIsClamped() {
        #expect(LiquidGlassProgressState.loading(progress: 1.7).clampedProgress == 1)
        #expect(LiquidGlassProgressState.loading(progress: -0.3).clampedProgress == 0)
        #expect(LiquidGlassProgressState.loading(progress: .nan).clampedProgress == 0)
        #expect(LiquidGlassProgressState.loading(progress: .infinity).clampedProgress == 1)
        #expect(LiquidGlassProgressState.loading(progress: 0.42).clampedProgress == 0.42)
    }

    @Test func initialStateRendersWithoutAnimating() {
        let engine = GlowEngine(state: .loading(progress: 0.62))
        let frame = engine.advance(by: 0)
        #expect(engine.head.value == 0.62)
        #expect(fillSpan(frame)?.opacity == 1)
    }

    @Test func progressNeverMovesBackwards() {
        let engine = GlowEngine(state: .idle)
        engine.apply(.loading(progress: 0.6))
        var heads = run(engine, for: 0.2)
        engine.apply(.loading(progress: 0.3))
        heads += run(engine, for: 1)
        #expect(engine.targetProgress == 0.6)
        for (previous, next) in zip(heads, heads.dropFirst()) {
            #expect(next >= previous)
        }
        #expect(abs(heads.last! - 0.6) < 0.001)
    }

    @Test func rapidIrregularUpdatesNeverOvershoot() {
        let engine = GlowEngine(state: .idle)
        // 0.1 → 0.15 → 0.9 within 200 ms, then small steps while still moving fast.
        let script: [(at: Double, progress: Double)] = [
            (0, 0.1), (0.08, 0.15), (0.16, 0.9), (0.30, 0.91), (0.32, 0.93), (0.6, 0.97),
        ]
        var reported = 0.0
        var previousHead = 0.0
        var time = 0.0
        var next = 0
        while time < 2 {
            while next < script.count, script[next].at <= time {
                engine.apply(.loading(progress: script[next].progress))
                reported = script[next].progress
                next += 1
            }
            _ = engine.advance(by: frameStep)
            let head = engine.head.value
            #expect(head <= reported + 1e-9, "head \(head) passed reported \(reported) at \(time)s")
            #expect(head >= previousHead - 1e-9, "head moved backwards at \(time)s")
            previousHead = head
            time += frameStep
        }
        #expect(abs(previousHead - 0.97) < 0.001)
    }

    @Test func fullLoadWrapsTheCapsAndHolds() {
        let engine = GlowEngine(state: .loading(progress: 0.62))
        engine.apply(.loading(progress: 1))
        let heads = run(engine, for: 1.5)
        let frame = engine.advance(by: 0)
        guard case .leading(_, _, let wrap)? = fillSpan(frame)?.shape else {
            Issue.record("No fill at 100%")
            return
        }
        #expect(wrap > 0.99)
        #expect(fillSpan(frame)?.opacity == 1)
        #expect(frame.filamentLevel == 1)
        #expect(heads.allSatisfy { $0 <= 1 })
        // A full bar holds still: no pulse, no frames needed.
        #expect(frame.glowLevel == 1)
        #expect(!engine.needsFrames)
    }

    @Test func resetFadesOutThenClears() {
        let engine = GlowEngine(state: .loading(progress: 0.5))
        engine.apply(.idle)
        var previousLevel = 1.0
        var headDuringFade: [Double] = []
        while engine.pendingReset {
            let frame = engine.advance(by: frameStep)
            // What is actually visible: the filament level times the lit spans.
            let visible = frame.filamentLevel * (frame.spans.map(\.opacity).max() ?? 0)
            #expect(visible <= previousLevel + 1e-9)
            previousLevel = visible
            if engine.pendingReset { headDuringFade.append(engine.head.value) }
        }
        // The head held still while fading: nothing ran backwards on screen.
        #expect(headDuringFade.allSatisfy { $0 == 0.5 })
        #expect(engine.head.value == 0)
        #expect(engine.advance(by: frameStep).spans.isEmpty)
    }

    @Test func newLoadDuringResetStartsFromZero() {
        let engine = GlowEngine(state: .loading(progress: 0.7))
        engine.apply(.idle)
        _ = run(engine, for: 0.1)
        // A new load arrives while the old light is still fading out.
        engine.apply(.loading(progress: 0.2))
        var heads: [Double] = []
        while engine.pendingReset {
            _ = engine.advance(by: frameStep)
            if engine.pendingReset { heads.append(engine.head.value) }
        }
        // The old light faded in place; it never ran back to 0.2.
        #expect(heads.allSatisfy { $0 == 0.7 })
        let after = run(engine, for: 1.5)
        for (previous, next) in zip(after, after.dropFirst()) {
            #expect(next >= previous)
        }
        #expect(engine.targetProgress == 0.2)
        #expect(abs(engine.head.value - 0.2) < 0.001)
    }

    @Test func unfinishedLoadPulsesOnlyTheGlow() {
        let engine = GlowEngine(state: .idle)
        engine.apply(.loading(progress: 0.4))
        var glowLevels: [Double] = []
        var filamentLevels: [Double] = []
        for _ in 0..<Int(4 / frameStep) {
            let frame = engine.advance(by: frameStep)
            glowLevels.append(frame.glowLevel)
            filamentLevels.append(frame.filamentLevel)
        }
        // Once blended in, the glow swings between full and the floor.
        let settled = glowLevels.suffix(Int(2 / frameStep))
        #expect(settled.min()! < Motion.pulseFloor + 0.02)
        #expect(settled.max()! > 0.98)
        #expect(settled.max()! <= 1)
        #expect(filamentLevels.suffix(Int(2 / frameStep)).allSatisfy { $0 == 1 })
        // It keeps pulsing at a low frame rate while nothing else moves.
        #expect(engine.cadence == .pulsing)
    }

    @Test func pulseStopsAtFullAndUnderReduceMotion() {
        let engine = GlowEngine(state: .idle)
        engine.apply(.loading(progress: 0.5))
        _ = run(engine, for: 2)
        engine.apply(.loading(progress: 1))
        _ = run(engine, for: 1.5)
        #expect(engine.advance(by: 0).glowLevel == 1)

        let reduced = GlowEngine(state: .idle, reduceMotion: true)
        reduced.apply(.loading(progress: 0.5))
        let levels = (0..<Int(3 / frameStep)).map { _ in reduced.advance(by: frameStep).glowLevel }
        #expect(levels.allSatisfy { $0 == 1 })
        #expect(!reduced.needsFrames)
    }

    @Test func reduceMotionStepsWithACrossfade() {
        let engine = GlowEngine(state: .loading(progress: 0.3), reduceMotion: true)
        engine.apply(.loading(progress: 0.7))
        let frame = engine.advance(by: frameStep)
        #expect(engine.head.value == 0.7)
        #expect(frame.spans.contains { $0.id == .fillStepBase })
        _ = run(engine, for: 0.5)
        #expect(!engine.advance(by: 0).spans.contains { $0.id == .fillStepBase })
        #expect(!engine.needsFrames)
    }
}
