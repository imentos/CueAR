# Next Steps Detailed

1. Replace placeholder reference object loader with actual captured cue ball.
2. Use `AnchorStabilityHeuristic` output for `updateAnchorIsStable` instead of always true.
3. Inject drag-adjusted `contactPoint` into `MarkerRenderer.update` each frame.
4. Implement lost grace period timer (0.5s) before signaling `signalAnchorLoss()`.
5. Add thermal adaptation logic.
6. Add privacy/about view text.
7. Acceptance scenario run.
