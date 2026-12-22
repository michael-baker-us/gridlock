# Gridlock development guide

Gridlock is an iPhone-first portrait game in Godot 4.7.2 stable with typed GDScript and the Mobile renderer. Read the relevant approved design document in docs/ before changing its mechanics.

## Work conventions

- Keep one primary gesture. A short swipe anywhere sends all eligible marked groups in one travel direction across the board. Continuous Flow is the default. Up and down share the vertical green phase, and left and right share the horizontal green phase. Eligible cars on both directions of the selected axis advance with the usual reservations until the player switches phases.
- Make simulation rules deterministic at 60 Hz. Preserve separation between rules, presentation and phone services.
- Use exclusive crossing reservations and bumper-based clearance, including the curved roundabout and its shorter approaches. Allow safe traffic spillback into a reserved crossing. Score exactly once per vehicle on final crossing clearance.
- Keep full queues recoverable before their pressure bars fill. Queue Overload ends a run when a queue reaches its pressure limit. Timed gate approaches accumulate pressure while draining and closed, with a fixed larger pressure budget throughout the cycle. Declare Gridlock when all intersections contain stalled traffic and no swipe or automatic motion can free them. Preserve visual blockage cues, offline persistence and a one-swipe retry.
- Keep time of day and weather independent of traffic rules and reusable across every neighborhood. Preserve road paint, vehicle colors and pressure cues, including at night and in precipitation.
- Keep the complete board visible in portrait, with large targets, visual cues independent of sound/color and lightweight geometry. Preserve the angled orthographic composition and both projected-axis and cardinal swipes.
- Preserve the original eight neighborhoods and their global directional controls. The separate new-neighborhood progression introduces selective long curved links and skewed straight crossings. Keep the game self-contained, without accounts or broad dependencies. Timed bridge and railway closures must drain any active reservation before closing, and their timers must freeze on pause.
- Update the relevant design and roadmap when an implementation changes an approved rule. Treat tuning values as experimental until tested.

## Verification

Use the pinned Godot release and templates. Import resources after asset changes.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script tests/traffic_test.gd
godot --headless --path . --script tests/scenery_test.gd
godot --headless --path . --script tests/policy_test.gd
godot --headless --path . --script tests/playtest_test.gd
godot --headless --path . --script tests/interaction_test.gd
godot --headless --path . --script tests/progression_test.gd
godot --headless --path . --script tests/rewards_test.gd
godot --headless --path . --script tests/conditions_test.gd
python3 tests/summarize_playtests_test.py
godot --headless --path . --script tests/endurance_test.gd
godot --path . --script tests/playable_test.gd
godot --path . --script tests/playable_test.gd -- --left-thumb
godot --path . --script tests/playable_test.gd -- --projected-smoke
godot --path . --script tests/responsiveness_test.gd
```

Add a focused fixture for rule regressions. Check a visible phone-sized game after HUD or interaction changes. Real-device and human playtest evidence are necessary to validate the design goals. Record actual results and outstanding checks in docs/ROADMAP.md.

Release exports use `python3 tools/build_release.py` and the pinned engine. For the web build, run `python3 tools/build_release.py --web-only` and serve `build/web/` over HTTP. The builder selects Compatibility in the Web snapshot and keeps threads disabled for GitHub Pages. The `--stress-seconds` and `--playtest` launch arguments use separate local data and remain opt-in. See docs/RELEASE.md for benchmark instructions.
