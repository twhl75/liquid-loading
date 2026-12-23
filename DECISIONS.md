# Decisions

Notable decisions, trade-offs and dead ends from building the Liquid Glass
progress bar, each with a line on *why*. Raw material for the case study.

Figma source: `liquid-glass-loading`, frame *Safari glow loading line* (node
14:2), now on the file's Archive page. The Dark 90% frame (24:370) and the Light
frame (24:519) were the main visual references.

"The brief" below means the [original PRODUCT.md](https://github.com/twhl75/liquid-loading/blob/b661953/liquid-loading/PRODUCT.md),
written before the build. The current [PRODUCT.md](liquid-loading/PRODUCT.md)
describes what shipped.

---

## What Figma actually shows

- **The bar isn't a standalone bar.** The design puts the loading treatment on
  Safari's URL field: a 48pt Liquid Glass capsule, 232pt wide in a 402pt
  layout, with a page glyph, "apple.com" (SF Pro Medium 17) and a reload glyph.
  Progress is a **1pt filament riding the bottom rim** with **light rising into
  the glass** behind it.
- **Layer order:** glyphs → filament → glass lens → glow → glass fill. The glow
  sits *under* the lens, so the glass frosts and refracts it.
- **Two horizontal masks.** The filament is full strength up to its head and
  fades out over the last 22pt. The glow reaches 16pt past the head and fades
  over 62pt. The filament only shows on the bottom ~24% of the rim, so it dies
  away a quarter of the way up each end cap.
- **Progress frames:** 8 / 35 / 62 / 90 / 100%, each in Dark and Light.
- **Not designed:** success, failure, indeterminate, other sizes, labels or
  percentages. I asked about each gap before writing code. The three missing
  states were then built and later cut (see *Scope change*).

## Scope and API

| Decision | Why |
|---|---|
| **The component is the capsule with a content slot**: `LiquidGlassProgressBar(state:) { content }`, with an `EmptyView` init for a bare bar. | The design is the light *on* a glass control, not a separate track. A slot lets the demo rebuild the Safari field exactly while the bar stays generic. Chosen with the user. |
| **Two states: `idle` and `loading(progress:)`.** | The brief proposed five. Indeterminate, success and failure were cut after they were built (see *Scope change*). One value still describes the whole bar. |
| **Progress is clamped**: NaN and −∞ → 0, +∞ → 1, else `0...1`. | The brief requires clamping. NaN needs special handling because `min`/`max` pass it through. |
| **Tint comes from the environment** (`.tint(_:)`). No custom colour modifiers. | The brief asks for standard environment values. Every Figma tint pair turned out to follow one rule (see *Colour*), so one tint is enough. |
| **One size; `controlSize` is not read.** Fills the offered width, 48pt tall, taller only if the content needs it. | Figma has a single size. Inventing small/large variants without a design would be guesswork. The height grows with Dynamic Type content rather than clipping it. |
| **`.progressViewStyle(.liquidGlass)` adapter** (stretch goal, shipped). | A cheap way to drop the look into existing `ProgressView` code. A `ProgressView` without a value shows plain glass, since the bar has no indeterminate treatment. |
| **Interactive glass stays off.** The bar uses `.regular`, not `.regular.interactive()`. | The brief makes it optional and off by default. The bar is a status display: in Safari the *field* is the button, and that's the caller's job. A progress indicator that reacts to touch suggests it can be pressed. The demo's round buttons use interactive glass, where it belongs. |

## Rendering

| Decision | Why |
|---|---|
| **Glass is native `.glassEffect(.regular, in: Capsule())`.** No blur or gradient stand-in. | Hard requirement. Everything else is light drawn *around* the real material. |
| **Glow goes in `.background` after `.glassEffect`. Filament goes in `.overlay`.** | Mirrors Figma's layer order: the glass refracts and frosts the glow beneath it, so the light reads as being *inside* the glass, and the filament sits crisp on the rim. Light mode also repeats part of the glow on top of the glass (see *Colour*). |
| **Progress is drawn with masks, not by resizing shapes.** The filament is a full-rim `Capsule().strokeBorder`, masked horizontally (head + 22pt feather) and vertically (bottom of the rim only). | Matches Figma's construction exactly. The stroke follows the true capsule curve into the end caps, and moving a mask edge is cheaper and smoother than rebuilding a path every frame. |
| **No `GlassEffectContainer` / `glassEffectID`.** | The brief asks for them *where the glass changes shape*. In this design it never does: every state is the same capsule, and only the light changes. A container would add cost and do nothing. |

## Motion

The bar runs on its own small engine (`GlowEngine`) driven by
`TimelineView(.animation)`. It does not use SwiftUI animations.

**Why a custom engine.** The bar needs several guarantees at once that implicit
animations don't give together:

- the glow trails the filament head;
- within one load, nothing ever runs backwards, even if a stale value arrives;
- progress never overshoots the real value;
- a reset fades the light out in place instead of running it back to zero,
  and a new load can arrive mid-fade;
- an unfinished load pulses, so it always looks like it's working.

Every animated value is a small spring or ease that moves toward a *target*, and
a new state only changes targets. A new state can therefore arrive
mid-transition with no jump. It's also deterministic: the unit tests step it with
`advance(by:)` and check the guarantees above directly.

**Cost of that choice:** the view body runs every frame while something moves.
This is handled by cadence (see *Performance*).

### Final numbers

All values live in `Motion.swift`.

| Value | The brief's start | Final | Why |
|---|---|---|---|
| Fill spring | response ≈ 0.4 s, damping ≈ 0.85 | **0.35 s, critically damped (ζ = 1)**, and the value is clamped at its target | Figma's motion note says *critically damped ≈ 0.35 s*. A 0.85 damping still overshoots by ~0.6%, which breaks the "never past the real value" rule. ζ = 1 can't overshoot, and the clamp covers numerical error. |
| Glow trail | – | **0.42 s spring** behind the 0.35 s head | Figma notes a ~40 ms lag. A slightly slower spring gives that lag *and* smears big jumps forward like light, which a fixed delay doesn't. |
| Pulse | after 0.6 s without progress, the glow breathed ±8% on a 1.6 s loop | the glow **pulses between 100% and 55% on a 1.4 s loop** for the whole load, blended in over 0.5 s as the load starts and out as it reaches 100%. Each load's first cycle starts at full glow. | Added on request (7 December 2026) to replace the stall breathing, which was too faint to notice and only showed on a stall. Only the glow pulses: the filament is the progress readout, so it stays steady and its contrast never dips. A full bar holds still, since nothing is left to wait for. Measured in the simulator (dark, Flat): the glow swings from about 100% to 59% at a ~1.45 s period. |
| 100% | – | caps wrap on a **0.18 s** spring once the head reaches **97%**, then hold | Figma's 100% frame lights the whole rim. Starting the wrap just before the end lets the run-in flow into it. |
| Load fade-in | – | **0.3 s** | The light eases in as a load starts rather than popping on. |
| Reset (any → idle) | – | **0.25 s** fade out, then clear | Running the fill backwards to zero would break the "never backwards" rule visually. |

## Scope change: indeterminate, success and failure cut

The first build had all five states from the brief. Figma designs none of
indeterminate, success and failure, so each was decided with the user:

- indeterminate was a short segment gliding back and forth along the rim;
- success wrapped the caps, gave the glass a small settle pulse and faded to
  plain glass (Figma's *Complete* note);
- failure drained the glow and froze the filament red and dashed where the
  load stopped, so it read without colour.

On 3 December 2026 the user cut all three. **The bar now has only `idle` and
`loading(progress:)`.** What that changed:

- **The end of a load is the caller's call.** At 100% the light wraps both caps
  and holds. Setting `.idle` fades it out, which is how the demo finishes every
  load and how Safari behaves.
- **No announcements.** VoiceOver still reads the value ("Not started",
  "42%"); there's no completion or failure to announce.
- **Gone from the engine:** the completion phases, settle pulse, sweep clock,
  failure colour and dashes. The engine shrank by over a third, and every remaining
  guarantee is still tested.

## Colour

- **One tint drives everything.** Figma's three tint pairs (Accents/Blue #0091FF
  / #5CB8FF, page tint #FF5C8D / #FF97B6, warm #FF6A3D / #FFA083) all follow the
  same rule: the lighter line colour is the base mixed **36% toward white**. The
  bar derives the light colour itself, so any `.tint` works.
- **The mix is done by compositing**: tint, then white at 36% opacity on top. A
  `TintShapeStyle` can't be resolved to a concrete colour (`Resolved == Never`),
  so colour maths was not an option. Compositing gives the identical result
  without breaking tint inheritance.
- **Dark:** deep glow in the tint lifted **15%** toward white, blended **Plus
  Lighter**, a 2pt bloom, and a 1pt filament in the lifted colour so it reads as
  emissive. This is Figma's Dark frame, except that Figma's glow is the plain
  tint. The 15% came in on 5 December 2026 with the light-mode changes below.
- **Light: part of the glow sits on the glass** (5 December 2026, after two
  rounds of review). Light mode never looked on par with dark, so I measured both on
  the Flat background (pure black and pure white) in CIELAB, against the
  same bar at idle:

  | 10pt above the line | Dark | Light, glow under glass only | Figma Light |
  |---|---|---|---|
  | Hue | 266° | **231° (cyan)** | 250–254° |
  | Chroma | 27 | 19 | 22–25 |
  | Strength (ΔE vs idle) | 32 | 21 | — |

  The cause is the glass. Even the pure tint (#0088FF) under light glass came
  out at hue 231° and L 89: the glass lifts what's beneath it toward white, and
  once blue clips, red and green keep rising, which turns it cyan. A denser glow
  barely changes that, and it flattened into a band with a step at the line.

  Light mode now:
  - repeats **35% of the glow on top of the glass, under the content**
    (`glowOnGlass`). It isn't processed by the glass, so it keeps the tint's hue.
    The part under the glass still gives the refraction;
  - uses **dark mode's rise shape**: clear in the top quarter, 0.38 at 62% of
    the height, 0.8 at 86%, 0.85 at the rim. An earlier version that started
    the rise at 8% filled the whole pill and felt overwhelming next to dark;
  - draws the glow in a deeper colour (tint lifted **15%**, not 36%), with a
    softer core (0.25);
  - uses a **2pt bloom in the tint itself** (blur 1.5, 0.7 opacity) to blend
    the glow into the line.

  Result at 62%:
  - **Top quarter:** within 0.1 of peak strength, as in dark.
  - **Mid-height:** within 0.05 of dark's profile.
  - **Peak:** ΔE 32 against dark's 32.
  - **Hue:** 243–254°, matching Figma.
  - **Chroma, top to bottom:** 9 / 19 / 27 / 31 against dark's 11 / 21 / 27 / 28.

  The only remaining difference is the last 6pt, which run slightly stronger than
  dark into the line.
- **Light-mode line: the tint itself, not the lifted colour** (changed 4 December
  2026 after review). Figma draws the light-mode line in #5CB8FF. In the app it
  sat on a glow of almost the same blue: about **1.3:1** against the glass just
  above it, so the line barely separated from the light. Apple's system colours
  already ship a darker light-mode variant for contrast on light surfaces
  (systemBlue is #0088FF in light mode, #0091FF in dark), and lifting toward
  white undoes that. With the tint unlifted the line measures about **2.5:1**
  against unlit glass. Right at the line the reshaped bloom blends into it on
  purpose, so contrast with the glow just above it is lower (about 1.8:1);
  what separates the line from the light is the gradient, not a step. That's still under the
  WCAG 3:1 guideline for non-text graphics. Reaching 3:1 would take a colour darker
  than the tint, which stops matching the app's accent. The bar's value is also
  exposed to VoiceOver, so the line isn't the only channel. Dark mode keeps the
  lifted line: there, lighter means more contrast.
- **The code deliberately departs from Figma's colours in three places:** the
  dark glow's 15% lift, the light-mode glow and the light-mode line.
- **The filament layer is clipped to the capsule.** The bloom is a blurred
  stroke, and the blur spread about 2pt past the glass edge, showing as a blue
  smudge under the end caps. Clipping keeps all the light inside the glass.

## Accessibility

| Setting | Behaviour | Why |
|---|---|---|
| VoiceOver | One element. **Label:** the content (e.g. "apple.com"), or "Loading" when there's none. **Value:** "Not started" or a percentage such as "42%". | As specified. Combining children means the domain and the progress are read together, like in Safari. |
| VoiceOver throttling | The percentage updates at most **once a second**, with a trailing update so the final value always lands. 100% is reported at once. `.updatesFrequently` is set only while loading. | The brief: don't flood VoiceOver. One second keeps up with real loads without chattering. |
| Reduce Motion | The head **steps** to the new value and the new stretch **fades in over 0.15 s**. No pulse. At 100% the caps light at once. | Matches Figma's "crossfades only" note: no springs, no looping motion. |
| Reduce Transparency / Increase Contrast | **Glow off. The filament becomes a 2pt solid rim stroke in the tint itself** (no white lift). | From Figma's note. The glow depends on translucency, and a solid stroke stays legible on any background. I left the system's own adaptation of the glass alone, since that's the point of using the native material. |
| Light / dark | Separate palettes (see *Colour*). | |
| Dynamic Type | The bar draws no text. Caller content can grow, and the capsule grows with it (`minHeight` 48). | |

## Performance

- **Cadence.** The `TimelineView` has three speeds:
  - **paused** when nothing moves, so an idle bar costs nothing;
  - **30 fps** while only the pulse moves, which changes slowly enough that
    it looks identical;
  - **full rate** for any motion.

  A new state or setting always restarts it at full rate.
  **Why:** an early version of the demo showed 9 bars at once. Rendering them
  all every frame cost ~35% CPU in the simulator; with cadence it was ~17–20%.
  Today's demo shows one bar, but an app can still show several.
- **Frame steps are clamped to 1/20 s**, and springs integrate in 1/240 s
  sub-steps. A dropped frame or a paused timeline can't make a spring explode
  or jump, and motion is the same at 60 and 120 Hz.
- **120 Hz:** the demo app sets `CADisableMinimumFrameDurationOnPhone` so
  ProMotion devices can go above 60 fps. Apps using the package need the same
  key to get 120 Hz.

## Demo app

- **One clean screen, for recording** (simplified 6 December 2026, after review).
  It used to stack idle and five progress levels with replay buttons, four
  simulated loads, a scrubber and an appearance panel. Now it's a background and
  Safari's bottom bar:
  - **Reload** in the address field runs one load. It's the old "bursty"
    script with the stall moved from near the end to the middle (2 s at 53%),
    where it reads as a page waiting on a slow resource. It keeps the stale
    0.40 after 0.42, so the "never backwards" rule still shows, and the jump
    from 0.18 to 0.42. A finished load holds at 100% for 0.8 s, then goes idle.
  - **More (⋯)** opens a sheet with the background, mode and accessibility
    switches, so they're out of the frame while recording.
  - **Tint picker removed.** The demo is blue. The package still follows any
    `.tint`.

  The per-state views remain as Xcode Previews.
- **Three test backgrounds:** two photos (a lake by day and the same scene at
  night, supplied for the demo) and flat. The brief notes glass reads very
  differently over photos and flat colour. The earlier mesh-gradient stand-ins
  and the Blossom background were dropped. The published code swaps the two
  photos for gradients in similar colours, because the photos aren't ours to
  redistribute. The demo video was recorded with the photos.
- **In-app accessibility switches use SwiftUI's underscored environment keys**
  (`\._accessibilityReduceMotion`, `\._accessibilityReduceTransparency`,
  `\._colorSchemeContrast`). The public ones are read-only. These keys are used
  only in the demo and previews, never in the package.
- **The brief's burst example is a unit test, not a demo.** 0.10 → 0.15 → 0.90
  within 200 ms used to be its own load in the demo. The test for overshoot now
  covers it, and the demo's one load has a gentler burst.

## Tooling and project

- **Swift tools-version 6.2.** 6.0 rejects `.iOS(.v26)`.
- **The Xcode 27 `project.xcproj` format was edited with `xcrun xcodeproj`**
  (`pkg add-local`, `setting set`). Hand-written keys were silently ignored, so
  only the official CLI was reliable.
- **The 120 Hz key lives in a partial Info.plist** (`Config/DemoApp-Info.plist`),
  because there's no `INFOPLIST_KEY_` build setting for it. It's outside the
  synced source folder so it isn't copied in as a resource.
- **Tests use Swift Testing.** 10 engine tests cover clamping, monotonic
  progress, no overshoot under bursts, the 100% wrap, reset fade, a new load
  arriving mid-reset, the pulse (and that it stops at 100% and under Reduce
  Motion), and Reduce Motion. They drive the engine directly with simulated
  time, so they're fast and deterministic.

## Dead ends

- **Figma light-mode opacities as-is.** Too faint on native glass. Led to
  `lightGlassGain` (×1.7).
- **`lightGlassGain`.** Strong enough, but packed into the bottom few points,
  where the glass flattened it into a band with a hard edge.
- **A deeper, taller glow under the glass only.** Light glass still turned it
  pale cyan, and starting the rise at 8% of the height filled the whole pill.
  Led to `glowOnGlass` and dark mode's rise shape.
- **Every bar at full frame rate.** Fine for one bar, wasteful for a gallery.
  Led to cadence.
- **Measuring reset by filament opacity alone.** The first reset test failed
  because filament opacity snaps back to 1 when the bar clears. What the eye
  sees is opacity × the span's opacity, so the test measures that.
- **Hand-editing the new `.xcproj` format.** Keys I guessed were ignored without
  an error. Switched to `xcrun xcodeproj`.

## Still to verify on a device

Not possible from the simulator:

- **Smoothness at 60 and 120 fps** under rapid updates, on a ProMotion iPhone.
- **VoiceOver by hand:** reading and throttling.
- **The real system settings** for Reduce Motion, Reduce Transparency and
  Increase Contrast, including how the system restyles the glass itself. The
  in-app switches have been checked in the simulator; the system settings
  have not.
