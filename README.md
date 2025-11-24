# CueAR

Augmented Reality cue ball detection and training overlay app.

## Overview
CueAR uses ARKit object detection with a captured reference object (the cue ball) to locate and track the ball in real time. A translucent virtual sphere is rendered at the detected center, enabling practice overlays and potential future aim/strike guidance.

## Core Features
- ARKit object detection using `ARObjectAnchor` and a bundled `.arobject` resource group.
- Adaptive stability heuristic to transition from scanning to locked state.
- Restart detection button for when the cue ball moves substantially.
- Translucent state-colored virtual ball (yellow scanning / green locked / red lost).
- Optional debug overlay (state, tracking, stability delta, adaptive threshold, FPS).

## Architecture
Key modules:
- `ARSessionManager`: Configures and manages ARKit session, detection objects, resiliency (auto focus, optional plane detection, environment texturing) and restart logic.
- `TrainerController`: State machine (scanning → locked → lost) with stability frame gating and public restart.
- `AnchorStabilityHeuristic`: Collects frame-to-frame center deltas, exposes last delta and adaptive threshold.
- `MarkerRenderer`: SceneKit rendering of translucent sphere and (optionally) contact marker.
- `RootContentView`: SwiftUI orchestration: session view, practice views, debug panel, restart button.

## Folder Layout
```
CueAR/
  Blueprint.md          # High-level implementation blueprint
  Spec.md               # Functional specification & requirements
  README-progress.md    # Iterative progress log (historical)
  prompts.md            # Prompt fragments / notes
  CueAR/                # Xcode project root
    AR/                 # Session & detection management
    Models/             # Data models (BallModel, ContactPoint)
    State/              # State machine & stability heuristic
    Rendering/          # SceneKit rendering components
    UI/                 # SwiftUI views & wrappers
    Util/               # Filters, config
    Assets.xcassets/    # Reference object and app assets
```

## Prerequisites
- Xcode 15+ (iOS 17 SDK recommended)
- Device with A12 chip or later for reliable object detection performance (physical device; simulator cannot run object detection)
- Captured reference object of your cue ball added to `Assets.xcassets/CueBall.arresourcegroup`.

## Building & Running
1. Open `CueAR/CueAR.xcodeproj` in Xcode.
2. Ensure signing is set (Team, Bundle ID unique).
3. Deploy to a physical device.
4. On first launch hold device steady over the cue ball for initial detection; slowly orbit if needed.

## Usage Flow
1. App starts in SCANNING (yellow sphere) gathering stability frames.
2. Once position deltas are sufficiently stable, state transitions to LOCKED (green sphere).
3. If anchor removed / lost tracking, state becomes LOST (red sphere with dim scene).
4. Move the cue ball significantly? Tap "Restart Detection" to reacquire in its new location.

## Restart Detection
Use the top-bar "Restart Detection" button. This:
- Clears stability sample history.
- Resets state to SCANNING.
- Restarts AR session with detection objects.

## Configuration Flags (ARSessionManager)
You can modify before calling `start()`:
- `enablePlaneDetection` (Bool) – horizontal plane detection for more feature points (default true)
- `enableEnvironmentTexturing` (Bool) – improves lighting consistency (default true)
- `autoRestartIfNoAnchorSeconds` (Double) – auto retry if no anchor detected (default 12)

## Troubleshooting
| Issue | Suggestions |
|-------|-------------|
| Object not detected | Check reference object quality; diffuse lighting; hold device steady; ensure resource group name matches. |
| Flickering between locked/lost | Stability threshold too low; adjust `stabilityThreshold` in `TrainerController` init or improve lighting. |
| Slow initial detection | Reduce movement, ensure plane detection on stable surface, restart session. |
| Alignment feels off | Re-capture reference object centered; remove reflective hotspots. |

## Extending
Planned enhancements:
- Aim guidance overlay (predictive strike lines).
- Persistent user configuration (preferred stability threshold, restart timeout).
- Thermal / performance adaptation (dynamic frame sampling).
- Offline vision fallback (sphere segmentation for approximate center if anchor lost).

## Contributing
1. Fork & clone repository.
2. Create feature branch: `git checkout -b feature/my-enhancement`.
3. Make changes, add tests or validation logs.
4. Open Pull Request referencing spec section if altering behavior.

## License
See root repository license (TBD). Add an explicit LICENSE file if distributing publicly.

## Acknowledgements
Built with ARKit, SceneKit, SwiftUI. Adaptive stability inspired by smoothing/filter techniques in real-time tracking.

---
For capture tips or advanced calibration, refer to `Spec.md` and `Blueprint.md`.
