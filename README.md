# Gridlock 1.29.0

[See the title, driving HUD and pause menu](docs/review/ui/iphone.png) · [Watch the controls in motion](docs/review/ui/controls.gif)

Buttons press down under your thumb. Pull the menu down to close it, tap the town or use the bottom button. During a drive, the thin bar under the car count shows progress toward the goal. Open **Settings → Reduced motion** for instant transitions and a change in shade when you press a button. [Read about the iPhone design and testing](docs/SOL_UI_OVERHAUL_PLAN.md#iphone-controls-in-128).

[Explore all 48 World Tour districts](docs/WORLD_TOUR_REVIEW.md) with before-and-after galleries and a driving tip for each stop. Every stage has a larger road network and a distinct local fleet. Follow the riverwalk past Chicago’s lifting bridges, thread through Mae Klong’s railway market or take the pass between the ridges at Sani Pass.

Open **Levels → World Tour** to explore 48 destinations on the [3D map](docs/SOL_WORLD_TOUR_PLAN.md#3d-world-tour-in-1270). Tap a number to zoom, drag to pan, then tap a pin or city name. Drag the floating island sideways to turn the landmark, or tap the circular arrow for a quarter turn. The yellow button confirms your choice. Checkmarks show cleared stops.

[Preview the map](docs/review/world/relief.png) · [See all 48 islands](docs/review/world/islands.png)

Use **World** to zoom all the way out, **List** to browse the eight collections or **City** to return to the original neighborhoods. Gridlock has 69 road levels and three dispatch shifts. The map is bundled with the game and works without a map service.

Open **Specials** from the title or Levels for Canal Steps (boat locks), Pine Pass (railway passing loops) and Beacon Field (runway scheduling). Each shift uses one dispatch per swipe, a finite manifest, its own difficulty and score records. Return to town restores the road drive where you left it.


Version 1.19 adds Maple Street and Station Square. Two-way roads and paired turn lanes introduce simultaneous compatible traffic movements, with independent exit queues. Find them in the Lanes chapter. [Two-lane road plan](docs/SOL_TWO_LANE_ROADS_PLAN.md).

A portrait arcade traffic game set in an original, colorful isometric-style town. One swipe turns both directions of a road axis green throughout the entire board. Keep the roads flowing before traffic backs up into every intersection.

## Play

Open **Levels** from the title or Pause to browse Basics, Lanes, Roads, Timing, Pressure and Finals. Market Corner, Old Town and the ten newer routes are available immediately. Each neighborhood has its own score and replay.

Open `build/release-1.29.0/macos/Gridlock.app` on this Mac or use the archive `build/release-1.29.0/Gridlock-macOS.zip`.

- Swipe up, down, left or right from a comfortable thumb position. Swipes along the projected road axes also work. The title waits for input. Swipe on the town to send traffic, or tap Swipe to play for the three-second countdown.
- Watch the bars along the curbs. The more cars waiting, the faster a bar fills. At halfway, a prompt highlights the urgent queue. Release that queue before the bar fills or the run ends in **Queue Overload**. A bridge or railway closure keeps charging waiting traffic in either control mode. Watch the closing countdown and hold traffic upstream when the gate queue is filling.
- Each ready group traveling on the selected phase advances with the same gesture. Painted road arrows show travel direction and brackets identify available traffic. Occupied intersections hold their reservations until cars clear. Amber brackets warn when a release may overfill the next block.
- **Continuous Flow** is the default. Swipe up or down to turn both vertical directions green. Swipe left or right to turn both horizontal directions green. Cars entering in either green direction flow automatically through successive intersections. They wait for active crossing traffic, backups or closed gates, then resume while green. Use Settings to select Single release for independent directional swipes. The control preferences and existing records persist locally.
- In Maple Street, opposite lanes travel together. At Station Square, swipe up or down in Continuous Flow to send both turn lanes. If the right exit holds traffic, switch to horizontal to make room at the second light.
- In Bakery District, Hilltop Circle and Crescent Circle, send eligible queues around the controlled roundabouts. Harbor Drawbridge raises for ferries and Rail Yard temporarily closes two crossings for passing trains. Both reopen automatically. Gate approaches have a larger fixed pressure budget to account for the scheduled interruption.
- Clear the car target to unlock the next neighborhood in its unlock track. Swipe up after a clear to follow the suggested chapter order. If you jump ahead and the next board is locked, the result offers a playable prerequisite. Existing scores and unlocked neighborhoods carry forward.
- Later levels introduce rotating traffic bursts. Full queues have amber curb marks. A backed-up intersection gets amber corner markers and a clearing hint when one is available. Gridlock occurs only when every intersection is physically blocked and no swipe or moving vehicle can clear traffic. Swipe up after either loss to retry, or after a clear to enter the next level.
- Open **Time & weather** from Run or Settings to preview and apply Morning, Day, Sunset, Night, Clear, Overcast, Rain, Snow or Fog to any neighborhood. Select Auto independently for varied conditions on each new run. Choices save locally and apply to the current traffic immediately.
- Tap Pause, then **Sound** to mute or unmute. Use the Run, Levels, Specials and Settings tabs in the same sheet. Tap the town outside the sheet or swipe down on the sheet to resume. Select an unlocked level directly from its row, with records and stamps shown alongside each neighborhood. Open **Settings** to choose controls, traffic density, sound, haptics and reduced motion. Confirm traffic-control changes with **Restart with changes**.
- Choose Normal, Busy (1.5× traffic) or Rush Hour (2× traffic) in Settings. Busier modes start with more waiting cars and have larger clearance targets. Confirming a difficulty change restarts the current level. The game remembers the selected mode and each mode has its own best scores.

| Chapter | Level | Crossings | Surroundings | Normal goal |
| --- | --- | ---: | --- | --- |
| Basics | Market Corner | 1 | Farm village, barn, silo, market stalls and gardens | 12 cars |
| Basics | Park Avenue | 2 | Riverside suburbs, garages, lawns, pools, playgrounds and bridge | 22 cars |
| Basics | Old Town | 3 | Historic clock square, market houses and skewed straight crossroads | 36 cars |
| Basics | Garden Bend | 2 | Football stadium beside one long sweeping parkway | 42 cars |
| Lanes | Maple Street | 1 | Four two-way approaches around a neighborhood grocer | 24 cars |
| Lanes | Station Square | 2 | One-way paired turn lanes, station forecourt and shared eastbound queue | 36 cars |
| Lanes | Garage Rush | 2 | Scheduled garage departure waves | 36 cars |
| Roads | Highway Merge | 3 | Metered ramp and shared receiving lane | 36 cars |
| Roads | Express Exit | 4 | Shared feeder with two destinations | 36 cars |
| Roads | Skyway Exit | 3 | Raised expressway and descending exit | 36 cars |
| Roads | Spiral Terrace | 4 | Two ground-level and two elevated crossings joined by a climbing curve | 50 cars |
| Timing | Bakery District | 3 + roundabout | Autumn shops, rowhouses and a controlled roundabout | 35 cars |
| Timing | Tram Avenue | 4 | Independent tram crossing closures | 42 cars |
| Timing | Terminal Loop | 3 | Curving terminal road with changing directions | 36 cars |
| Pressure | Incident Response | 3 | Timed closure with police and tow trips | 36 cars |
| Pressure | Rail Yard | 4 | Weathered freight depot, salvage yards, workshop and train | 45 cars |
| Pressure | Crescent Circle | 3 | Botanical conservatory and two long swept links leading to a rotary | 55 cars |
| Pressure | Harbor Drawbridge | 2 | Canal, lifting bridge, ferry, cargo crane and harbor shops | 35 cars |
| Finals | Hilltop Circle | 2 | Raised terrace, alpine lodge, curved uphill road and rotary | 50 cars |
| Finals | Downtown | 4 | Glass and stepped skyscrapers, urban plazas and central park | 100 cars |
| Finals | Coastal Loop | 4 | Sandy beach, turquoise sea, palms, umbrellas and seaside streets | Endless |

- Earn **10 points per cleared car**, up to 10 more for short waits, and 5 more for a Nonstop trip through two or more crossings. Each half-second stopped costs one unearned wait point, including during closures. Initial waiting is allowed for Nonstop. Replay identical traffic to improve your score. Earlier scores are preserved as classic records.
- After a loss or clear, tap **Same traffic** to practice the same arrival schedule. Swipe up to retry with fresh traffic or advance.
- Clear Market Corner to unlock **Today's drive** in Levels, a date-seeded Normal challenge with its own scores, nonstop records and stamps. Daily retries use the same seed, and returning to your city restores your ordinary board and difficulty.

Desktop controls are mouse drag, arrow keys or WASD. Escape pauses or goes back. Tab selects menu controls and Enter activates the selection. The game uses Godot 4.7.2 stable, the Mobile renderer, original block-built 3D geometry and bundled audio, and runs offline.

## Play in a web browser

Gridlock can be deployed to any static web host, including GitHub Pages. The web export uses Godot's single-threaded Compatibility renderer (WebGL 2) and a responsive portrait game frame. It retains directional swipes, mouse drags, keyboard controls and browser-local best scores. The initial page load requires a connection.

The first tap or swipe activates browser audio. Tap Pause and Sound to mute or unmute the game. Safari's Web Audio output also follows the iPhone's Silent Mode setting.

Build and preview with the pinned editor and export templates:

```sh
python3 tools/build_release.py --web-only
python3 -m http.server 8765 --directory build/web
```

Open [http://localhost:8765/](http://localhost:8765/). The generated `build/web/` contains the complete static website. Serve it over HTTP or HTTPS so the browser can load its WebAssembly and game resources. The export tool sets the web-compatible renderer in its temporary build snapshot and automatically bakes the same neighborhoods used by the native game.

### Deploy to GitHub Pages

1. Create or choose a GitHub repository for Gridlock. Push this project's committed source to its `main` branch, including `.github/workflows/pages.yml`, `web/index.html` and the export settings.
2. In that GitHub repository, open **Settings → Pages** and choose **GitHub Actions** as the source under Build and deployment.
3. Open **Actions → Deploy Gridlock to GitHub Pages** and select **Run workflow** on `main`. Subsequent pushes to `main` build and deploy automatically.
4. Open the deployment URL shown in the workflow or the repository's Pages settings, normally `https://<owner>.github.io/<repository>/`.

The workflow downloads and caches the pinned Godot 4.7.2 editor and matching single-threaded web template, builds the static artifact, and deploys it with GitHub's Pages actions. Relative resource paths support a repository subdirectory; the web build needs no cross-origin isolation headers. See [GitHub Pages custom workflows](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages) and [Godot web exports](https://docs.godotengine.org/en/latest/tutorials/export/exporting_for_web.html).

## Development and verification

Use Godot 4.7.2 and matching export templates. On this Mac the executable is `/Applications/Godot 4.7.2.app/Contents/MacOS/Godot`.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script tests/traffic_test.gd
godot --headless --path . --script tests/special_test.gd
godot --headless --path . --script tests/special_integration_test.gd
godot --headless --path . --script tests/two_lane_test.gd
godot --headless --path . --script tests/scenery_test.gd
godot --headless --path . --script tests/world_tour_test.gd
godot --headless --path . --script tests/world_tour_probe.gd -- --difficulty=2
godot --headless --path . --script tests/world_tour_art_test.gd
godot --path . --fixed-fps 60 --script tests/world_tour_art_test.gd -- --gallery
godot --headless --path . --script tests/playtest_test.gd
godot --headless --path . --script tests/interaction_test.gd
godot --headless --path . --script tests/progression_test.gd
godot --headless --path . --script tests/progression_test.gd -- --flow
godot --headless --path . --script tests/level_route_test.gd
godot --headless --path . --script tests/rewards_test.gd
godot --headless --path . --script tests/conditions_test.gd
python3 tests/summarize_playtests_test.py
godot --headless --path . --script tests/endurance_test.gd
godot --headless --path . --script tests/policy_test.gd
godot --headless --path . --script tests/ui_layout_test.gd
godot --headless --path . --script tests/ui_navigation_test.gd
godot --path . --fixed-fps 60 --script tests/ui_motion_test.gd
godot --path . --resolution 375x667 --script tests/playable_test.gd -- --left-thumb
godot --path . --resolution 430x932 --script tests/playable_test.gd -- --projected-smoke
godot --path . --script tests/responsiveness_test.gd
godot --path . --resolution 390x844 --script tests/capture_previews.gd
```

The screenshots in `build/release-1.29.0/screenshots/` are captured from the real renderer. See [Playtest guide](docs/PLAYTEST.md) for isolated logging and seed options.

## Rebuild releases

Install Godot 4.7.2 templates and Xcode, then run `python3 tools/build_release.py`. Use `--mac-only` or `--ios-only` to build one platform. The output directory is `build/release-1.29.0/`. The release builder creates and verifies static neighborhood scenes in its temporary source snapshot, so updates to procedural art are included automatically.

For iPhone, open `build/release-1.29.0/ios/Gridlock.xcodeproj` in Xcode and select your Apple development team and a connected trusted iPhone. The supplied iPhone bundle is unsigned. The Mac bundle has local ad-hoc signing. See [Final roadmap acceptance](docs/ROADMAP.md#current-roadmap-acceptance), [Device acceptance](docs/DEVICE_TEST.md) and [Release](docs/RELEASE.md) for the completed local gates and remaining physical and human checks.

An opt-in stress run benchmarks the game using the actual renderer and a separate preferences file. Continuous Flow is the default; add `--single-release` to benchmark individual directions.

```sh
open -n -a "$PWD/build/release-1.29.0/macos/Gridlock.app" --args --resolution 390x844 -- --level=1 --seed=1725 --stress-seconds=900 --stress-report="$PWD/build/release-1.29.0/verification/stress-repeat.json"
```

## Design

- [Game design](docs/GAME_DESIGN.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Traffic simulation](docs/TRAFFIC_SIMULATION.md)
- [Art direction](docs/ART_DIRECTION.md)
- [Streetscape redesign plan for Sol](docs/SOL_STREETSCAPE_PLAN.md)
- [Roadmap](docs/ROADMAP.md)
- [Player feedback and replay plan](docs/SOL_GAME_REVIEW.md)
- [Original proposal](docs/PROPOSAL.md)
