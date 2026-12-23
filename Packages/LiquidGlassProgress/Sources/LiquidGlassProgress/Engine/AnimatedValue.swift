import Foundation

/// One animated number: where it is, how fast it is moving, and where it is going.
///
/// The engine owns a handful of these and advances them every frame. Because each
/// one always moves from its current value and velocity, a new target can arrive
/// at any time and the motion simply bends toward it, with no jump.
struct AnimatedValue: Equatable {
    var value: Double
    var velocity: Double = 0
    var target: Double

    init(_ value: Double) {
        self.value = value
        self.target = value
    }

    var isSettled: Bool {
        abs(value - target) < 0.0005 && abs(velocity) < 0.005
    }

    mutating func snap(to newValue: Double) {
        value = newValue
        target = newValue
        velocity = 0
    }

    mutating func snapToTarget() {
        snap(to: target)
    }

    /// Spring toward the target. `response` is the undamped period in seconds,
    /// as in SwiftUI's `spring(response:dampingFraction:)`; `damping` of 1 is
    /// critically damped (no overshoot from rest).
    mutating func spring(_ dt: Double, response: Double, damping: Double = 1) {
        guard dt > 0 else { return }
        guard response > 0 else { return snapToTarget() }
        let omega = 2 * Double.pi / response
        let stiffness = omega * omega
        let friction = 2 * damping * omega
        // Fixed sub-steps keep the integration stable at any frame rate.
        var remaining = dt
        while remaining > 0 {
            let h = min(remaining, 1.0 / 240.0)
            let acceleration = -stiffness * (value - target) - friction * velocity
            velocity += acceleration * h
            value += velocity * h
            remaining -= h
        }
        if isSettled { snapToTarget() }
    }

    /// Ease toward the target, fast at first and slowing at the end (ease-out).
    /// `duration` is roughly when it arrives (99%).
    mutating func ease(_ dt: Double, duration: Double) {
        guard dt > 0 else { return }
        guard duration > 0 else { return snapToTarget() }
        let timeConstant = duration / 4.6
        value += (target - value) * (1 - exp(-dt / timeConstant))
        velocity = 0
        if abs(value - target) < 0.001 { value = target }
    }

    /// Never show a value past the target. A spring that is retargeted while it
    /// is moving fast can carry a little past a nearby target; this pins it.
    mutating func clampToTarget() {
        if value > target {
            value = target
            velocity = min(velocity, 0)
        }
    }
}
