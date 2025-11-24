# CueStick AR Cue Ball Trainer – Implementation Blueprint

This blueprint translates `Spec.md` into an ordered execution plan with phased milestones and granular steps. Each step is sized for safe incremental implementation.

## Phase Overview
1. Foundations & Project Structure
2. Core Math & Models
3. State Machine & Controller Logic
4. AR Session & Object Anchor Integration
5. Marker Rendering & Smoothing
6. Interaction (Contact Point Adjust)
7. Anchor Loss & Recovery UX
8. Performance & Thermal Adaptation
9. Debug Telemetry (Optional)
10. Final Integration & Acceptance Sweep

---
## 1. Foundations & Project Structure
Purpose: Ensure clean organization for future extensibility.
Steps:
1. Confirm folders: `AR/`, `State/`, `Models/`, `Rendering/`, `Interaction/`, `UI/Views/`, `Util/`.
2. Add placeholder Swift files (empty types) for major components:
   - `TrainerController.swift`
   - `BallModel.swift`
   - `ContactPointModel.swift`
   - `EMAPoseFilter.swift`
   - `MarkerRenderer.swift`
   - `ScanningView.swift`, `PracticeView.swift`, `LostOverlayView.swift`
3. Info.plist: verify `NSCameraUsageDescription`. (ARKit does not need explicit permission key beyond camera.)
4. Confirm deployment target (iOS 17 or chosen baseline).
5. Add configuration struct `AppConfig` with constants (e.g., stability frame count, jitter alpha).

Acceptance: Project builds with placeholder files; no runtime logic yet.

---
## 2. Core Math & Models
Purpose: Implement ball parameters, spherical contact point math, smoothing utilities.
Steps:
1. `BallModel`: radius constant (0.028575 m), anchor transform placeholder.
2. `ContactPoint` spherical representation (theta, phi as `Float`). Provide defaults (front-center).
3. Conversion functions: spherical→cartesian local, world transform application.
4. Visibility clamp (prevent theta beyond visible hemisphere).
5. `EMAPoseFilter`: position smoothing.
6. Simple unit usage demo in a temporary test harness (manual).

Acceptance: Functions compile and return expected numeric ranges.

---
## 3. State Machine & Controller Logic
Purpose: Manage scanning, locking, and lost states independent of AR.
Steps:
1. Define `TrainerState` enum.
2. `TrainerController`: properties for state, stability frame counter, timestamps.
3. Methods: `processAnchorFrame(stable: Bool)`, `transition(to:)`, `handleLoss()`, `attemptReacquire()`.
4. Stability gating logic based on consecutive stable frames threshold (e.g., 30).
5. Lightweight notification approach (closure callbacks) for state changes.

Acceptance: Controller transitions correctly when simulated with mocked stable frames and loss events.

---
## 4. AR Session & Object Anchor Integration
Purpose: Detect cue ball using `ARObjectAnchor` and feed pose to controller.
Steps:
1. Load `ARReferenceObject` from bundle (asset placeholder name `CueBall.referenceobject`).
2. Configure `ARWorldTrackingConfiguration` with `detectionObjects`.
3. Create `ARSessionManager` (delegate handling added/updated/removed anchors).
4. Identify cue ball anchor by reference object name or metadata.
5. On anchor update: compute stability boolean (pose continuity) and forward to `TrainerController`.
6. Grace period for loss: start timer when anchor absent.

Acceptance: Logging shows scanning→locked transition when anchor appears in a controlled environment.

---
## 5. Marker Rendering & Smoothing
Purpose: Visualize contact point marker attached to ball.
Steps:
1. Choose API: SceneKit or RealityKit (MVP pick SceneKit for simplicity).
2. Create `MarkerRenderer`: holds reference to ball anchor node.
3. Implement `updateAnchorPose(transform)` applying EMA smoothing on position (not rotation initially).
4. Create marker node: disc (cylinder with minimal height) or flat geometry always facing camera.
5. Placement: compute local position from spherical angles each frame.
6. Integrate with `PracticeView` container.

