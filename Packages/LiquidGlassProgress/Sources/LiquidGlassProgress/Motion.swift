import CoreGraphics

/// Every timing and geometry number the bar uses, in one place.
///
/// Geometry comes from the Figma mockup. Timings start from PRODUCT.md and the
/// Figma motion notes; DECISIONS.md records why each one landed where it did.
enum Motion {
    // MARK: Geometry (points, from Figma)

    /// Height of the glass capsule.
    static let barHeight: CGFloat = 48
    /// Horizontal inset of content inside the capsule (icon to capsule edge).
    static let contentInset: CGFloat = 14
    /// The filament fades out over this distance behind its head.
    static let lineFeather: CGFloat = 22
    /// The glow reaches this far past the filament head...
    static let glowLead: CGFloat = 16
    /// ...and fades out over this distance.
    static let glowFeather: CGFloat = 62
    /// The filament only shows on the bottom of the rim: fully hidden above this
    /// fraction of the height, fully shown below `rimFadeEnd`.
    static let rimFadeStart: CGFloat = 0.76
    static let rimFadeEnd: CGFloat = 0.95
    /// The bright core of the glow is a short band hugging the bottom rim.
    static let glowCoreHeight: CGFloat = 10

    // MARK: Determinate progress

    /// The filament head follows progress on a critically damped spring.
    static let headResponse: Double = 0.35
    /// The glow follows on a slightly slower spring, so it trails the head by
    /// about 40 ms and a jump smears forward like light.
    static let glowResponse: Double = 0.42

    // MARK: Pulse

    /// While a load is unfinished the glow pulses, so the bar always shows it
    /// is working, whether progress is moving or stalled.
    static let pulsePeriod: Double = 1.4
    /// At the bottom of each pulse the glow is down to this fraction.
    static let pulseFloor: Double = 0.55
    /// The pulse blends in as a load starts and out as it reaches 100%.
    static let pulseBlend: Double = 0.5

    // MARK: 100%

    /// The light runs on round the end caps once the head is this close to the
    /// end of a load at 100%, so the run-in flows straight into the wrap.
    static let wrapThreshold: Double = 0.97
    static let wrapResponse: Double = 0.18

    // MARK: Crossfades

    /// How fast the light fades in when a load starts.
    static let fillFade: Double = 0.3
    /// Fade-out before a reset clears the bar.
    static let resetDuration: Double = 0.25
    /// Under Reduce Motion the head steps and the new stretch fades in this fast.
    static let reducedMotionStep: Double = 0.15
}
