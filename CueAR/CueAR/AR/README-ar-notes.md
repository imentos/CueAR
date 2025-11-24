# AR Notes

## Cue Ball Reference Object
The app expects a file `CueBall.arobject` bundled in the main app target. To create it:
1. Use Object Capture (macOS 13+ / RealityKit Object Capture) or Xcode's Object Capture workflow to scan the physical cue ball.
2. Ensure consistent diffuse lighting; introduce minimal microtexture (chalk speckle) if pure white surface reduces feature points.
3. Export the resulting reference object asset and rename to `CueBall.arobject`.
4. Drag the file into Xcode project (ensure "Add to targets" is checked for the app). It should appear in the build bundle.

Runtime loading occurs in `ARSessionManager.loadCueBallReferenceObject()` via bundle lookup.

## Stability
`AnchorStabilityHeuristic` is used to determine if anchor motion is below `linearThreshold` (default 1mm). Adjust threshold if jitter prevents lock.

## Loss Grace Period
Grace period (`AppConfig.lostGraceSeconds`) avoids transient anchor disappearance causing immediate lost state.

## Troubleshooting
| Symptom | Possible Cause | Action |
|--------|----------------|--------|
| "CueBall.arobject not found" | File not added to target | Check file inspector target membership |
| Frequent loss state | Overly strict stability threshold | Increase threshold or grace period |
| Never locks | Stability heuristic never true | Lower linearThreshold or temporarily bypass stability gating |
| High jitter marker | EMA alpha too high | Reduce `emaAlpha` in `AppConfig` |

## Future
- Add fallback Vision circle tracking when reference object unavailable.
- Consider adding secondary object for multi-ball scenarios.