Acceptance: Marker appears and updates logically when spherical angles changed manually.

---
## 6. Interaction (Contact Point Adjust)
Purpose: Allow user to reposition marker on ball surface.
Steps:
1. Gesture recognizer (drag) on `PracticeView`.
2. Convert drag delta to tangent plane vector at current contact point.
3. Recompute (theta, phi) from adjusted vector; apply clamp.
4. Provide UI affordance to enter/exit adjust mode (button toggling minimal overlay panel).
5. Visual feedback: highlight marker while dragging.

Acceptance: User drag moves marker within front hemisphere; no jitter or inversion.

---
## 7. Anchor Loss & Recovery UX
Purpose: Handle anchor disappearance gracefully.
Steps:
1. Detect loss event from controller (`state == .lost`).
2. Show `LostOverlayView` with message and Retry button.
3. Retry triggers session reconfiguration or simply resets controller state to scanning.
4. Auto-retry timer every 1s if still lost.
5. Hide marker during lost state.

Acceptance: Removing ball (or simulating loss) triggers overlay; returning ball resets to locked state.

---
## 8. Performance & Thermal Adaptation
Purpose: Maintain responsiveness under load.
Steps:
1. Frame timing: `CADisplayLink` to measure FPS (moving average).
2. Thermal monitoring: observe `ProcessInfo.processInfo.thermalState` changes.
3. Adaptation: if thermal state ≥ serious → reduce marker update frequency (skip every other frame).
4. Provide internal toggles in `AppConfig`.

Acceptance: Manual thermal state injection (debug) reduces update frequency; logs note adaptation.

---
## 9. Debug Telemetry (Optional)
Purpose: Support tuning while avoiding release overhead.
Steps:
1. `PerformanceStats` struct updated each frame.
2. Debug panel overlay (only in DEBUG) showing: FPS, state, stability frames, thermal state.
3. Logging wrappers gated by debug flag.

Acceptance: Debug panel visible in development builds; absent in release.

---
## 10. Final Integration & Acceptance Sweep
Purpose: Wire all components and ensure spec compliance.
Steps:
1. Root `ContentView`: orchestrates scanning/practice/lost views based on controller state.
2. Pass anchor updates from `ARSessionManager` → `TrainerController` → `MarkerRenderer`.
3. Add About/info section with privacy statement.
4. Run end-to-end manual scenarios: detection, adjustment, loss/reacquire, thermal adaptation.
5. Clean up unused placeholders; confirm minimal warnings.
6. Prepare distribution checklist: permission key, asset inclusion, build settings.

Acceptance: Scenario tests pass; performance holds near target; privacy text present.

---
## Dependency Graph (Simplified)
ARSessionManager → TrainerController → MarkerRenderer
TrainerController → State changes → UI Views
ContactPointModel + EMAPoseFilter → MarkerRenderer math
AppConfig → multiple modules

---
## Risk Notes & Mitigations
- Anchor reliability: Ensure high-quality reference object; add stability gating.
- Gesture complexity: Keep front hemisphere only to avoid confusion.
- Thermal throttling: Early detection with display link + system thermal state.
- Asset scale mismatch: Validate reference object real-world dimensions.

---
## Extension Hooks (Future)
- Add Vision fallback pipeline behind feature flag.
- Additional overlays: spin ring, aiming line layers stacked in `MarkerRenderer`.
- Persistence: store last contact point configuration.
- Analytics opt-in: session duration, adjustment counts.

---
## Implementation Checklist Quick View
[ ] Foundations
[ ] Math & Models
[ ] State Controller
[ ] AR Integration
[ ] Rendering & Smoothing
[ ] Interaction
[ ] Loss & Recovery
[ ] Performance Adaptation
[ ] Debug Telemetry
[ ] Final Integration

---
End of Blueprint.
