import Foundation

/// Turns a stream of ``LiquidGlassProgressState`` values into smooth frames.
///
/// The view hands every new state to ``apply(_:animated:)`` and asks for a frame on
/// each display refresh. The engine never jumps: each state only changes *targets*,
/// and every animated value moves from where it is now. That is what keeps rapid
/// updates smooth and lets a new state arrive mid-transition.
///
/// The rules it guarantees:
/// - Within one load, the filament head never moves backwards and never passes the
///   highest progress reported.
/// - Returning to idle first fades the old light out, then clears it. Nothing ever
///   runs backwards.
@MainActor
final class GlowEngine {
    enum Mode: Equatable {
        case idle, loading
    }

    private(set) var mode: Mode = .idle
    /// Highest progress reported in the current load. Only a reset lowers it.
    private(set) var targetProgress: Double = 0
    /// True while old light is fading out before the bar is cleared.
    private(set) var pendingReset = false
    var reduceMotion = false

    /// Engine time in seconds. Advances only while frames are drawn.
    private(set) var clock: Double = 0
    /// When the current load started, so every pulse cycle starts at full glow.
    private var loadStartedAt: Double = 0
    private var lastTimestamp: TimeInterval?

    // Positional values (springs).
    private(set) var head = AnimatedValue(0)
    private(set) var glowHead = AnimatedValue(0)
    private var wrap = AnimatedValue(0)
    // Levels (eased fades).
    private var fill = AnimatedValue(0)
    private var pulse = AnimatedValue(0)
    private var master = AnimatedValue(1)
    // Reduce Motion: the head steps, and the new stretch fades in over the old.
    private var stepBase: Double = 0
    private var stepFade = AnimatedValue(1)

    init(state: LiquidGlassProgressState, reduceMotion: Bool = false) {
        self.reduceMotion = reduceMotion
        apply(state, animated: false)
    }

    // MARK: Input

    func apply(_ state: LiquidGlassProgressState, animated: Bool = true) {
        switch state {
        case .idle:
            mode = .idle
            startNewLoad(animated: animated)

        case .loading:
            if mode == .idle { loadStartedAt = clock }
            mode = .loading
            report(state.clampedProgress ?? 0)
        }

        if !animated { settleImmediately() }
    }

    /// Records a new progress value. Lower values than one already reported are
    /// ignored: within a load, the bar only ever moves forward.
    private func report(_ progress: Double) {
        guard progress > targetProgress else { return }
        if reduceMotion, !pendingReset, fill.value > 0.01 {
            // Keep what is already lit underneath and fade in the new stretch.
            // If the last step is still fading in, let it finish from where it is.
            if stepFade.value >= 0.99 {
                stepBase = head.value
                stepFade.snap(to: 0)
                stepFade.target = 1
            }
        }
        targetProgress = progress
    }

    private func startNewLoad(animated: Bool) {
        targetProgress = 0
        if animated, isLit {
            pendingReset = true
        } else {
            pendingReset = false
            clearLight()
        }
    }

    private var isLit: Bool {
        master.value * fill.value > 0.01
    }

    // MARK: Frames

    /// Advances to `date` and returns the frame to draw. Safe to call more than
    /// once per refresh; a repeated date advances by nothing.
    func frame(at date: Date) -> GlowFrame {
        let now = date.timeIntervalSinceReferenceDate
        // Clamp the step so a hitch or a resumed timeline never makes a leap.
        let dt = lastTimestamp.map { min(max(now - $0, 0), 1.0 / 20.0) } ?? 0
        lastTimestamp = now
        return advance(by: dt)
    }

    /// Advances engine time by `dt` seconds and returns the resulting frame.
    func advance(by dt: Double) -> GlowFrame {
        clock += dt
        updateTargets()

        if reduceMotion {
            head.snapToTarget()
            glowHead.snapToTarget()
            wrap.snapToTarget()
        } else {
            head.spring(dt, response: Motion.headResponse)
            glowHead.spring(dt, response: Motion.glowResponse)
            wrap.spring(dt, response: Motion.wrapResponse)
        }
        head.clampToTarget()
        glowHead.clampToTarget()

        fill.ease(dt, duration: Motion.fillFade)
        pulse.ease(dt, duration: Motion.pulseBlend)
        master.ease(dt, duration: Motion.resetDuration)
        stepFade.ease(dt, duration: Motion.reducedMotionStep)

        if pendingReset, master.value <= 0.01 {
            pendingReset = false
            clearLight()
        }
        return makeFrame()
    }

