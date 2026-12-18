# Gridlock 1.1.1

Version 1.1.1 removes the circular intersection direction indicators and ongoing reservation arcs. Road arrows, car brackets, brief release pulses and jam warnings remain.

The current build implements global directional traffic control in four original angled voxel-style street layouts. One swipe releases all eligible groups heading in that direction. Cars obey safe intersection reservations and downstream capacity. The first three boards have clearance goals, and the fourth has endless escalating arrivals. Progress, per-level scores and preferences persist locally.

## Artifacts

The generated release directory is `build/release-1.1.1/`.

| File | Purpose |
| --- | --- |
| `macos/Gridlock.app` | Standalone universal macOS app, locally ad-hoc signed |
| `Gridlock-macOS.zip` | Archive of the Mac bundle |
| `ios/Gridlock.xcodeproj` | Generated native iPhone project |
| `ios/DerivedData/Build/Products/Release-iphoneos/Gridlock.app` | Unsigned arm64 native compilation |
| `screenshots/` | Authentic captures of four layouts, multi-crossing releases and the level picker |
| `verification/` | Release build logs and verification reports |

Use `python3 tools/build_release.py` with the pinned Godot 4.7.2 editor, matching export templates and Xcode. Earlier generated releases remain in their versioned directories. The project requires Apple signing for iPhone installation and normal external Mac distribution.

## Version 1.1.1 verification

39 model checks and 812 interaction checks passed. The four-level rendered smoke test passed on the compact portrait viewport. Fresh screenshots show the clear junctions and brief multi-crossing release pulses. Mac signature and ZIP verification passed and the unsigned iPhone Release build succeeded.

## Automated evidence from 1.1.0

| Check | Result |
| --- | --- |
| Rule fixtures | 39 checks passed, including global parallel and linked grants, bounded capacity, deadline rescue and completion. |
| Input and progress | 812 checks passed, including 800 projected/cardinal strokes at two sizes, shared release, extra fingers, cancellation, pause, retry, advance and saved unlocks. |
| Logging and deterministic replay | 298 checks passed. |
| Endurance | 60 runs, 209,651 validated ticks and 766 multi-crossing swipes with no invariant failures. |
| Layout completion | Three bounded policies each completed all 20 seeds of the first three levels. |
| Rendered smoke | All four layouts passed at 375×667 with left-thumb strokes and 430×932 with projected-axis strokes. |
| Synthetic response | 50 down/grant events and 10 retries, p95 31.5 ms down, 20.2 ms grant and 17.0 ms retry to motion on Mac. |
| Final packaged stress | 10.003 seconds, 600 frame intervals, 95.67% below 18 ms, p95 17.73 ms, 27 crossing releases, Mobile/Metal on Apple M3. Scene setup 363 ms. |
| Package checks | Mac code signing and ZIP integrity passed; final native unsigned arm64 iPhone Release build succeeded. |

The previous catch-based scoring and policy benchmarks are historical and do not measure the current global-control game. The human playtest, signed iPhone deployment, actual thumb reach, touch-to-display latency, energy and thermals remain unmeasured at the user's request to continue without a connected phone. See [Playtest](PLAYTEST.md) and [Device acceptance](DEVICE_TEST.md).
