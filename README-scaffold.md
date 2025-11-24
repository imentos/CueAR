# CueAI CueAR Scaffold

Initial scaffolding generated:
- State: TrainerState, TrainerController
- Models: BallModel, ContactPoint + math
- Rendering: MarkerRenderer (SceneKit)
- Views: ScanningView, PracticeView, LostOverlayView, RootContentView
- AR: ARSessionManager (placeholder reference object loader)
- Util: EMAPoseFilter, AppConfig

Next steps:
1. Integrate actual `ARReferenceObject` for cue ball (update loader).
2. Implement stability gating (real heuristic) rather than always true.
3. Add drag gesture for contact point adjustment.
4. Handle lost grace period timing.
5. Thermal adaptation & performance metrics.
6. Privacy about text & minor UI polish.