    /// Whether the bar still changes on its own. When false the view can stop
    /// asking for frames until the next state arrives.
    var needsFrames: Bool {
        if pendingReset { return true }
        // An unfinished load pulses, unless Reduce Motion is on.
        // A full bar holds still.
        if mode == .loading, !reduceMotion, targetProgress < 1 { return true }
        return !isSettled
    }

    enum Cadence: Equatable {
        /// Nothing moves: no frames until the next state.
        case paused
        /// Only the pulse moves. It changes slowly, so a reduced frame rate
        /// looks identical and costs a fraction of the work.
        case pulsing
        /// Something is in motion: every display refresh.
        case full
    }

    var cadence: Cadence {
        guard needsFrames else { return .paused }
        let onlyPulsing = mode == .loading && !pendingReset
            && pulse.target == 1 && pulse.isSettled
            && [head, glowHead, wrap, fill, master, stepFade].allSatisfy(\.isSettled)
        return onlyPulsing ? .pulsing : .full
    }

    private var isSettled: Bool {
        [head, glowHead, wrap, fill, pulse, master, stepFade].allSatisfy(\.isSettled)
    }

    // MARK: Targets

    private func updateTargets() {
        if pendingReset {
            // Fade everything out in place; nothing else moves.
            master.target = 0
            return
        }
        master.target = 1

        switch mode {
        case .idle:
            fill.target = 0
            wrap.target = 0
            pulse.target = 0

        case .loading:
            fill.target = 1
            head.target = targetProgress
            glowHead.target = targetProgress
            // At 100% the light runs on round both end caps, as in Figma's 100%
            // frame, once the head has all but arrived.
            wrap.target = (targetProgress >= 1 && head.value >= Motion.wrapThreshold) ? 1 : 0
            pulse.target = (!reduceMotion && targetProgress < 1) ? 1 : 0
        }
    }

    /// Puts every value back to plain glass at once. Only called when nothing is
    /// visible, so the change cannot be seen.
    private func clearLight() {
        for keyPath in [\GlowEngine.head, \.glowHead, \.wrap, \.fill, \.pulse] {
            self[keyPath: keyPath].snap(to: 0)
        }
        master.snap(to: 1)
        stepBase = 0
        stepFade.snap(to: 1)
    }

    /// Jumps straight to the resting look of the current state (first render).
    private func settleImmediately() {
        if pendingReset {
            pendingReset = false
            clearLight()
        }
        updateTargets()
        if mode == .loading, targetProgress >= 1 { wrap.target = 1 }
        for keyPath in [\GlowEngine.head, \.glowHead, \.wrap, \.fill, \.pulse, \.master] {
            self[keyPath: keyPath].snapToTarget()
        }
        stepBase = head.value
        stepFade.snap(to: 1)
    }

    // MARK: Output

    private func makeFrame() -> GlowFrame {
        var spans: [GlowSpan] = []

        if fill.value > 0.001 {
            let lit = GlowSpan.Shape.leading(lineHead: head.value, glowHead: glowHead.value, wrap: wrap.value)
            if reduceMotion, stepFade.value < 0.999 {
                let base = GlowSpan.Shape.leading(lineHead: stepBase, glowHead: stepBase, wrap: wrap.value)
                spans.append(GlowSpan(id: .fillStepBase, shape: base, opacity: fill.value))
                spans.append(GlowSpan(id: .fill, shape: lit, opacity: fill.value * stepFade.value))
            } else {
                spans.append(GlowSpan(id: .fill, shape: lit, opacity: fill.value))
            }
        }

        // The pulse dips the glow to the floor and back; it never brightens
        // past 1. Each load's first cycle starts at full glow.
        let phase = (clock - loadStartedAt) / Motion.pulsePeriod * 2 * .pi
        let dip = (1 - cos(phase)) / 2 * (1 - Motion.pulseFloor)
        let pulseLevel = 1 - dip * pulse.value

        return GlowFrame(
            spans: spans,
            glowLevel: pulseLevel * master.value,
            filamentLevel: master.value
        )
    }
}
