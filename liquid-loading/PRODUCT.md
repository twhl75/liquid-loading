# PRODUCT.md — Liquid Glass Progress Bar (iOS)

This describes the component as it shipped. It began as the brief for the build;
the [original version](https://github.com/twhl75/liquid-loading/blob/b661953/liquid-loading/PRODUCT.md)
has the first proposal, and [`DECISIONS.md`](../DECISIONS.md) records what changed
and why.

## What this is

A SwiftUI progress bar component built on Apple's native Liquid Glass material. It's a portfolio lab piece: the goal is not just "a progress bar that works" but one where every state, transition and edge case feels deliberate. It's shown through video and a short case study, so visual and motion quality matter more than feature count.

**Visual reference:** the [Figma file](https://www.figma.com/design/TsGiFtpPcTvQGhMxrKRBhn/liquid-glass-loading?node-id=14-2). The original design is on its Archive page.

- Figma set the **layout, sizing, corner radii, spacing, colours and typography**. The code departs from its colours in three places, listed in `DECISIONS.md`.
- The glass is always the native SwiftUI material (`.glassEffect()`), never a blur or gradient imitation.
- Motion is specified in this document.

## Platform & packaging

- iOS 26+, SwiftUI only.
- A **Swift Package** (`LiquidGlassProgress`) plus a small **demo app** that imports it. The demo app needs iOS 27.2 or later.
- No third-party dependencies.

## Public API

```swift
LiquidGlassProgressBar(state: .loading(progress: 0.42)) {
    Text("apple.com")            // optional content on the glass
}
.tint(.blue)                     // colour of the line and glow
```

```swift
enum LiquidGlassProgressState: Equatable, Sendable {
    case idle
    case loading(progress: Double)   // 0.0...1.0, clamped
}
```

The bar follows the environment's tint, colour scheme and accessibility settings instead of inventing parallel modifiers. It has one size, so it doesn't read `controlSize`. `.progressViewStyle(.liquidGlass)` gives an existing `ProgressView` the same look.

## States & transitions

| State | Appearance | Notes |
|---|---|---|
| Idle | Plain glass at rest | Before work starts, and after it's finished |
| Loading | A line along the bottom rim shows progress, with light rising into the glass | Eases toward new values, never jumps. The glow pulses until the load reaches 100% |
| Loading at 100% | The light wraps both end caps and holds | The caller sets `idle` to fade it out |

Transitions: idle → loading, and loading → idle (reset).

Rules:
- Progress never moves backwards visually unless the state is reset to idle.
- Rapid or irregular progress updates (e.g. 0.1 → 0.15 → 0.9 within 200 ms) look smooth, with no overshoot past the real value.
- Progress values outside 0...1 are clamped.
- A new state can arrive mid-transition without a glitch.

## Motion spec

- Progress line: critically damped spring, 0.35 s.
- Glow: follows on a slightly slower spring, 0.42 s.
- Pulse: the glow moves between 100% and 55% on a 1.4 s loop while the load is unfinished.
- 100%: the light wraps the end caps on a 0.18 s spring.
- Load start: fades in over 0.3 s. Reset: fades out over 0.25 s.
- No touch response: the bar is a status display, not a button.
- Target: 60 fps, and 120 fps on ProMotion devices.

## Accessibility

- VoiceOver: one element. The label is the bar's content, or "Loading" if there's none. The value is "Not started" or a percentage, updated at most once a second.
- **Reduce Motion:** progress steps with short crossfades. No springs, no pulse.
- **Reduce Transparency / Increase Contrast:** no glow; the line becomes a solid 2pt stroke.
- Works in light and dark mode. The bar draws no text of its own and grows with content that uses Dynamic Type.

## Demo app

One screen: a background and Safari's bottom bar, with the bar as the address field.
- **Reload** runs a realistic load: bursts, a stale lower value, a stall, then a quick finish.
- **More (⋯)** opens options for the background (Night, Day or Flat), light and dark mode, Reduce Motion, Reduce Transparency and Increase Contrast.

Xcode Previews show each state for comparison with the Figma frames.

## Out of scope (v1)

- Indeterminate, success and failure states (built, then cut)
- Web version
- Fallback for iOS versions before 26
- Circular or ring variant
- Other sizes
- macOS, watchOS, visionOS

## Definition of done

- [x] Both states and their transitions work, including interrupted transitions
- [x] Matches the Figma design in layout and size
- [ ] Smooth on a physical device under rapid and irregular updates
- [ ] VoiceOver, Reduce Motion and Reduce Transparency verified by hand with the system settings
- [x] Demo app and previews complete
- [x] README with a short screen recording, install instructions and API example
- [x] `DECISIONS.md` filled in
