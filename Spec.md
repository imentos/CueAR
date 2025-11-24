# CueStick AR Cue Ball Practice Trainer – Developer Specification

## 1. Goal & Summary
Provide an iOS ARKit-based training aid that overlays a virtual contact point marker onto a real physical cue ball so players can practice aiming and cue tip strike placement when they do not own a specialized practice ball.

## 2. Scope (MVP)
In-Scope:
- ARKit world tracking + object detection via `ARObjectAnchor` using a captured cue ball USDZ.
- Single adjustable contact point marker rendered on ball surface.
- Automatic initial calibration + manual micro-adjust UI.
- High-performance rendering (target 60 fps) with adaptive fallback only under thermal stress.
- Anchor loss detection & recovery prompt.
- On-device processing only.
Out of Scope (MVP):
- Spin, aiming lines, ghost ball visualization.
- Multi-ball discrimination.
- Persistent world mapping between sessions.
- Cloud sync, analytics, user accounts.

## 3. Object Asset & AR Configuration
- Asset: High-quality USDZ of cue ball created using Object Capture (ensures correct real-world scale ~57.15 mm diameter).
- Configuration: `ARWorldTrackingConfiguration` with `detectionObjects = [ARReferenceObject]` referencing the captured ball.
- Plane detection not strictly required for marker placement (ball anchor provides pose) but may be enabled for future features.
- Session Options: `isLightEstimationEnabled = true` to optionally modulate marker shading (future).

## 4. Physical Setup Assumptions
- Device laid flat (or near-flat) on pool table behind cue ball along shot line.
- User can reposition before detection; once marker displayed, device expected to remain relatively still.
- Variable distance & slight angle tolerated; system does not rely on fixed mount.

## 5. Accuracy & Robustness Targets
- Positional Center Error: Target ≤5 mm (Stretch ≤3 mm).
- Rotational (yaw) Error: Target ≤3° (Stretch ≤2°).
- Frame-to-frame Jitter (σ): Target ≤2 mm.
- Initial Lock Acquisition Time: Target ≤2 s (Stretch ≤1 s).
- Update Latency: Target ≤80 ms (Stretch ≤40 ms).
- Valid Lock Uptime: ≥95% (Stretch ≥98%).
- Occlusion/Anchor Loss Recovery: ≤1.5 s (Stretch ≤0.8–1.0 s).

## 6. Calibration Workflow
1. Auto-calibration: First successful `ARObjectAnchor` for cue ball triggers marker placement using anchor transform.
2. Fine Adjust: User taps "Adjust" → UI overlay provides small translation (XY on surface) & rotation (around local normal) nudge controls; confirm saves offsets.
3. Auto Recalibration Conditions:
   - Anchor removed/lost.
   - ARKit reports low tracking quality (e.g., `trackingState` not normal for > threshold duration).
4. Manual Recalibration: User can press "Reacquire" when suspect misalignment.

## 7. Practice Pattern Feature (MVP)
- Contact Point Marker: A small disc (e.g., semi-transparent ring + dot) projected on ball surface.
- Adjustable Position: User drags marker; drag converts screen delta → spherical coordinates (θ, φ) on ball.
- Constraint: Prevent marker from wrapping beyond horizon (limit to visible hemisphere relative to camera).

## 8. Tracking & Update Pipeline
Sequence:
1. Session Config & Start.
2. ARKit delivers frames + anchors.
3. When cue ball `ARObjectAnchor` appears: store reference; compute contact point world position using anchor's transform + sphere radius * normal.
4. Optional smoothing: Light EMA on anchor pose (position only) to reduce micro jitter.
5. Render contact point marker using SceneKit or RealityKit aligned to ball surface.
6. Monitor anchor presence; on loss → transition to recovery state.

Pseudo Interfaces:
```swift
enum TrainerState { case scanning, locked, lost }
struct ContactPoint { var theta: Float; var phi: Float } // spherical angles
protocol MarkerRenderer { func updateBallAnchor(_ anchor: ARObjectAnchor) }
```

## 9. Performance & Power Strategy
- Target 60 fps rendering; anchor updates on each frame.
- Thermal Monitoring: If system thermal state escalates (e.g., `.serious`), reduce marker update frequency to 30 fps while keeping ARSession running.
- Resolution: Keep full camera resolution; downscale only if sustained thermal warning for >30 s.
- Budget: Marker logic < 1 ms/frame; pose smoothing < 0.2 ms.

## 10. UX Flow
States:
1. Scanning View: Live camera + subtle hint text: "Position phone near cue ball." Spinner indicates object loading/scan.
2. Transition: First stable anchor (e.g., present ≥0.5 s) → fade to Practice View.
3. Practice View: Ball with marker; one-time tooltip: "Drag to adjust contact point." Adjust button & Reacquire button.
4. Lost State: Overlay dims, message "Ball lost – Reacquire" + Retry button (auto retry countdown).
Exit: Top-right X returns to landing or closes session.

