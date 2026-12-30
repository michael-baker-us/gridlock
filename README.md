# Gridlock World Tour 1.50.0

**[Play Gridlock in your browser](https://michael-baker-us.github.io/gridlock/?v=1.50.0)** · [All 100 destinations and driving tips](docs/WORLD_TOUR_100.md) · [Release notes](docs/RELEASE.md)

Keep traffic moving with one thumb. A single swipe gives one axis the green at every intersection. Hold a green long enough to clear a busy street, then switch before the queues on the other roads fill up.

**Open exits stay moving.** Cars leaving Las Vegas and other crowded cities slow down at amber exit stripes and pick up speed again beyond them. You can keep the same green while they leave.

**Watch the bay in San Francisco.** In clear daylight, pelicans glide past the Golden Gate. Look for football below Table Mountain, cricket at Adelaide Oval and the turning wheel in Vienna. Five destinations have migrations based on the local date. [Watch the short preview](docs/review/life/streets.mp4) · [Where and when to look](docs/CITY_LIFE.md)

**Read your run at a glance.** The yellow taxi counts finished trips. The large number tracks your points. Every quick trip fills a mark beneath the multiplier. Pause to see which way traffic will move when you resume. [Compare the score display, pause screen and results](docs/SCORE_HUD.md).

<p align="center">
  <img src="docs/review/scoreboard/run.png" width="32%" alt="Barcelona with eleven of thirty-two cars cleared and 670 points">
  <img src="docs/review/scoreboard/night.png" width="32%" alt="Tokyo at night with a four-digit score">
  <img src="docs/review/scoreboard/end.png" width="32%" alt="Barcelona results with points from the streak highlighted">
</p>

**Follow the flower beds down Lombard Street at stop 11.** Hold a vertical green to take the Golden Gate. Try the same drive in night rain, then switch to Sydney at stop 55 to see the harbor in daylight. [Compare the streets before and after the visual upgrade](docs/TOUR_LIGHT.md).

Nine fixed bridges carry traffic, ten intersections have pedestrian phases and 50 destinations have passenger pickups. When a vehicle stops at a painted curb, watch the people board. A held green sends the car on its way as soon as the stop ends and the junction is clear. [See every stop and its gameplay changes](docs/TOUR_PASSAGES.md).

**Explore 100 stops.** Drive beside the Colosseum, climb toward Machu Picchu or time the bridge at Niagara Falls. From Barcelona, swipe right once to jump to stop 100. For the six Wonders routes, choose **Tour map → List → Transit → Wonders** from Barcelona. [Browse all 17 collections](docs/WORLD_TOUR_100.md).

<p align="center">
  <img src="docs/review/tour100/rome.png" width="32%" alt="Rome with the Colosseum and the Roman Forum">
  <img src="docs/review/tour100/agra.png" width="32%" alt="Agra with the Taj Mahal and Agra Fort">
  <img src="docs/review/tour100/fuji.png" width="32%" alt="A railway crossing beside Mount Fuji">
</p>

**Rotary fixes in 1.43.1** · Roads now meet the circle across their full width. In heavy traffic, cars check for space beyond the exit before joining the ring. Keep the green on and they’ll follow as space opens. [See Paris and Twin Circles before and after](docs/RELEASE.md#rotary-exits--build-59).

**District lighting in 1.43** · Look for shadows beneath the trees in Barcelona, waves breaking over the shallows in Rio and pools of colored light around Tokyo Tower. [Compare five cities before and after the lighting update](docs/DISTRICT_LIGHT.md).

## Play

1. **Pick a city.** Swipe left or right on the title screen. All 100 World Tour stops are open from the start.
2. **Swipe up to start.** Up or down gives both vertical directions green. Left or right gives both horizontal directions green. You can also swipe along the angled roads.
3. **Watch the mint arrows.** With **Continuous Flow** on by default, new cars follow the green through successive intersections until you switch. Cars wait for crossing traffic, backups or closed gates and resume automatically if they still have green.
4. **Reach the car target.** The taxi counter advances as cars clear their last crossing. Swipe up after a clear to continue or after a loss to retry. Tap **Same seed** to replay the same starting traffic. Your choices can change later arrivals.

On desktop, browse cities with **Left** and **Right**, then press **Enter** to play. Drag with the mouse or use **WASD** or the **arrow keys** to direct traffic. **Esc** pauses or goes back. **Tab** selects a menu control and **Enter** activates it.

### Read the street

| What you see | What to do |
| --- | --- |
| A line growing along the curb | Give that queue a green before the line fills. It widens at 15% in World Tour and 50% on Bonus roads. |
| Two white marks moving with the line | The queue is filling faster. Hold green long enough for the group to get through. |
| Three diagonal stripes in the line | The queue has used at least 75% of its time. A full line ends the run when **Queue overload** is on, the default setting. |
| Two amber stripes across an exit | Traffic slows here. On Busy and Rush Hour, serve a backed-up lane to turn the stripes mint and speed up departures. |
| Amber corners around an intersection | A car is stuck in the crossing. Free its exit to get the junction moving again. |

During a drag, an amber underline warns that the next block may fill up. On Tour roads, the short tick on a curb marks 20%. When waiting queues at two different junctions reach it, traffic slows at exits across the district. [See the curb markings in play](docs/QUIET_STREETS.md).

**Gridlock** ends a run only when every intersection is physically blocked and no swipe or automatic movement can free traffic. To play with that loss condition alone, turn off **Settings → Queue overload**. The curb warnings stay visible. Each ruleset keeps separate records.

### Score a better run

- Each car earns **10 points** on final clearance, plus up to 10 for a short wait. Every half-second stopped costs one wait point, including time at closed gates.
- Earn **5 extra points** for a Nonstop trip through two or more crossings. A wait before the first crossing is allowed.
- Keep total stopped time below two seconds per car. Every three consecutive quick trips raise the next quick trip’s multiplier, up to **4×**. A slower trip pays 1× and resets the streak.
- In World Tour, keep a marked emergency vehicle or double-decker bus below five seconds stopped for **75 extra points**. The white stripe beside it shows the time left.

On the results screen, **Base** shows the points for completed trips. **Low wait** and **Nonstop** show the bonuses before multiplication. **Streak** shows the extra points from multipliers. **City** appears for additional city awards. The longest bar marks the biggest contribution.

On regular Tour drives, the mint marker shows how many cars you had cleared at this point in your highest-scoring run. The white mark signals the final rush. After a Tour loss, tap **Watch** to review the last five seconds. Use **Share → Save PNG** to keep a result card. [Scoring and difficulty study](docs/SCORE_AND_DIFFICULTY_REVIEW.md)

### Controls and difficulty

Tap Pause to change **Sound** or open **Settings** for controls, difficulty, haptics and reduced motion. Tap the town outside the sheet or swipe down to resume. Confirm traffic changes with **Restart with changes**. For one direction at a time, choose **Single release**. Each swipe sends one eligible group in that direction through each free crossing.

| Difficulty | Base traffic demand | Time to switch axes in World Tour Continuous Flow |
| --- | ---: | ---: |
| Normal | 1× | Immediate |
| Busy | 1.5× | 0.25 seconds |
| Rush Hour | 2× | 0.55 seconds |

The first green is immediate. During a switch the road arrows disappear and an amber arc in the header shows the time remaining. Swipe early to queue one change or reselect the committed direction to cancel it. Busier modes start with more waiting cars and higher targets. Each difficulty has its own scores. Settings and records save locally.

## World Tour

Open **Tour map** on the title screen or **Tour** in Pause or Results. Tap a cluster to zoom, drag to pan and tap a pin to preview a city. Drag sideways to turn the island and tap the yellow button to select it. **World** zooms out and **List** shows all 17 collections. Gridlock remembers your last Tour stop, even after a detour into Bonus.

Commuter traffic changes direction during a drive. Watch for school stops, deliveries and sudden waves of arrivals. Try timing Chicago’s lifting bridges or the trains at Mae Klong’s railway market. At [Tokyo’s scramble crossing](docs/review/ui/scramble.png), use the other streets while pedestrians cross. Queues keep building during closures, so leave room upstream.

[Explore the 3D map](docs/SOL_WORLD_TOUR_PLAN.md#3d-world-tour-in-1270) · [See all 100 islands](docs/review/tour100/islands.png) · [Title, map and Bonus screens](docs/review/ui/tour-home.png)

### Daily drives and Arcade

- **Tour map → Cards** shows today’s city and the past seven days. Earn Visit for a clear, Local for the city challenge, Gold for beating the points target and Rush for a Rush Hour clear. [Postcards and daily drives](docs/TOUR_1_34.md)
- **Arcade → City Survival** keeps you in your selected city through six waves of rising traffic. Your longest time wins, with points breaking ties.
- **Arcade → Network trials** offers [12 routes and goals](docs/WORLD_TOUR_ROADMAP.md), including Coastal Ring, Twin Circles, [Sky braid and Market hairpin](docs/WORLD_TOUR_141.md).
- **Arcade** also includes Endless Tour, eight city missions, a five-city weekly rally and seasonal challenges. Earn three medals per city, collect six regional vehicles and change seasonal colors in **Arcade → Passport**. [Arcade modes and rewards](docs/TOUR_ARCADE_PLAN.md)

### Time and weather

Open **Time & weather** from Run or Settings. Pair Morning, Day, Sunset or Night with Clear, Overcast, Rain, Snow or Fog on any road. Set either option to Auto for variety on new runs. Changes apply immediately without changing the traffic.

Turn on **Live** in World Tour to use the destination’s local clock, sunrise, sunset and current weather. Live follows you between cities and Tour dailies. Choose a preset or switch Live off to go back to manual settings.

Gridlock uses the course coordinates without asking for GPS. [Open-Meteo](https://open-meteo.com/en/docs) provides current model estimates, adapted to Gridlock’s lighting and weather presets under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). If the connection fails, play continues with your saved presets or Auto. Bonus and Specials use those settings throughout.

## Bonus

Open **Bonus** for 21 original roads in six chapters. Twenty have a clear target and Coastal Loop is endless. Clear a target to unlock the next road in its track. Swipe sideways on the title to browse unlocked roads. Your chapter, unlocks and scores carry forward.

Clear Market Corner to unlock **Today's drive**, a date-seeded Normal challenge with separate scores, Nonstop records and stamps. Daily retries use the same seed. Returning restores the paused road, title or results.

Choose **Bonus → Specials** for the boat locks at Canal Steps, railway passing loops at Pine Pass and runway scheduling at Beacon Field. Each shift has its own dispatch rules, difficulty and records. **Return to road** restores your drive.

### Bonus road guide

On Maple Street, opposite lanes travel together. At Station Square, swipe up or down in Continuous Flow to send both turn lanes. If the right exit backs up, switch to horizontal to make room at the second light.

Roundabouts release eligible queues on your swipe. Harbor Drawbridge and Rail Yard reopen automatically after ferries and trains pass. Those approaches have a larger pressure budget, but the queues keep charging while the gates are closed.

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

## Play in a web browser

Gridlock fills the browser window in portrait and landscape. The yellow taxi tracks the download while the game loads. Resize the window or rotate your phone during a drive to reframe the streets. In wide windows the Tour map opens between a rotating city preview and a sign showing the car and Gold targets. Drag the preview to turn it, or scroll over the map to zoom.

<p>
  <img src="docs/review/web/loading.jpg" width="49%" alt="Yellow taxi showing download progress beneath the Gridlock title">
  <img src="docs/review/web/title.jpg" width="49%" alt="Barcelona fills the browser window with Play and keyboard hints centered below the title">
</p>

Gridlock can be deployed to any static web host, including GitHub Pages. The web export uses Godot's single-threaded Compatibility renderer (WebGL 2). Best scores stay in the browser. The initial page load requires a connection.

The first tap or swipe activates browser audio. Tap Pause and Sound to mute or unmute the game. Safari's Web Audio output also follows the iPhone's Silent Mode setting.

To preview locally, install Godot 4.7.2 stable and the matching export templates, then run the following commands.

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

The workflow downloads and caches the pinned Godot 4.7.2 editor and matching single-threaded web template, builds the static artifact, and deploys it with GitHub's Pages actions. Relative resource paths support a repository subdirectory. The web build needs no cross-origin isolation headers. See [GitHub Pages custom workflows](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages) and [Godot web exports](https://docs.godotengine.org/en/latest/tutorials/export/exporting_for_web.html).

## Development and verification

Gridlock uses typed GDScript, original 3D geometry and bundled audio. Native builds use Godot’s Mobile renderer. Open `project.godot` with Godot 4.7.2 stable and press F5 to play from source. Ordinary gameplay works offline.

Build 66 includes 100 World Tour stops, 21 Bonus roads and three Specials. Physical iPhone checks for glare, readability, sustained performance and touch latency remain open. See the [verification results](docs/ROADMAP.md) and [device checklist](docs/DEVICE_TEST.md).

Run `python3 tools/road_sweep.py --workers 4` after importing the project to run the policy and endurance checks together. The suite stores each seed under `build/road-sweep/`. Repeat the same command to resume an interrupted run. Changing the engine or game scripts starts a fresh set of results.

The commands below assume the pinned Godot executable is available as `godot` on your path.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script tests/traffic_test.gd
godot --headless --path . --script tests/rotary_test.gd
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
godot --headless --path . --script tests/world_tour_probe.gd -- --expansion --every-tick
godot --headless --path . --script tests/world_tour_probe.gd -- --expansion --every-tick --single
godot --path . --fixed-fps 60 --script tests/tour_scenes_test.gd -- --gallery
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
godot --headless --path . --script tests/frame_pacing_test.gd
godot --headless --path . --script tests/ui_layout_test.gd
godot --headless --path . --script tests/ui_navigation_test.gd
godot --path . --resolution 390x844 --script tests/quiet_hud_test.gd
godot --path . --fixed-fps 60 --script tests/ui_motion_test.gd
godot --path . --resolution 375x667 --script tests/playable_test.gd -- --left-thumb
godot --path . --resolution 430x932 --script tests/playable_test.gd -- --projected-smoke
godot --path . --script tests/responsiveness_test.gd
godot --path . --resolution 390x844 --script tests/capture_previews.gd
```

### Reproduce the visual study

After building the Web export, run the [capture script](tests/district_capture.gd) with the game window visible.

```sh
godot --path . --resolution 390x844 --main-pack "$PWD/build/web/game.pck" --script "$PWD/tests/district_capture.gd"
```

The script saves 32 full frames and a brightness CSV under `user://district-study/`. See the [1.47 visual review](docs/TOUR_LIGHT.md) and [recorded measurements](docs/review/light/highlights.csv). The [playtest guide](docs/PLAYTEST.md) covers isolated logging and seed options.

## Rebuild releases

Install Godot 4.7.2 templates and Xcode, then run `python3 tools/build_release.py`. Use `--mac-only` or `--ios-only` to build one platform. The output directory is `build/release-1.50.0/`. The release builder creates and verifies static neighborhood scenes in its temporary source snapshot, so updates to procedural art are included automatically.

On macOS, open `build/release-1.50.0/macos/Gridlock.app` or extract `build/release-1.50.0/Gridlock-macOS.zip`.

For iPhone, open `build/release-1.50.0/ios/Gridlock.xcodeproj` in Xcode and select your Apple development team and a connected trusted iPhone. The supplied iPhone bundle is unsigned. The Mac bundle has local ad-hoc signing. See [Final roadmap acceptance](docs/ROADMAP.md#current-roadmap-acceptance), [Device acceptance](docs/DEVICE_TEST.md) and [Release](docs/RELEASE.md) for the completed local gates and remaining physical and human checks.

An opt-in stress run benchmarks the game using the actual renderer and a separate preferences file. Continuous Flow is the default. Add `--single-release` to benchmark individual directions.

```sh
open -n -a "$PWD/build/release-1.50.0/macos/Gridlock.app" --args --resolution 390x844 -- --level=1 --seed=1725 --stress-seconds=900 --stress-report="$PWD/build/release-1.50.0/verification/stress-repeat.json"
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
