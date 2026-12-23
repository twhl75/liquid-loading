# PRODUCT.md — Liquid Glass Progress Bar (iOS)

## What this is

A SwiftUI progress bar component built on Apple's native Liquid Glass material. It's a portfolio lab piece: the goal is not just "a progress bar that works" but one where every state, transition and edge case feels deliberate. It will be shown through video and a short case study, so visual and motion quality matter more than feature count.

**Source of truth for visuals:** Figma mockup — `https://www.figma.com/design/TsGiFtpPcTvQGhMxrKRBhn/liquid-glass-loading?node-id=14-2&t=6JKDjBSm33zALlK2-0` (read via the Figma MCP).

- Use Figma for **layout, sizing, corner radii, spacing, colours/tints and typography**.
- Do **not** try to recreate the glass from Figma layers or effects. The glass itself must be the native SwiftUI material (`.glassEffect()`), never a blur/gradient imitation.
- Figma does not capture motion. Motion is specified in this document.

## Platform & packaging

- iOS 26+, SwiftUI only. No UIKit unless there's a clear reason (document it if so).
- Ship as a **Swift Package** (`LiquidGlassProgress`) plus a small **demo app** that imports it.
- No third-party dependencies.

## Public API (proposal — confirm before building)

```swift
LiquidGlassProgressBar(state: .loading(progress: 0.42))
LiquidGlassProgressBar(state: .indeterminate)
LiquidGlassProgressBar(state: .success)
LiquidGlassProgressBar(state: .failure)
    .tint(.blue)                 // optional glass tint
    .controlSize(.regular)       // .small / .regular / .large if the design supports sizes
```

```swift
enum LiquidGlassProgressState: Equatable {
    case idle
    case indeterminate
    case loading(progress: Double)   // 0.0...1.0, clamped
    case success
    case failure
}
```

Keep the API small and idiomatic. Respect standard environment values (`tint`, `controlSize`, colour scheme) instead of inventing parallel modifiers. A `ProgressViewStyle` adapter (`.progressViewStyle(.liquidGlass)`) is a stretch goal.

## States & transitions

| State | Appearance | Notes |
|---|---|---|
| Idle | Empty track, glass at rest | Before work starts |
| Indeterminate | Continuous, calm motion inside the glass | Unknown duration; must loop seamlessly with no visible restart |
| Loading (determinate) | Fill reflects progress | Fill eases toward new values, never jumps |
| Success | Completion moment, then settles | Short and satisfying, not flashy |
| Failure | Clear but calm error treatment | No aggressive shaking; state must be readable without colour |

Required transitions: idle → indeterminate, idle → loading, indeterminate → loading (when duration becomes known), loading → success, loading → failure, any → idle (reset).

Rules:
- Progress never moves backwards visually unless the state is reset to idle.
- Rapid or irregular progress updates (e.g. 0.1 → 0.15 → 0.9 within 200 ms) must look smooth, with no stutter or overshoot past the real value.
- Progress values outside 0...1 are clamped.
- Interrupting a transition midway (e.g. failure arrives during the success animation) must not glitch.
- Where the glass changes shape between states, use `GlassEffectContainer` with `glassEffectID(_:in:)` so the glass morphs instead of cross-fading.

## Motion spec

Starting values. Tune by feel in previews and record the final numbers in `DECISIONS.md`.

- Fill progress: spring, response ≈ 0.4 s, damping ≈ 0.85 (no visible bounce).
- Indeterminate cycle: ≈ 1.6–2.0 s per loop, ease-in-out, seamless.
- Success: fill completes → brief glass "settle" (≈ 0.3 s) → resting success state.
- Failure: ≈ 0.25 s transition to the error treatment; no shake.
- Optional touch response: `Glass.regular.interactive()` so the bar reacts subtly to touch. Off by default; ship it only if it feels right.
- Everything must hold 60 fps, and 120 fps on ProMotion devices. Test on a physical device, not only the simulator.

## Accessibility (required, not polish)

- VoiceOver: label (e.g. "Loading") and value as a percentage ("42 percent"). Indeterminate reads as "In progress".
- Post an announcement on success and failure (`AccessibilityNotification.Announcement`).
- Don't flood VoiceOver with value updates; throttle what gets announced.
- **Reduce Motion:** replace springs and looping motion with simple fades or instant updates; indeterminate becomes a calm pulse or a static treatment.
- **Reduce Transparency / Increase Contrast:** verify how the system adapts the glass and make sure the fill and error state stay clearly legible.
- Works in light and dark mode. Any text label respects Dynamic Type.

## Demo app

One gallery screen showing:
- Every state side by side.
- A slider to scrub progress manually.
- Buttons to simulate realistic loads: smooth, bursty/irregular, stalls then completes, fails at 70%.
- Toggles to preview Reduce Motion and dark mode within the app where possible.

Also include Xcode Previews for each state, so states can be compared with the Figma frames at a glance.

## Out of scope (v1)

- Web version
- Fallback for iOS versions before 26
- Circular or ring variant
- macOS, watchOS, visionOS
- Text or labels inside the bar, unless they're in the Figma design

## Definition of done

- [ ] All states and transitions above work, including interrupted transitions
- [ ] Matches the Figma mockup in layout, size and tint
- [ ] Smooth on a physical device under rapid and irregular updates
- [ ] VoiceOver, Reduce Motion and Reduce Transparency behaviour verified by hand
- [ ] Demo app and previews complete
- [ ] README with a short screen recording, install instructions and API example
- [ ] `DECISIONS.md` filled in

## How to work (for Claude Code)

1. Read the Figma frame through the MCP and summarise what you see: dimensions, states shown, tints, anything ambiguous. Ask about gaps before writing code.
2. Propose the final public API and file structure. Wait for approval.
3. Build the static states first, as previews, and match them to Figma.
4. Then add transitions and motion, one transition at a time.
5. Then accessibility, then the demo app.
6. Throughout, log notable decisions, trade-offs and dead ends in `DECISIONS.md`, with a line on *why*. This file becomes the raw material for the portfolio case study.

## Open questions (fill in from Figma before starting)

- Which states does the mockup actually show? Are success and failure designed?
- One size or several?
- Fixed tint or customisable?
- Is there a label or percentage shown anywhere?
- What background does it usually sit on? Glass reads very differently over photos vs. flat colour, so pick 2–3 test backgrounds for the demo.
