# ADR 0001 — Web platform over Flutter/Dart

- Status: Accepted
- Date: 2026-04-26

## Context

NuinTalker began as a Flutter/Dart Android app for 7–10" tablets. Over several months of iteration, two structural problems emerged:

1. **Tablet screen size.** Iris movement of ~1° maps to only a few pixels on a 9" screen. Recent commits in the Dart code base (`apply screen bounds before Kalman/EMA smoothing`, `balance tracking sensitivity`, `reduce false mouth selection triggers from breathing`) and abandoned untracked files (`joystick_*`, `app_state_old.dart`) all show the team fighting an unwinnable fight against pixel density per degree of gaze. Dwell already became the de-facto primary selector after blink and mouth selection proved unreliable.
2. **Native platform glue.** MediaPipe inference required a Kotlin platform channel into `lib/services/movement_tracker_service.dart`. This added platform-specific build complexity for what is fundamentally a single-screen, camera-driven tool.

## Decision

Rewrite as a single-page web app for **laptops** with a central built-in webcam. Distribute as an installable PWA.

## Consequences

**Wins:**
- Bigger screens (13–16") give 4–6× more pixels per gaze degree than a 9" tablet.
- Browsers expose `getUserMedia` and Web Speech API directly; no native bridge.
- MediaPipe Tasks for Web matches the Android FaceMesh quality.
- AC-powered laptops remove the battery-driven frame skipping that the Dart app needed.
- One distribution channel (a URL) replaces Play Store + manual sideloading.

**Losses (accepted):**
- Tablets are no longer supported. The screen-size problem doesn't disappear by changing platform; we explicitly choose laptop as the target form factor.
- Phones aren't supported either, for the same reason.
- iOS Safari Web Speech voice quality is weaker than Chrome/Edge — we accept Chrome and Edge as first-class and treat Safari as unsupported.

**The old Dart code** is preserved at the `v0-dart-archive` git tag and the `archive/dart` branch. It is recoverable but not maintained.

## Alternatives considered

- **Continue with Dart but change form factor.** Rejected — you'd still wrestle the same native-bridge complexity for no marginal benefit over a browser.
- **Native macOS/Windows app.** Rejected — distribution is much heavier; a PWA gives the same offline-install behaviour.
- **Electron.** Rejected — adds 100+ MB of Chromium runtime for capabilities we already have via the browser itself.
