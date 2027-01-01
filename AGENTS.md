# Repository Guidelines

## Project structure

Gridlock is an iPhone-first portrait game. `scenes/main.tscn` starts `scripts/main.gd`. Keep deterministic 60 Hz rules in `scripts/traffic.gd` and dispatch models in `scripts/specials/`. Keep presentation in `town.gd`, `streetscapes/`, `hud.gd` and `ui/` under `scripts/`. Isolate phone services, audio and networking from rules. See [architecture](docs/ARCHITECTURE.md). Read the relevant approved design in `docs/` before changing mechanics. Update the design and roadmap when rules change.

## Build and test

Use Godot 4.7.2 stable and matching templates. Import after asset changes. From the repository root run

```sh
godot --headless --path . --editor --import --quit
godot --path .
python3 tools/check_release.py --godot godot
python3 tests/summarize_playtests_test.py
python3 tools/build_release.py --web-only
```

Serve `build/web/` over HTTP. See [development](docs/DEVELOPMENT.md) for focused tests, extended sweeps and native commands. Add deterministic regression fixtures in `tests/*_test.gd`. Check HUD and gesture changes in a visible phone-sized game. Record results and outstanding checks in `docs/ROADMAP.md`. Real-device and human playtests remain necessary. Treat tuning as experimental.

## Conventions and safeguards

Use typed GDScript, tabs, snake_case files and functions, PascalCase classes and uppercase constants. Keep Continuous Flow as the default. A short cardinal or projected swipe anywhere gives both directions on the selected axis green until the next switch. Preserve one-swipe retries, all eight original neighborhoods and separate progression. Use long curves selectively. Keep the angled orthographic board visible in portrait with large targets, legible road paint and distinct vehicle colors in every weather and lighting preset. Use lightweight geometry and cues independent of color and sound.

Preserve exclusive crossing reservations, compatible divided lanes, bumper clearance, recoverable spillback and scoring once on final rear clearance. Include shorter rotary approaches. Drain reservations before closures, freeze timers on pause and keep timed queues charging with a fixed larger budget through draining and closure. When enabled, Queue Overload ends play at the pressure limit. Gridlock requires every crossing stalled with no possible release or automatic recovery.

Keep saves offline, weather independent of rules and playtest logging opt-in. Never commit keys, personal logs or exports. Preserve license notices.

## Changes

Use imperative commit subjects. Keep pull requests focused. Include motivation, checks run, device gaps and portrait evidence for visible changes. Follow [CONTRIBUTING.md](CONTRIBUTING.md). Pushing to main triggers Pages deployment.
