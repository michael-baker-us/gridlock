# Gridlock World Tour 1.43.0

[Play Gridlock World Tour](https://michael-baker-us.github.io/gridlock/?v=1.43.0) · [See all 48 districts and driving tips](docs/WORLD_TOUR_REVIEW.md)

Keep traffic moving through 48 destinations with one thumb. Start in Barcelona, time the lifting bridges in Chicago or thread through Mae Klong’s railway market. One swipe turns both directions of a road axis green across the entire board.

![Gridlock on a phone showing the Barcelona title, interactive Tour map and Bonus roads](docs/review/ui/tour-home.png)

## World Tour

**New in 1.43.0** · See shaded plazas in Barcelona, luminous wet streets in Tokyo and waves breaking along the beach in Rio. Buildings cast softer shadows at street level. Tree shapes, roof gardens, stone paving and gutters give each block more depth. [Compare the same streets in both versions](docs/DISTRICT_LIGHT.md).

**Reading the road** · Follow the mint arrows to see which streets have green. Watch the curb beside a waiting queue. A line grows as the wait increases, twin marks mean it’s filling faster, and three diagonal stripes mean the queue has reached its final quarter. Points stay in the top strip. [Compare the same streets before and after](docs/QUIET_STREETS.md).

**Network trials** · Open **Arcade → Network trials** and tap the page control twice. Market hairpin, Sky braid, Orchard bypass and Nested bends have their own routes and goals. In Busy and Rush Hour, twin marks on a curb mean that queue is filling faster. Call its green and hold it long enough for the group to get through. [See the city lighting, movement and new networks](docs/WORLD_TOUR_141.md).

Pick a city on the title screen and open **Arcade → City Survival**. Stay in that city through six waves of rising traffic. Chase your longest time or try **Network trials** to guide cars around the Coastal Ring flyover and through Twin Circles. [See the new roads and modes](docs/WORLD_TOUR_ROADMAP.md).

Watch which approaches are filling up. Commuter traffic changes direction during a drive. In regular Tour stages the mint marker tracks how many cars you had cleared at this point in your highest-scoring run. The counter brightens as cars earn points. Reduced motion keeps the totals immediate.

**Tour Arcade** · Open **Arcade** from the title or pause menu to play Endless Tour, eight city missions, a five-city weekly rally or a seasonal challenge. Earn three medals in each city, collect six regional vehicles and unlock four seasonal colors. Change your color in **Arcade → Passport**. [Read the tracked plan and balance results](docs/TOUR_ARCADE_PLAN.md).

A short white stripe beside a priority vehicle shrinks as it waits. On Busy and Rush Hour, their queues charge faster after one second stopped until the bar turns critical. Keep them and marked buses below five seconds stopped to earn 75 points. Watch for school stops, deliveries, bursts of arrivals and incidents on crowded approaches.

After a Tour loss, tap **Watch** to review the last five seconds. Tap **Share → Save PNG** to keep a result card. The top five and personal records live on this device, with separate scores for Queue overload and Gridlock only.

**Loss rules** · For a gridlock-only drive, go to **Settings**, turn **Queue overload** off and tap **Restart with changes**. Full bars still warn you and traffic can still back up. You lose only when every intersection is stuck and nothing can get traffic moving. The choice is saved locally. Set it before starting a daily drive.

Watch the short tick one fifth of the way along each Tour curb. When queues at two different crossings reach this mark, exits back up across the district. Two amber stripes mark each restricted exit. Serve the highlighted queue early to keep cars from getting stuck in the intersection.

In a World Tour city, open **Settings → Time & weather** and switch on **Live**. The course uses the destination’s local clock, sunrise, sunset and current weather. The switch stays on as you change cities and play Tour dailies. Tap it again to restore your presets, or choose a preset to leave Live.

Gridlock uses the selected course’s map coordinates without asking for GPS. [Open-Meteo](https://open-meteo.com/en/docs) provides current model estimates, adapted to Gridlock’s lighting and weather presets under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Live needs a connection. If data is unavailable, play continues with your saved presets or Auto. Bonus and Specials use those settings throughout.

Open **Tour map → Cards** for today’s city, the past seven days, and four marks per stop. Clear a city for Visit, finish its challenge for Local, beat the points target for Gold or clear Rush Hour for Rush. Gold uses the selected difficulty and control mode. [See the postcards and test results](docs/TOUR_1_34.md).

Build a streak by keeping each car’s total stopped time below two seconds. Every three quick trips raise the next multiplier, up to **4×**. Watch for the final rush when the car meter passes its white mark. [Scoring, play data and design review](docs/SCORE_AND_DIFFICULTY_REVIEW.md)

**Swipe left** on the title to see the next city, **right** to go back and **up** to play. The arrows beside the yellow button also change cities. You can go straight from the last stop to the first. On your next visit, Gridlock opens at your last selected Tour stop, even after a detour into Bonus.

Tap **Tour map** on the title or **Tour** in Pause or Results. All 48 stops are open from the start. Tap a numbered cluster to zoom, drag to pan and tap a pin to preview the city. Turn the island with a sideways drag or the circular arrow. Tap the yellow button to choose your stop. **World** zooms back out and **List** shows the eight collections. Checkmarks mark cleared stops.

[Explore the 3D map](docs/SOL_WORLD_TOUR_PLAN.md#3d-world-tour-in-1270) · [See all 48 islands](docs/review/world/islands.png)

[At the Tokyo crossing](docs/review/ui/scramble.png), the last cars leave before pedestrians step into the road. Serve the other streets while people cross. Queues still build and a held green resumes when everyone reaches the sidewalk.

## Bonus

Open **Bonus** for the 21 original roads in six chapters. Twenty have a clear target and one is endless. Swiping across the title on a Bonus road cycles through unlocked Bonus roads in chapter order. Bonus remembers your last chapter and keeps your previous unlocks and scores. Clear Market Corner to unlock **Today's drive**.

Choose **Bonus → Specials** for the boat locks at Canal Steps, railway passing loops at Pine Pass and runway scheduling at Beacon Field. Each shift has its own dispatch rules, difficulty and records. **Return to road** restores your drive.

## Play

Open `build/release-1.43.0/macos/Gridlock.app` on this Mac or use the archive `build/release-1.43.0/Gridlock-macOS.zip`.

- Swipe up from the title or tap the yellow button to send the first upward command. During play, swipe up, down, left or right to direct traffic. Swipes along the projected road axes also work.
- Watch the bars along the curbs. The more cars waiting, the faster a bar fills. A warning widens the line at 15% in World Tour or halfway on Bonus roads. With **Queue overload** on (the default), a full bar ends the run. A bridge or railway closure keeps charging waiting traffic in either control mode. Watch the crossing and hold traffic upstream when the gate queue is filling.
- Each ready group traveling on the selected phase advances with the same gesture. Mint arrows appear on the green axis and disappear during amber. In Single release, only the last direction flashes. Queue warnings stay visible on every road. Occupied intersections hold their reservations until cars clear. During a drag, an amber underline on a ready group warns of a crowded exit when the curb is free.
- **Continuous Flow** is the default. Swipe up or down to turn both vertical directions green. Swipe left or right to turn both horizontal directions green. Cars entering in either green direction flow automatically through successive intersections. They wait for active crossing traffic, backups or closed gates, then resume while green. Use Settings to select Single release for independent directional swipes. The control preferences and existing records persist locally.
- In Maple Street, opposite lanes travel together. At Station Square, swipe up or down in Continuous Flow to send both turn lanes. If the right exit holds traffic, switch to horizontal to make room at the second light.
- In Bakery District, Hilltop Circle and Crescent Circle, send eligible queues around the controlled roundabouts. Harbor Drawbridge raises for ferries and Rail Yard temporarily closes two crossings for passing trains. Both reopen automatically. Gate approaches have a larger fixed pressure budget to account for the scheduled interruption.
- Swipe up after a clear to continue the Tour. If you finish the last stop with gaps, the game offers the first missed stop. In Bonus, clear the car target to unlock the next neighborhood in its track. If you jump ahead and the next board is locked, the result offers a playable prerequisite. Existing scores and unlocked neighborhoods carry forward.
- Later levels introduce rotating traffic bursts. Full queues have amber curb marks. A backed-up intersection gets amber corner markers. Gridlock occurs only when every intersection is physically blocked and no swipe or moving vehicle can clear traffic. Swipe up after either loss to retry, or after a clear to enter the next level.
- Open **Time & weather** from Run or Settings to preview and apply Morning, Day, Sunset, Night, Clear, Overcast, Rain, Snow or Fog to any neighborhood. Select Auto independently for varied conditions on each new run. Choices save locally and apply to the current traffic immediately.
- Tap Pause, then **Sound** to mute or unmute. Switch between Run, Tour, Bonus and Settings in the same sheet. Tap the town outside the sheet or swipe down on the sheet to resume. Select an unlocked level directly from its row, with records and stamps shown alongside each neighborhood. Open **Settings** to choose controls, traffic density, sound, haptics and reduced motion. Confirm traffic-control changes with **Restart with changes**.
- Choose Normal, Busy (1.5× base demand) or Rush Hour (2× base demand) in Settings. Busier modes start with more waiting cars and have larger clearance targets. On World Tour, switching axes in Continuous Flow takes 0.25s on Busy and 0.55s on Rush Hour. The amber arc in the header always finishes. An early switch queues one change. Reselect the committed direction to cancel that queued change. The first green is immediate. Confirming a difficulty change restarts the current level. The game remembers the selected mode and each mode has its own best scores.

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

- Earn **10 points per cleared car**, up to 10 more for short waits, and 5 more for a Nonstop trip through two or more crossings. Each half-second stopped costs one unearned wait point, including during closures. Initial waiting is allowed for Nonstop. Replay identical traffic to improve your score. A trip with two seconds or more stopped earns its ordinary points and resets the streak. Earlier records are saved separately.
- After a loss or clear, tap **Same seed** to compare against your last attempt, including a loss. Your decisions can change later arrival times. Swipe up to retry with fresh traffic or advance.
- Clear Market Corner to unlock **Today's drive** in Bonus, a date-seeded Normal challenge with its own scores, nonstop records and stamps. Daily retries use the same seed, and returning restores the exact paused road, title or results. Tour dailies use a separate calendar and are available immediately.

Desktop controls are mouse drag, arrow keys or WASD. Escape pauses or goes back. Tab selects menu controls and Enter activates the selection. The game uses Godot 4.7.2 stable, the Mobile renderer, original block-built 3D geometry and bundled audio. Ordinary gameplay runs offline.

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

Run `python3 tools/road_sweep.py --workers 4` after importing the project to run the policy and endurance checks together. The suite stores each seed under `build/road-sweep/`. Repeat the same command to resume an interrupted run. Changing the engine or game scripts starts a fresh set of results.

Use Godot 4.7.2 and matching export templates. On this Mac the executable is `/Applications/Godot 4.7.2.app/Contents/MacOS/Godot`.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script tests/traffic_test.gd
godot --headless --path . --script tests/road_arrows_test.gd
godot --headless --path . --script tests/streak_test.gd
godot --headless --path . --script tests/special_test.gd
godot --headless --path . --script tests/special_integration_test.gd
godot --headless --path . --script tests/two_lane_test.gd
godot --headless --path . --script tests/scenery_test.gd
godot --headless --path . --script tests/tour_home_test.gd
godot --headless --path . --script tests/world_tour_test.gd
godot --path . --fixed-fps 60 --script tests/scramble_test.gd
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
godot --headless --path . --script tests/live_conditions_test.gd
python3 tests/summarize_playtests_test.py
godot --headless --path . --script tests/endurance_test.gd
godot --headless --path . --script tests/policy_test.gd
godot --headless --path . --script tests/ui_layout_test.gd
godot --headless --path . --script tests/ui_navigation_test.gd
godot --path . --resolution 390x844 --script tests/quiet_hud_test.gd
godot --path . --fixed-fps 60 --script tests/ui_motion_test.gd
godot --path . --resolution 375x667 --script tests/playable_test.gd -- --left-thumb
godot --path . --resolution 430x932 --script tests/playable_test.gd -- --projected-smoke
godot --path . --script tests/responsiveness_test.gd
godot --path . --resolution 390x844 --script tests/capture_previews.gd
```

The [release screenshots](docs/TOUR_1_34.md) use the exported Web pack. See [Playtest guide](docs/PLAYTEST.md) for isolated logging and seed options.

## Rebuild releases

Install Godot 4.7.2 templates and Xcode, then run `python3 tools/build_release.py`. Use `--mac-only` or `--ios-only` to build one platform. The output directory is `build/release-1.43.0/`. The release builder creates and verifies static neighborhood scenes in its temporary source snapshot, so updates to procedural art are included automatically.

For iPhone, open `build/release-1.43.0/ios/Gridlock.xcodeproj` in Xcode and select your Apple development team and a connected trusted iPhone. The supplied iPhone bundle is unsigned. The Mac bundle has local ad-hoc signing. See [Final roadmap acceptance](docs/ROADMAP.md#current-roadmap-acceptance), [Device acceptance](docs/DEVICE_TEST.md) and [Release](docs/RELEASE.md) for the completed local gates and remaining physical and human checks.

An opt-in stress run benchmarks the game using the actual renderer and a separate preferences file. Continuous Flow is the default; add `--single-release` to benchmark individual directions.

```sh
open -n -a "$PWD/build/release-1.43.0/macos/Gridlock.app" --args --resolution 390x844 -- --level=1 --seed=1725 --stress-seconds=900 --stress-report="$PWD/build/release-1.43.0/verification/stress-repeat.json"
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