## 11. Edge Case & Failure Handling (Anchor Loss)
- Detection: Absence of cue ball anchor for >0.5 s triggers lost state.
- Recovery: Attempt automatic re-detection every 1 s; manual Retry forces immediate scan restart.
- Marker Freeze: Last known marker position retained but hidden (prevent stale overlay confusion).

## 12. Security & Privacy
- Only standard camera permission in Info.plist.
- Explicit About/Settings text: "All processing occurs on-device. No images or tracking data are uploaded.".
- No analytics, logging limited to console (debug builds only).

## 13. Data Structures & Transforms
Cue Ball:
```swift
struct BallModel {
    let radiusMeters: Float // ~0.028575
    var anchorTransform: simd_float4x4
}
```
Contact Point World Position Calculation:
```swift
func contactPointWorld(anchor: simd_float4x4, cp: ContactPoint, radius: Float) -> simd_float3 {
    // Convert spherical angles to local unit vector (ball space)
    let x = sin(cp.theta) * cos(cp.phi)
    let y = sin(cp.theta) * sin(cp.phi)
    let z = cos(cp.theta) // assuming anchor local +Z toward camera adjustment if needed
    let local = simd_float3(x, y, z) * radius
    return (anchor * simd_float4(local, 1)).xyz
}
```
Smoothing (EMA):
```swift
struct EMAPoseFilter {
    var alpha: Float = 0.15
    var last: simd_float3? = nil
    mutating func apply(_ p: simd_float3) -> simd_float3 {
        guard let l = last else { last = p; return p }
        let v = l + alpha * (p - l)
        last = v; return v
    }
}
```

## 14. State Machine
```swift
class TrainerController {
    private(set) var state: TrainerState = .scanning
    func handleAnchor(_ anchor: ARObjectAnchor) {
        switch state {
        case .scanning:
            // verify stability duration then -> .locked
        case .locked:
            // update marker
        case .lost:
            // ignore until reacquire attempt
        }
    }
    func handleAnchorLoss() { state = .lost }
    func attemptReacquire() { state = .scanning }
}
```
Stability gating: require N consecutive frames (e.g., ≥30) with same anchor identifier before transition to locked.

## 15. Marker Adjustment Interaction
- Drag gesture: screen delta projected onto tangent plane at current contact point then re-normalized to sphere surface; converted back to spherical angles.
- Limits: clamp θ to visible hemisphere (θ ∈ [0, π/2 + margin]).

## 16. Metrics (Internal Debug)
- Frame rate (display link).
- Anchor stability frames count.
- Reacquisition attempts.
- Thermal state transitions.
(Disabled in release unless debug flag set.)

## 17. Risks & Mitigations
| Risk | Mitigation |
|------|------------|
| Uniform surface may reduce ObjectAnchor reliability | Ensure high-quality capture with slight microtexture; use consistent lighting during capture |
| Thermal throttling on older devices | Adaptive refresh reduction; optional resolution drop |
| User moves phone slightly after lock | Provide Reacquire button; future enhancement: IMU-based motion detection |
| False anchor loss due to transient ARKit glitch | Require short grace period (0.5 s) before lost state |

## 18. Future Roadmap (Post-MVP)
- Spin ring visualization (english zones).
- Aiming line with ghost ball projection.
- Fractional hit sectors overlay.
- Vision-based fallback tracking (circle/sphere fit) when anchor lost.
- Multi-ball differentiation (color classifier).
- Persistent session mapping & user pattern presets.
- Analytics (opt-in) for practice history.

## 19. Acceptance Criteria / Test Cases
1. Detection & Lock: Place ball, asset recognized ≤2 s.
2. Marker Accuracy: Drag marker; remains stable with <2 mm jitter.
3. Anchor Loss Handling: Remove ball → lost state within 0.5–1.0 s; reintroduce ball → lock returns ≤2 s.
4. Performance: Maintain ≥55 fps average over 2 min on target device (e.g., iPhone 13+).
5. Thermal Response: Induce heat (long session) → marker update frequency drops gracefully when thermal state serious.
6. Privacy: No outbound network calls while in practice mode (verified via proxy).

## 20. Implementation Order (Recommended)
1. Object capture asset integration & session config.
2. Anchor detection & simple marker placement.
3. Stability gating & state machine.
4. Marker drag adjustment.
5. Anchor loss detection & recovery UI.
6. EMA smoothing & performance telemetry (debug).
7. Thermal adaptation.
8. Polish & acceptance test pass.

## 21. Minimal File Plan
- `CueAI/CueAR/TrainerController.swift` – State machine.
- `CueAI/CueAR/MarkerRenderer.swift` – Rendering logic.
- `CueAI/CueAR/ContactPointModel.swift` – Spherical math.
- `CueAI/CueAR/EMAPoseFilter.swift` – Smoothing.
- `CueAI/CueAR/Views/ScanningView.swift` – Onboarding & progress.
- `CueAI/CueAR/Views/PracticeView.swift` – Marker interaction.
- `CueAI/CueAR/Views/LostOverlay.swift` – Anchor loss recovery.

---
End of specification.
