# Liquid Glass Progress

A SwiftUI progress bar for iOS 26 built on Apple's native Liquid Glass. A 1pt
filament runs along the bottom rim of a glass capsule, and light rises into the
glass beneath it, the way Safari's address field shows a page loading.

<img src="Docs/gallery.png" width="720" alt="The demo app in dark mode: Safari's bottom bar halfway through a page load, with blue light rising into the glass address field">

**[Watch the demo (14 s)](Docs/demo.mp4)**. It shows one page load in dark mode
and the same load in light: progress arrives in bursts, stalls while the glow
pulses, then finishes and fades out. The video was recorded over two photos;
the demo app here uses gradients in their place.

- **Two states:** idle and loading. Progress eases toward each new value, the
  glow pulses while the load is unfinished, and returning to idle fades the
  light out.
- **Progress never moves backwards** within a load and never overshoots the real
  value, even with bursty or out-of-order updates.
- **Native glass:** `.glassEffect()`, with the glow drawn beneath it so the
  glass refracts it. Nothing imitates the material.
- **Any tint:** follows `.tint(_:)`, adapts to light and dark mode.
- **Accessible:** works with VoiceOver, with throttled value updates.
  It also follows Reduce Motion, Reduce Transparency and Increase Contrast.

## Requirements

- iOS 26 or later
- Package: Xcode 26 or later (Swift 6.2)
- Demo app: Xcode 27 (the project uses the new `.xcproj` format) and iOS 27.2
  or later
- No third-party dependencies

## Install

### Swift Package Manager

The package lives in [`Packages/LiquidGlassProgress`](Packages/LiquidGlassProgress).
Clone this repository, then add the package from that folder.

**In Xcode:** choose **File › Add Package Dependencies… › Add Local…**, pick
`Packages/LiquidGlassProgress`, and add the `LiquidGlassProgress` library to
your app target.

**In another package:** add it to `Package.swift`:

```swift
dependencies: [
    .package(path: "../LiquidGlassProgress"),
],
targets: [
    .target(name: "MyFeature", dependencies: ["LiquidGlassProgress"]),
]
```

When the package is published in its own repository, replace `path:` with
`url:` and a version.

### 120 Hz on ProMotion iPhones

iPhone apps are capped at 60 fps for custom animation unless they opt in. To
let the bar run at 120 Hz, add this key to your app's Info.plist:

```xml
<key>CADisableMinimumFrameDurationOnPhone</key>
<true/>
```

## Usage

```swift
import LiquidGlassProgress
import SwiftUI

struct DownloadBar: View {
    var state: LiquidGlassProgressState

    var body: some View {
        LiquidGlassProgressBar(state: state) {
            Text("apple.com")
        }
        .tint(.blue)
    }
}
```

Drive it by changing `state` as work progresses:

```swift
state = .loading(progress: 0.42)       // 0...1, clamped
state = .loading(progress: 1)          // light wraps both end caps and holds
state = .idle                          // fades out and resets for the next load
```

Pass every update straight through. The bar smooths them, ignores values lower
than one it has already shown, and never jumps. When the work is done, set
`.idle` (after a short pause at 100%, if you like) to fade the light out.

### Content

Anything in the trailing closure sits on the glass, padded 14pt from the ends.
That's how the demo builds Safari's field, with a page glyph, the domain and a
reload button. Leave it out for a bare bar:

```swift
LiquidGlassProgressBar(state: .loading(progress: 0.6))
```

The bar fills the width it's offered and is 48pt tall, taller if its content
needs more room.

### ProgressView

Existing `ProgressView`s can adopt the look:

```swift
ProgressView(value: download.fractionCompleted) {
    Text("apple.com")
}
.progressViewStyle(.liquidGlass)
```

A `ProgressView` with a value shows as loading; one without a value shows plain
glass.

### Appearance and accessibility

| Environment | What the bar does |
|---|---|
| `.tint(_:)` | Draws the filament and glow in the tint. A lighter colour for the glow (and the dark-mode line) is derived automatically. |
| Dark mode | Deep glow added with Plus Lighter, lifted filament. |
| Light mode | The same rise as dark, with part of the glow on top of the glass so light glass doesn't wash it out to cyan. Bloom and line in the tint itself for contrast. |
| VoiceOver | One element. The label is the content, or "Loading" if there's none. The value reads "Not started" or a percentage, updated at most once a second. |
| Reduce Motion | Steps with short crossfades, no springs, no pulse. |
| Reduce Transparency / Increase Contrast | No glow. The filament becomes a solid 2pt rim stroke. |

## Demo app

Open `liquid-loading.xcodeproj` and run the **liquid-loading** scheme on a
simulator or device with iOS 27.2 or later. The screen is kept clean for
recording: a background and Safari's bottom bar, nothing else.

- **Reload** (the arrow in the address field) runs a page load: irregular
  bursts, a stale lower value the bar ignores, and a two-second stall around
  the middle. The glow pulses throughout. It holds at 100%, then fades back to
  plain glass. Tapping reload mid-load starts over. With VoiceOver, reload is an
  action on the bar.
- **More (⋯)** opens the options: background (Night, Day or Flat),
  light/dark mode, and in-app switches for Reduce Motion, Reduce Transparency
  and Increase Contrast.

Background and mode can also be set at launch, e.g.
`-wallpaper plain -appearance light`. A launch argument overrides the picker
for that run.

Xcode Previews for each state, in both modes, are in
[`Previews.swift`](Packages/LiquidGlassProgress/Sources/LiquidGlassProgress/Previews/Previews.swift).

## Tests

```bash
cd Packages/LiquidGlassProgress
xcodebuild test -scheme LiquidGlassProgress -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

Use any simulator you have installed with iOS 26 or later.

The tests drive the animation engine with simulated time. They check clamping,
no backwards motion, no overshoot under bursts, the 100% wrap, reset, a new load
arriving mid-reset, the pulse, and Reduce Motion.

## Design notes

[`DECISIONS.md`](DECISIONS.md) records how the Figma design was read, the
final motion numbers and why each landed where it did, the states Figma didn't
cover and why they were later cut, and what still needs checking on a physical device.

## Licence

[MIT](LICENSE). The background photos visible in the demo video and still aren't
covered by it.
