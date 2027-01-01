# Gridlock 1.50.0

## Building and packaging

Use [the pinned editor](DEVELOPMENT.md#install-and-run) with **matching 4.7.2 stable export templates**. Run from the repository root. The [builder](../tools/build_release.py) imports a temporary snapshot, bakes scenery and vehicles, validates license files and checks the exported packs. For a distributable build, use a clean output directory. Pass `--output` to choose a new one.

### Web and GitHub Pages

```sh
python3 tools/build_release.py --web-only
python3 tools/check_release.py --godot godot --pack build/web/game.pck
python3 -m http.server 8765 --bind 127.0.0.1 --directory build/web
```

Open [the local preview](http://127.0.0.1:8765/) and check startup, first-gesture audio, a drive, reload and [the notices](http://127.0.0.1:8765/LICENSES.txt). Stop the server with Ctrl+C. Deploy the complete contents of `build/web/` together. The custom loader uses relative URLs and the single-threaded [Compatibility renderer](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) with WebGL 2. The native project keeps the Mobile renderer.

The [Pages workflow](../.github/workflows/pages.yml) tests changes targeting `main` and checks the exported web pack. Pushes and manual runs on `main` can **publish the site**. Pull requests and the weekly timing sweep do not deploy. For a new host, the repository owner can select **Settings → Pages → GitHub Actions** and use the URL from the deployment. See [Pages custom workflows](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages). Review the [privacy and service terms](../SECURITY.md) before hosting.

### Native builds on macOS

Install Xcode with the iOS SDK and select it as the active developer directory. Run `python3 tools/build_release.py` for both platforms or add `--mac-only` or `--ios-only`. Default output for version 1.50.0 is `build/release-1.50.0/`.

- **Mac** — launch `macos/Gridlock.app`. The builder verifies the local ad hoc signature and creates `Gridlock-macOS.zip`. Developer ID signing and notarization are separate distribution steps.
- **iPhone** — open `ios/Gridlock.xcodeproj`. The generic Release compilation in `ios/DerivedData/Build/Products/Release-iphoneos/Gridlock.app` is unsigned. For device testing select a local team, a provisioned bundle identifier and a trusted phone in Xcode. The optional `--team` argument affects the exported project only. Check the privacy manifest, permission descriptions, signature and [device acceptance](DEVICE_TEST.md) before distribution. Keep credentials out of source and shared logs.

For a separate local stress profile on a Mac, run

```sh
build/release-1.50.0/macos/Gridlock.app/Contents/MacOS/Gridlock --resolution 390x844 -- --level=22 --seed=1725 --stress-seconds=900 --stress-report="$PWD/build/stress-repeat.json"
```

### Version and license checks

1. Update `config/version` in [project.godot](../project.godot), both native short versions, build numbers and export paths in [export_presets.cfg](../export_presets.cfg). Record changes in the [changelog](../CHANGELOG.md) and measurements in [the roadmap](ROADMAP.md). Run `python3 tools/check_repository.py`.
2. On an engine change, review template dependencies, update the [notice manifest](../tools/notices.py), builder editor path, workflow version, cache key and official download digests. Review changes to the [notice index](../THIRD_PARTY_NOTICES.md), local license texts and asset hashes together. With Python 3.11 or later, run `python3 tools/notices.py --upstream` to compare the texts to pinned sources over HTTPS. This also regenerates the [Mac accessibility supplement](../tools/accesskit_notices.py) in memory, using crate checksums from upstream lockfiles. Review any differences before changing the checked-in copy. Normal builds use local files.
3. Build with the release script. Each PCK carries the original notices. A readable `LICENSES.txt` also ships at the web root, in Mac bundle resources and in the iOS app. Keep it in archives and subsequent signed builds. Inspect the final package after any additional signing or repackaging. For an independent check, run `python3 tools/notices.py --output build/expected.txt --pack build/web/game.pck --godot godot` and compare the combined text to the shipped copy.

## Measuring active traffic

Run the [frame pacing fixture](../tests/frame_pacing_test.gd) with the pinned Godot build. It tests uneven frame delivery, interpolation limits, half-speed Recovery, the demo clock and changes to 3D resolution. The exported pack also checks the baked vehicle palette and brake-light slots.

For a timed browser check, serve the Web export locally. Use a test environment with Node, Playwright, Chrome and Playwright’s WebKit installed. The game itself needs none of the test tools. Keep the browser in front, close other busy windows and run each sample separately.

```sh
python3 tools/build_release.py --web-only
python3 -m http.server 8192 --bind 127.0.0.1 --directory build/web
```

In another terminal, run the following from the project root.

```sh
node tools/web_frame_test.cjs http://127.0.0.1:8192/ desktop 60 clear
node tools/web_frame_test.cjs http://127.0.0.1:8192/ phone 60 clear
node tools/web_frame_test.cjs http://127.0.0.1:8192/ desktop 60 rain
```

The runner uses Barcelona, seed 1725, Continuous Flow and the existing isolated stress profile. The clear drive runs by day and rain runs at night. The engine skips three seconds of warmup. The report includes average frame rate, interval percentiles, the worst gap and frames below 18 ms. These are process intervals. Physical display timing, thermal stability and touch latency require device tests. WebKit uses a phone viewport on the host CPU and GPU.

Check `gameplay_shaders` as well as the frame times. It counts calls to WebGL's `compileShader` after the loading screen disappears, including the remaining warmup. For the first 20 seconds of these drives, expect zero. This route brings the first emergency beacon on screen at roughly 15 seconds. Compiling a new material here can cause a visible pause even when average FPS is close to 60.

## Open exits · Build 66

[Play Gridlock](https://michael-baker-us.github.io/gridlock/?v=1.50.0) · [Exit audit](review/exit-audit.csv) · [Verification](ROADMAP.md)

A queue on the other side of town could stop a car leaving Las Vegas, then freeze its departure when the last intersection filled. Cars now slow down through the exit stripes and keep driving when the road ahead is open. On divided streets a group now waits for enough room downstream so the opposite lane can still get out. Six cities reserve space inside short loops so a blocked district cannot strand the rest of the board. Real queues, full receiving lanes and cyclic gridlocks still matter. Traffic tuning advances to 32. Existing records, score version 4 and controls carry over. The same swipes can have different results from earlier builds.

The same Las Vegas drive at tick 340 with Rush Hour, Continuous Flow and Queue Overload off. The older build called Gridlock after one trip. The updated build has cleared ten and continues through all 92.

<p>
  <img src="review/exits/vegas-before.png" width="35%" alt="Build 65 ends the Las Vegas drive with red corners around all three junctions">
  <img src="review/exits/vegas-after.png" width="35%" alt="Build 66 has cleared ten cars at the same point in the drive">
</p>

## Seasonal flights and stadium games · Build 65

[Play Gridlock](https://michael-baker-us.github.io/gridlock/?v=1.49.0) · [Motion preview](review/life/streets.mp4) · [Flight calendar](CITY_LIFE.md) · [Verification](ROADMAP.md)

Look for passing flocks at selected stops, games on three pitches, rotating sails in Amsterdam and moving cabins in Vienna. Local dates guide five seasonal routes. These are seasonal estimates with offline support. Traffic tuning 31, score version 4, inputs and progression are unchanged.

## Score and trip progress · Build 64

[Play Gridlock](https://michael-baker-us.github.io/gridlock/?v=1.48.0) · [Before and after](SCORE_HUD.md) · [Verification](ROADMAP.md)

The taxi tracks cleared cars, outlined numbers show points, and the multiplier sits beside the current direction. Pause shows the active or changing green. Results group the record with the total and compare each source of points. The title dock shows a folded map and Tour progress, and selected tabs stay legible as the indicator slides. Reduced motion now has a switch in Settings. Traffic tuning 31, score version 4, best scores, controls and progression carry over.

## City gardens and bridge lights · Build 63

[Play Gridlock](https://michael-baker-us.github.io/gridlock/?v=1.47.0) · [Before and after](TOUR_LIGHT.md) · [Verification](ROADMAP.md)

San Francisco’s flower beds follow the grade of the winding road. Switch to night for the illuminated bridge. Look for planted roof terraces in Sydney, courtyard trees in Barcelona, neon signs in Tokyo and groups of young and mature firs in Banff. All nine fixed bridge channels have water shading tied to their banks. This release preserves traffic tuning 31, score version 4, controls and progression.


## Landmark routes · Build 62

[Play Gridlock](https://michael-baker-us.github.io/gridlock/?v=1.46.0) · [100-stop review and gallery](TOUR_PASSAGES.md) · [Verification](ROADMAP.md)

Follow a car across the Golden Gate at stop 11. Time the moving canal deck and the fixed bridge in Panama City at 59. In Victoria Falls at 80, watch the train at the end of the gorge bridge. Nine fixed bridges use the same reservations and scoring as ordinary streets. The Tour now has 392 control points.

Visitors can take a crossing in nine more cities. Passenger pickups briefly hold one lane at 50 stops. Watch the curb for passengers and the brake lights on the vehicle. The same swipe controls, stamps and score records carry over. Tuning 31 changes traffic timing on older seeds.

## Streets and arrivals · Build 61

[Play the release](https://michael-baker-us.github.io/gridlock/?v=1.45.0) · [100 street views and arrival patterns](TOUR_STREETS.md) · [Verification](ROADMAP.md)

Each city has a recurring sequence of traffic groups. Look for the crowds at the curb. Time your green for the lead street and watch which lane fills next. Controls, collection order, stamps and score records carry over. A seed from a previous version may produce different arrivals.

Try stop 11 for Lombard Street and the Golden Gate Bridge, 37 for Times Square, 55 for Sydney Harbour and 58 for Venice. The scenic bridge decks and pedestrian areas stay separate from player-controlled lanes.

## 100 World Tour stops · Build 60

[Play the release](https://michael-baker-us.github.io/gridlock/?v=1.44.0) · [Route guide](WORLD_TOUR_100.md) · [Verification](ROADMAP.md)

Swipe right once from Barcelona to reach Niagara Falls. Rome starts the nine new collections at stop 49. Every addition includes a landmark, a companion scene, colors for local vehicles, a driving goal and six Gold targets. The regional passport preserves previously earned rides and supports longer regions. On compact screens, closely spaced pins can spread out with leader lines to their real locations.

## Rotary exits · Build 59

[Play Gridlock](https://michael-baker-us.github.io/gridlock/?v=1.43.1) · [Test results](ROADMAP.md) · [Rotary regression test](../tests/rotary_test.gd)

The exit road now starts where the curved driving path ends. The approaches extend under the rim, and the elevated guardrails stop outside the circulating lane. The screenshots below show the exported Web packs at 390 × 844.

| 1.43.0 | 1.43.1 |
| --- | --- |
| ![Paris with pale gaps at both roads beyond the arch](review/rotaries/paris-before.png) | ![Paris with continuous asphalt on both sides of the arch](review/rotaries/paris-after.png) |
| ![Twin Circles with missing asphalt at the outer exits](review/rotaries/twin-before.png) | ![Twin Circles with all four exits connected](review/rotaries/twin-after.png) |

During a backup, each rotary checks for space beyond the exit before admitting more vehicles. A van can clear the ring before it waits, and traffic at a congested rotary exit drains in half a second while another junction is open. Short cars now use the one-space southbound link in Twin Circles. The control modes, scoring and ordinary intersection timing stay the same.

The Web export, locally signed Mac app and unsigned iOS project built with Godot 4.7.2. The Mac signature check and generic iPhone Release compilation passed. [On-device checks](DEVICE_TEST.md) remain open.

## District lighting · Build 58

[Play Gridlock](https://michael-baker-us.github.io/gridlock/?v=1.43.0) · [Paired city views and research](DISTRICT_LIGHT.md) · [Checks](ROADMAP.md)

Lighting is baked alongside the scene for each neighborhood, trial layout and dispatch shift. The local Web pack is 35,444,032 bytes. Existing road controls, goals, scoring, saves and weather settings carry forward.

Godot 4.7.2 exported single-threaded Web, macOS and unsigned iOS. The Mac signature verified and Xcode compiled the generic iOS Release target. Godot still warns about a missing fullsize splash setting. Xcode reports empty camera, microphone and photo library usage descriptions in the generated project. Device installation needs signing.

At 390 × 844 on Apple M3, the Web pack under desktop Compatibility measured p95 of 33.78 ms from synthetic touch-down to frame callback, 17.67 ms from a traffic grant to that callback and 19.52 ms from retry to motion. These figures exclude hardware touch and scanout.

### Rainy Tokyo at night

These runs used the packaged Mac app with Mobile at 390 × 844, seed 1725 and Continuous Flow. The two 48-second trials used FPS logging and a short sampling window. The 120-second repeat used FPS logging.

| Mac build | Duration | Median | p95 | Maximum |
| --- | ---: | ---: | ---: | ---: |
| [1.42.0 · baseline](review/gridlock-1.42.0-baseline.json) | 48 s | 16.70 ms | 17.70 ms | 56.46 ms |
| [1.43.0 · short](review/gridlock-1.43.0-short.json) | 48 s | 16.70 ms | 17.58 ms | 54.80 ms |
| [1.43.0 · tokyo](review/gridlock-1.43.0-tokyo.json) | 120 s | 16.69 ms | 17.68 ms | 1017.95 ms |
| [1.43.0 · repeat](review/gridlock-1.43.0-repeat.json) | 120 s | 16.68 ms | 17.54 ms | 1025.76 ms |

Both two-minute runs had an interval over one second. A similar outlier occurred in the 1.41 Barcelona benchmark. The logs do not isolate the cause. The shorter trials offer a matched comparison, with limited coverage of rare spikes. Check frame pacing separately on a physical iPhone in Safari and the native app.

```sh
build/release-1.43.0/macos/Gridlock.app/Contents/MacOS/Gridlock --audio-driver Dummy --resolution 390x844 -- --level=24 --seed=1725 --continuous-flow --time-of-day=night --weather=rain --stress-seconds=120 --stress-report="$PWD/build/tokyo.json"
```

## Quiet streets · Build 57

[Play Gridlock](https://michael-baker-us.github.io/gridlock/?v=1.42.0) · [Street comparisons](QUIET_STREETS.md) · [Verification](ROADMAP.md)

Road arrows show the green phase. Waiting queues mark their own curbs. Points, records and the opening countdown stay in the compact header. Existing scores, saves, traffic timing and overload settings carry forward.

Godot 4.7.2 built the single-threaded Web pack, locally signed Mac app and unsigned iOS project. The Mac signature passed verification. Xcode built the Release target for generic iOS hardware. The exporter flagged a missing fullsize splash property. The generated project still warns about empty camera, microphone and photo library usage descriptions. Signing and testing on an actual iPhone remain open.

At 390 × 844 on Apple M3, the Web pack under desktop Compatibility measured p95 of 33.18 ms from synthetic touch-down to a frame callback, 17.28 ms from a traffic grant to that callback and 20.17 ms from retry to motion. These measurements exclude hardware input and screen scanout.

## Streets in motion · Build 56

[Play the game](https://michael-baker-us.github.io/gridlock/?v=1.41.0) · [City comparisons and new networks](WORLD_TOUR_141.md) · [Verification](ROADMAP.md)

Godot 4.7.2 exported single-threaded Compatibility Web, Mobile macOS and the unsigned iOS Xcode project. The Mac signature check passed. Xcode built the unsigned Release target for generic iOS hardware. The exporter reported a missing boot splash fullsize setting. Xcode warned about empty generated camera, microphone and photo usage strings. The build has no new permission requests. A physical phone and signing are still needed for device acceptance.

At 390 × 844 on Apple M3, the Web pack under desktop Compatibility measured p95 of 33.21 ms from synthetic touch-down to a frame callback, 17.27 ms from a traffic grant to that callback and 18.97 ms from retry to motion. These measurements exclude hardware touch and display scanout.

### Frame pacing on Apple M3

The packaged release started in Barcelona on Normal with Continuous Flow and seed 1725. The Mobile renderer ran at 390 × 844. The 15-minute run had 53,919 measured frame intervals, 53,949 simulation ticks, 1,565 crossing releases and zero losses. No thermal warning was recorded by macOS at the final check.

| Run | Median | p95 | p99 | Maximum | Below 18 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| [1.38.1, 15 minutes](review/gridlock-1.38.1-stress.json) | 16.67 ms | 18.32 ms | 20.31 ms | 108.52 ms | 91.94% |
| [1.41, 15 minutes](review/gridlock-1.41.0-stress.json) | 16.67 ms | 17.62 ms | 20.16 ms | 1,020.10 ms | 96.76% |
| [1.40, 2 minutes](review/gridlock-1.40.0-stress.json) | 16.68 ms | 17.51 ms | 18.87 ms | 48.84 ms | 98.60% |
| [1.41, opening repeated for 2 minutes](review/gridlock-1.41.0-repeat.json) | 16.67 ms | 17.29 ms | 18.89 ms | 57.48 ms | 98.79% |

The higher fraction under 18 ms is encouraging. A 1.02-second stall early in the long run remains unexplained. Repeating the opening with FPS logging did not reproduce it. The interval summary does not identify the responsible frame or distinguish OS scheduling, loading and rendering stalls. Keep the maximum visible in reports and profile the opening and city changes on device. The different builds have different content and these measurements cannot isolate individual optimizations.

To repeat the sustained Mobile renderer check on the packaged Mac app, close other builds and run the following command from the repository root. The game warms up for three seconds and writes progress once a minute.

```sh
build/release-1.41.0/macos/Gridlock.app/Contents/MacOS/Gridlock --audio-driver Dummy --resolution 390x844 -- --level=22 --seed=1725 --continuous-flow --stress-seconds=900 --stress-report="$PWD/build/stress-141.json"
```

## World Tour · Build 55

[Gameplay guide and screenshots](WORLD_TOUR_ROADMAP.md) · [Balance and regression checks](ROADMAP.md)

Godot 4.7.2 built the single-threaded Compatibility Web export, the Mobile macOS app and the unsigned iOS Xcode project. Xcode compiled the Release build. The iOS exporter warned that the boot splash fullsize property was absent while writing the launch storyboard. Check its appearance on first device launch. The local Mac code signature and ZIP integrity checks passed. Generated native artifacts are in `build/release-1.40.0/`. The local Web pack is 30,265,500 bytes.

The rendered Compatibility tests on Apple M3 at 390 × 844 measured synthetic p95 of 33.21 ms from touch-down to frame callback, 19.09 ms from grant to frame and 18.72 ms from retry to motion. These figures exclude hardware input and display scanout. No physical iPhone measurements were collected.

The [two-minute packaged Mac run](review/gridlock-1.40.0-stress.json) began in Barcelona on Normal with Continuous Flow and seed 1725. At 390 × 844 on Apple M3 it averaged 59.95 fps. The 95th percentile was 17.50 ms and the longest interval was 48.84 ms. 98.60% of intervals were below 18 ms, meeting the 95% target for this short run. The earlier 15-minute test covered a longer route. Sustained performance on an iPhone remains unmeasured.

## Crossings during play

Build 54 removes event banners and road labels. The gate arms, passing vehicles and pedestrians show when a crossing is occupied. Queue warnings, point gains and the selected light remain visible. These captures show the game at 390 × 844.

| Rail Yard | Harbor Drawbridge | Tokyo |
| --- | --- | --- |
| ![Freight train passing](review/ui/rail-yard.png) | ![Boat under the raised bridge](review/ui/drawbridge.png) | ![Pedestrians in the scramble](review/ui/scramble.png) |

## Active roads and traffic recovery

Build 53 uses traffic tuning 27 and scoring version 4. [Mint arrows](GAME_DESIGN.md#road-feedback-and-recovery--1381) follow the current light or flash on the last successful Single release. The updates also cover city surges, crash recovery, safe merges and mission boundaries in Rotterdam and Monte Carlo. Previous scores and stamps remain available.

| Before the first swipe | Up or down | Left or right |
| --- | --- | --- |
| ![Tokyo before a swipe](review/ui/road-arrows-0.png) | ![Tokyo with vertical traffic active](review/ui/road-arrows-1.png) | ![Tokyo with horizontal traffic active](review/ui/road-arrows-2.png) |

The [packaged Mac benchmark](review/gridlock-1.38.1-stress.json) started in Barcelona on Normal, seed 1725, using Continuous Flow. At 390×844 on Apple M3 it recorded 53,987 frames over 900 seconds with simulation workers and exports stopped. 91.94% were below 18 ms. That misses the historical 95% frame pacing target despite averaging 59.99 fps. The system reported no thermal warnings. The 95th percentile was 18.318 ms, the 99th was 20.310 ms and the maximum was 108.520 ms.

Two earlier 15-minute runs used the same display and starting city during development. The [first candidate](review/gridlock-1.38.1-first-pass.json) recorded 99.00% below 18 ms. Peak draw calls rose from 186 on build 52 to 187. A [second candidate](review/gridlock-1.38.1-under-load.json) recorded 94.67% during concurrent exports and simulations, below the 95% goal. These measurements describe desktop performance. See the [device checklist](DEVICE_TEST.md) for iPhone acceptance.

## Tour Arcade

Build 52 uses traffic tuning 26 and scoring version 4. The [implementation tracker](TOUR_ARCADE_PLAN.md) covers the changes, balance sample and outstanding device checks. The release suite runs the Arcade fixture from source and against the exported pack. The local leaderboard and image export need no backend. Score version 3 remains available as a previous record. Existing city clears count toward the passport.

## Optional Queue overload

Build 51 adds [Gridlock only](GAME_DESIGN.md#gridlock-only--137) in Settings. The new local preference defaults to on for Queue overload, including older saves. Players keep existing records and progression.

## World Tour congestion

Build 50 advances traffic tuning to 25. Scoring stays at version 3. The [new pressure and exit rules](GAME_DESIGN.md#world-tour-congestion--136) apply to regular and daily World Tour runs. Existing records and Bonus and Special rules are preserved. The new spillback fixture runs against both source and the Web pack.

## Live city conditions

Build 49 adds an optional Live switch to Time & weather. [Open-Meteo](https://open-meteo.com/en/docs) supplies model data adapted to five game weather presets and four lighting presets under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The source button links to the [provider licence and attribution](https://open-meteo.com/en/licence).

The static Pages build and native apps make a direct HTTPS request only when Live is selected for a real course. It contains the course coordinates. As with any direct connection the provider receives the request IP. No device location, save file or traffic commands are sent. There is no API key or server to configure. This release assumes noncommercial use under the [free service terms](https://open-meteo.com/en/terms). Revisit the service plan before enabling ads, subscriptions or other commercial distribution. A paid API key belongs behind a service controlled by the publisher.

The offline test suite injects responses without requiring the external service. For a live check enable Live, compare Barcelona and Tokyo, then remove network access and try a new city. [Device checks](DEVICE_TEST.md) cover background changes, saved preferences and returning from Tour dailies.

## Version 1.34 city postcards and continuous signals

Build 48 keeps scoring version 3 and advances traffic tuning to 24. The [implementation record](TOUR_1_34.md) covers the daily city, four marks per stop, exact in-session return from detours, committed amber changes, arrival forecasts, Special efficiency targets and release tests. Five portrait sizes passed 634,746 layout checks. All 96 repeat-command pairs matched.

Open checks include physical iPhone memory and latency, human difficulty calibration, recognition of the new cues and voluntary retries. See the [device checklist](DEVICE_TEST.md).

## Streaks and Rush Hour

Build 47 introduces scoring version 3 and traffic tuning 23. World Tour adds timed signal changes in Busy and Rush Hour, faster arrivals in the last third and revised queue pressure. Road scores now reward consecutive quick trips. The new record table preserves earlier scores separately. [Review and verification](SCORE_AND_DIFFICULTY_REVIEW.md)

## Tokyo pedestrian crossing

Build 46 fixes a group of pedestrians moving along a live lane in Tokyo. [The new crossing](review/world/tokyo-walk.gif) uses four sidewalk queues, two diagonal waves and a visible walk countdown. The simulation still controls vehicle clearance, pressure and reopening. The Web pack built locally is 30,597,624 bytes.

## Swipe to browse

Build 45 adds horizontal browsing and an upward start gesture to the [title screen](review/ui/tour-home.png). The logo and controls stay in place while the streets slide. The arrows also work by tap. Reduced motion removes the slide. Gameplay, scoring and saves retain the 1.30 rules.

The local Web pack is 30,598,540 bytes.

## World Tour home

Build 44 opens in Barcelona or the last chosen Tour city. The [title, map and Bonus screens](review/ui/tour-home.png) show the new navigation. Progress across 48 destinations appears on the title and results. Bonus contains the 21 original roads, daily challenge and Specials. Existing scores and unlocks carry forward. Traffic rules and tuning are unchanged.

The local Web pack is 30,598,876 bytes. Web, macOS and unsigned iOS exports were generated with Godot 4.7.2.

## World Tour districts in 1.29.0

Build 43 adds 75 junctions to the 48 [World Tour stages](WORLD_TOUR_REVIEW.md), with individually designed paths, landscape and vehicle details. Tuning 22 changes the rate of traffic in several districts. Existing scores and saves remain in place. The local Web pack is 30,595,244 bytes, up 6,740,752 bytes from 1.28. The gallery images are documentation and are excluded from the export.

## iPhone controls and HUD in 1.28.0

Build 42 adds [raised controls and a sliding menu](SOL_UI_OVERHAUL_PLAN.md#iphone-controls-in-128), a progress strip inside the driving HUD and a compact pause summary. Reduced motion keeps touch feedback and skips the transitions. The web build uses the browser preference for a new profile. The local Web pack is 23,854,492 bytes. Traffic, scoring and existing records are unchanged.

## 3D World Tour

Build 41 adds [raised terrain and 48 rotating landmark previews](SOL_WORLD_TOUR_PLAN.md#3d-world-tour-in-1270) to the existing map. The local Web pack weighs 23,841,612 bytes, down 435,752 bytes from 1.26.0. The map uses one offline land mask and builds the visible geometry in Godot. Road rules, records and saved selections are unchanged.

## Interactive World Tour map

Build 40 opens World Tour on a [map of all 48 destinations](SOL_WORLD_TOUR_PLAN.md#interactive-map-in-1260). The collection list remains available from the same sheet. The local Web pack is 24,277,364 bytes. The map uses bundled textures and existing records. Save files, scoring and traffic rules are unchanged.

## Landmark update 1.25.0

Build 39 includes 48 original landmark models, regional street details and terrain. See the [renderer gallery](WORLD_TOUR_SCENERY.md) and [verification record](ROADMAP.md). Scoring and traffic tuning are unchanged.

## World Tour 1.24.0

The 48-destination expansion adds a separate picker section and 48 new static authored scenes. The Web and native packages were baked with the pinned engine and verified for all 69 roads and the three dispatch shifts. The build and verification logs are in the local `build/release-1.24.0/verification/` directory. The [Pages deployment](https://github.com/michael-baker-us/gridlock/actions/runs/51435676293) succeeded, the hosted pack passed the focused fixture, and WebKit and Chromium verified the new selection and reload path. Desktop stress samples and the hosted pack digest are recorded in the [roadmap](ROADMAP.md). See the [implementation record](SOL_WORLD_TOUR_PLAN.md) for tested outcomes and adaptations.

Version 1.23.0 (build 37) expands the environment across all 24 boards. All road scenery uses 1,088 registered sites, of which 630 project into the 390 × 844 reference frame. The static scene vertex count is 759,791 over 21 road levels. The Web game pack is 5,880,632 bytes (29.4% larger than 1.22.1). The procedural and baked static batches retain the existing materials and traffic geometry. The 40,423 scenery, 1,733 condition, 941 interaction, 54 special integration, 107,710 UI layout and 84 UI navigation checks pass. Mac, unsigned iPhone and Web builds succeeded with Godot 4.7.2. The [Pages workflow](https://github.com/michael-baker-us/gridlock/actions/runs/51418538048) deployed commit `bd8afaa`. The downloaded 5,880,632-byte game pack contains version 1.23.0. [Pictures and audit](SOL_NEIGHBORHOOD_SCALE_PLAN.md).

Three completed 60-second Downtown night/rain samples per package on Apple M3/Metal at 390 × 844 with seed 1725 and Continuous Flow gave median frame p95 of 17.70 ms in 1.22.1 and 17.63 ms in 1.23.0. The median fractions of intervals below 18 ms were 96.72% and 96.86%, both had 65 peak draws and 32 ms median scene setup, and all six runs recorded zero losses. The first baseline window closed after 21.85 seconds, so a fourth baseline run replaced that partial sample. The extra static geometry and package size exceed the original art review targets. The measured rendering cost stayed within the proposed 1 ms p95 tolerance. Desktop samples leave physical-phone performance open.

All three rendered swipe smokes passed, and synthetic input p95 measured 16.88 ms for touch-down, 33.57 ms for grants and 16.84 ms for retry motion with zero failures. The downloaded package passed 40,311 scenery checks across four portrait sizes, 54 special integration checks and 84 navigation checks. Local and live WebKit and Chromium passed compact and standard touch navigation. Both live engines opened all three redesigned dispatch shifts and returned to the title. The two campaign runs passed 286 checks, and replay logging passed 1,324 checks. The archived live pack SHA-256 is `5ae23b8292ead19dcbe74af05fa151ade018f9236a0417c4b059e780deb4c393`. The model, arrival director, scoring, progression, and dispatch-rule scripts have identical contents to 1.22.1. The extensive prior model-only policy and endurance runs remain applicable.

Version 1.21.0 (build 34, special rules 1) adds three vehicle-specific shifts with independent score records and a shared Specials picker. The boat lock uses capacity and changing water levels, the railway uses a short passing siding, and the runway uses protected landing intervals, wake and moving go-arounds. All 1,800 specialist policy trials completed their test horizon with correct score accounting. All 360 informed attempts cleared and every idle attempt expired. The 1,872 special rule checks, 54 integration checks, and 21-road regression suites passed. Both campaign suites passed. Local WebKit and Chromium completed each special and restored their three saved records after reload. [GitHub Pages workflow 51230148978](https://github.com/michael-baker-us/gridlock/actions/runs/51230148978) deployed commit `b677a0b`. The downloaded 1.21.0 game pack passed all 54 special integration checks. Live WebKit cleared the three shifts with 208, 195 and 220 points, and Chromium cleared them with 214, 184 and 239. Both restored their three records after reload. Three rendered road input smokes passed. The controlled active-input desktop timing repeat measured 20.13 ms p95 grant latency and 17.57 ms p95 retry motion with zero input failures. See the scoring and timing evidence in the special dispatch plan. See the [special dispatch plan](SOL_SPECIAL_DISPATCH_PLAN.md).

Version 1.20.0 (build 33, traffic tuning 21, scoring version 2) adds variable per-trip points, a short-wait bonus and a Nonstop bonus. Results include a score breakdown and same-traffic comparisons. Classic records remain available and finite records require successful completion. See the [scoring implementation and balance results](SOL_SCORING_PLAN.md). All 756 study traces and awards matched the 1.19 baseline and scoring predictions. Both full campaigns passed. Local WebKit and Chromium completed Market Corner with 234 and 233 points respectively, and both displayed their saved records after reload.

All 1,260 endurance runs validated 3,826,745 ticks. All 126 policy comparison groups passed, with 2,386/2,400 informed finite clears. The 1,399 traffic, 29 two-lane, 66 new-route, 20,901 scenery, 1,733 conditions, 939 interaction, 286 progression, 297 migration, 32 rewards and 1,324 playtest checks passed. The Mac bundle passed code-sign verification and its ZIP passed integrity checks. The unsigned iPhone build succeeded.

GitHub Pages [workflow 51223724359](https://github.com/michael-baker-us/gridlock/actions/runs/51223724359) deployed commit `d20e9cf`. The live game pack passed 32 reward checks, and WebKit and Chromium each completed Market Corner with 232 points and displayed the persisted best after reload. Physical iPhone validation and human evaluation remain open.

Version 1.19.0 (build 32, tuning 21) adds Maple Street and Station Square in a new Lanes chapter. Opposing through lanes share a green and the two dedicated turns at Station Square use separate reservations. Turning traffic enters a shared physical through queue. The player can drain a blocked exit while the other turn continues.

The two-lane fixture passed 29 checks. The tuned endurance sweep checked 309,848 ticks in 120 runs with zero invariant failures, and all 24 informed-policy groups reached at least 18/20 clears across both controls, three difficulties and two sets of seeds. Informed play cleared 477/480 attempts, and every idle and vertical-only attempt overloaded. [Tuning data](review/two-lane-tuning-1.19.csv). The 1,385 traffic, 66 route, 20,901 scenery, 1,733 conditions, 937 interaction, 286 progression, 296 access/migration, 31 rewards and 1,324 playtest checks passed. The automated campaign reached Coastal Loop in both controls through all 20 finite neighborhoods without retries. The compact left-thumb and large projected right-thumb renderer smokes passed. All 114 matched traffic traces for the original 19 boards agree exactly with 1.18.0.

The Mac app, Mac ZIP, unsigned iPhone target and Web export built locally. GitHub Pages workflow 51162825082 deployed commit `da42275` successfully. At 390×844, both local and live WebKit and Chromium opened both new boards through the Lanes chapter and exercised their swipes without script errors. The 390×844 responsiveness fixture passed with a 17.39 ms grant-to-render p95 on the Mac. [Maple Street](review/maple-street-1.19.png) and [Station Square](review/station-square-1.19.png) show the original renderer. Physical iPhone and human comprehension checks remain pending.

Version 1.18.0 (build 31) ships the five chapters from the [level progression review](SOL_LEVEL_ORDER_PLAN.md). The order introduces linked streets, routes and elevation, timed traffic and rotary pressure, then Downtown before Coastal Loop's endless run. Local records, prior access and seeded daily challenges migrate using stable board IDs. Traffic tuning remains 20.

The full campaign cleared in both control modes without retries. The 262 progression checks, 292 route/migration checks, 933 interaction checks, 31 rewards checks, 1,324 replay checks, 1,287 traffic checks, 62 route checks, 19,995 scenery checks and 1,569 conditions checks passed. The 262 campaign checks also passed in the exported Mac pack, and the 292 migration checks passed in the exported Web pack. All 114 deterministic traffic traces match 1.17.0. Mac signing and Web ZIP integrity passed, and the unsigned iPhone target compiled.

GitHub Pages workflow 51157819371 deployed commit `f48a1af` successfully. The downloaded live Web pack passed all 292 route/migration checks. At 390×844, both WebKit and Chromium selected the eight open routes and Old Town, checked the five chapter tabs and advanced through real clears from Market Corner to Park Avenue to Old Town. Both browser runs completed without script errors. Chromium used disabled audio output to isolate the known local Web Audio device warning. Physical iPhone validation and human playtesting remain pending.

Version 1.17.0 redesigns the nineteen neighborhood streetscapes with deterministic authored land uses, continuous footpaths, building frontages, physical terraces and local landmarks. The eight experimental routes have individual compositions. Baked solids decreased from 839,950 to 531,725 vertices across the nineteen scenes, and static roof labels decreased from 143 to four. The Web game pack decreased from 6,177,900 to 4,090,536 bytes. The user-facing version advances to 1.17.0 (build 30) and the simulation remains tuning 20.

The source scenery suite passed 19,995 checks across 375×667, 390×844 and 430×932. The 1,287 traffic, 62 route, 1,569 conditions, 933 interaction, 1,324 logging/replay, 31 rewards and 60 progression checks passed. All 114 matched baseline traces across nineteen levels, both controls and all three difficulties agreed, including vehicle positions, reservations, pressure and events. Mac, unsigned iPhone and Web exports built successfully. See the [redesign plan](SOL_STREETSCAPE_PLAN.md) for the individual art briefs and the [scenery audit](review/scenery-1.17.csv) for the packaged figures. Human preference and physical-device checks remain pending.

The 1.17.0 Pages build at `9acd75e` deployed successfully in workflow 51087629408. The downloaded live PCK passed 19,911 scenery checks and 62 route checks. Both Chromium and WebKit selected and swiped through all eight experimental routes. WebKit reported no errors. Chromium reported the same five audio device/renderer warnings on repeated 1.17 tests and the isolated 1.16 control, with no game script errors. This comparison establishes that the warning predates the art change. Actual audio playback on a physical device remains unverified.

The following 10-second packaged desktop stress samples used day/clear, the same seed, 390×844 and continuous flow on the same Apple M3.

| Board | Version | Frame p95 (ms) | Peak draw calls | Setup (ms) | Frames below 18 ms |
|---|---:|---:|---:|---:|---:|
| Terminal Loop | 1.16 | 16.89 | 59 | 39 | 99.17% |
| Terminal Loop | 1.17 | 18.22 | 47 | 25 | 93.67% |
| Spiral Terrace | 1.16 | 18.36 | 68 | 29 | 91.17% |
| Spiral Terrace | 1.17 | 18.28 | 52 | 22 | 92.33% |

Both boards showed fewer draw calls and shorter setup. The short Terminal sample had a higher p95. These samples establish local rendering cost and are insufficient to certify sustained phone performance. Before/after captures and the footprint views are in `build/streetscapes/`. The terminal tour and all-board sheets are in `build/release-1.17.0/screenshots/` and the [all-neighborhood gallery](review/streetscapes-1.17.png) is included in the repository.


Version 1.16.0 adds Spiral Terrace. Traffic enters two ground-level intersections, follows a broad climbing half-turn ramp and passes two further intersections on an upper deck. Independent reservations and 3D road geometry support simultaneous upper and lower traffic. The new route is directly available under Neighborhoods → More.

Version 1.15.0 adds seven experimental neighborhoods directly to the picker. Per-stop directions, active grade-separated roads, automatic merges and forks, garage waves, staggered tram closures and service-vehicle interventions run on the existing deterministic traffic simulation. The two classic progression tracks retain their original layout IDs.

Version 1.14.0 keeps queue pressure running through drawbridge and railway closures in both control modes. Players see a closing countdown at each gate, a warning when a blocked approach fills, and specific loss feedback. Gate approaches have a larger fixed pressure budget, with the same per-space charge throughout the cycle. The six-second railway and seven-second bridge closures retain their timing.

Version 1.13.0 makes Continuous Flow the default for fresh profiles. Up/down swipes turn both vertical directions green and left/right swipes turn both horizontal directions green. Cars follow the shared green through available crossings. Existing reservations, queue pressure and timed gate rules protect conflicting traffic. The original directional single-release mode is still an option and saved preferences and scores are retained.

Version 1.12.0 adds dynamic Morning, Day, Sunset and Night lighting and Clear, Overcast, Rain, Snow and Fog across every board. Auto varies each condition using the run seed. Manual settings apply immediately in Pause → Time & weather. The presentation remains independent of the traffic simulation and existing records.

Version 1.11.0 adds the simpler car-target HUD, clearer road feedback, same-seed practice, nonstop trip records, named neighborhood selection, earned stamps, staged settings and an offline daily drive. The traffic timing and score rule retain tuning 16.

Version 1.10.1 fixes a pause between successive groups traveling on the same green. New arrivals and cars from upstream crossings can join a moving reservation in their own lane. Switching direction stops new followers, and existing reservations clear safely. Single-release controls and saved records are unchanged.

Version 1.10.0 adds the optional Continuous Flow setting. Each swipe selects a green travel direction across the board. Matching vehicles automatically reserve free crossings as they approach. A new swipe selects the next light even while earlier vehicles are moving through a crossing. Green curb markers and a persistent directional status show the current selection. Red queues build pressure while green traffic passes, and pressure pauses behind physically blocked crossings and closed gates. Single-release mode remains the default. Each mode and difficulty has independent best scores and shares the neighborhood unlocks.

Version 1.9.0 adds Queue Overload on every board. After a three-second countdown or the first successful swipe, stopped vehicles build pressure whenever their crossing is available. A growing curb bar and a directional prompt warn the player. Releasing a group resets its bar. Five stopped spaces fill an empty bar in five seconds on Normal, four on Busy and three on Rush Hour. A neglected queue ends the run and stays highlighted. Gridlock still means the entire network is physically deadlocked. Incoming vehicles drive into view from offscreen.

Version 1.8.0 introduces Normal, Busy and Rush Hour difficulties on every neighborhood. Busy schedules traffic at 1.5 times the standard rate and Rush Hour doubles it. Opening queues grow within the existing road capacities, and finite clearance targets scale with the arrival rate. Each difficulty has its own records, and unlocks are shared. The selected difficulty is saved locally.

Version 1.7.2 adds a persistent in-game speaker toggle and resumes web audio on trusted touch-release, mouse and keyboard gestures, including after browser interruptions.

Version 1.7.1 corrects all three rotaries to a shared counterclockwise circulatory lane for right-hand traffic. Every approach uses the same lane radius and arc tangents, with an uninterrupted half-circle between its entrance and exit. A single painted arrow indicates that circulation direction.

Version 1.7.0 expands the visual identities of all eleven neighborhoods. Downtown has a five-tower skyline; Park Avenue has suburban homes, garages, playgrounds and pools; Rail Yard has a weathered freight depot, repair yard, boarded buildings and salvage lots; Coastal Loop has a continuous sandy coastline with palms and beach furniture; Garden Bend has a miniature football stadium. The farm barn, harbor crane, alpine lodge, clock tower and botanical conservatory add further authored landmarks. The road networks, traffic tuning, controls, progression and local records are preserved.

Version 1.6.0 adds three neighborhoods in a separate progression row. Old Town uses only straight slanted streets and three skewed crossings. Garden Bend joins two staggered intersections with one long curved road. Crescent Circle uses two long curved links and three crossings, including another rotary. The original eight layouts, scores, seeded outcomes and progression are preserved. Old Town is unlocked immediately in the pause menu, and its completion unlocks Garden Bend, then Crescent Circle.

Version 1.5.0 expands Gridlock to eight neighborhoods with two timed obstacle types, a second playable rotary, a raised curved roadway and an endless winding street grid. The drawbridge and railway wait for all reserved vehicles to clear before closing, reopen automatically and permit other streets to continue flowing. The expanded level picker supports all eight neighborhoods. Existing scores and unlocks migrate in place.

Version 1.4.1 tightens the portrait camera around playable approaches and intersections. At the reference 390×844 viewport, vehicle scale increases by approximately 16%, 13%, 29% and 11% across Market Corner, Park Avenue, Bakery District and Downtown.

Version 1.4.0 introduces genuine network gridlock. Releases can spill back into an occupied crossing, and the run ends only when every crossing is physically blocked, all vehicles are stalled and no directional release remains. The Downtown streets form a directed cycle. Amber blockage markers, clear recovery hints and a red intersection-by-intersection loss display accompany the new rule.

Version 1.3.1 completes the local release-readiness pass. It retrieves any outstanding background scene-load resources when the game exits, and adds a packaged, network-denied full-progression and lifecycle test.

Version 1.3.0 turns the Bakery District roundabout into a controlled fourth junction. Eastbound and southbound vehicles enter on the corresponding global swipe, follow a safe curved path and score only after the final rear clears. Its shorter approaches hold three space units. The four neighborhoods, one-thumb control, baked visual scenes and saved unlocks remain part of the game.

Version 1.2.1 combines each car and van into a single colored solid mesh, renders vehicle shadows as one instanced batch and bakes the four static neighborhood scenes during release generation. The next neighborhood loads ahead of the level transition. Original procedural scenery remains available for source development.

Version 1.2.0 expands the original isometric town with continuous off-screen streets, four distinct visual landscapes, village and civic building types, a river bridge on an active road and a landscaped scenic roundabout in Bakery District. Cleared cars now follow visible exit routes until leaving the camera. The three controlled crossings in Bakery District and existing gameplay rules are preserved.

Version 1.1.2 accelerates later traffic and adds rotating surges, a contextual first global-release hint and a temporary jam countdown strip along the affected queue.

Version 1.1.1 removes the circular intersection direction indicators and ongoing reservation arcs. Road arrows, car brackets, brief release pulses and jam warnings remain.

The current build implements global directional traffic control in twenty-one original angled voxel-style street layouts. One swipe releases all eligible groups heading in that direction. Cars obey exclusive intersection reservations and safe bumper spacing, including when a downstream queue backs up into the intersection. Twenty boards have clearance goals and Coastal Loop has endless escalating arrivals. Progress, per-level scores and preferences persist locally.

## Artifacts

The generated release directory is `build/release-1.21.0/`.

| File | Purpose |
| --- | --- |
| `macos/Gridlock.app` | Standalone universal macOS app, locally ad-hoc signed |
| `Gridlock-macOS.zip` | Archive of the Mac bundle |
| `ios/Gridlock.xcodeproj` | Generated native iPhone project |
| `ios/DerivedData/Build/Products/Release-iphoneos/Gridlock.app` | Unsigned arm64 native compilation |
| `screenshots/` | Authentic captures of the scoring HUD, result, replay, pause, daily, endless and timed-obstacle screens |
| `verification/` | Release build logs and verification reports |

Use `python3 tools/build_release.py` with the pinned Godot 4.7.2 editor, matching export templates and Xcode. Earlier generated releases remain in their versioned directories. The project requires Apple signing for iPhone installation and normal external Mac distribution.

## GitHub Pages web package

The current game can be exported to `build/web/` with `python3 tools/build_release.py --web-only`. The build snapshot selects the Compatibility renderer, bakes the neighborhoods and uses the single-threaded Web template. The generated entry page adapts to portrait phone screens and centers the game on landscape desktop screens. `.github/workflows/pages.yml` builds and deploys the static site on pushes to `main` or a manual workflow run, once GitHub Pages uses GitHub Actions as its publishing source.

The local static server was tested at a project-style subdirectory (`/web/`) in Chrome. The desktop 900×844 viewport produced the centered 390×844 canvas; mobile emulation used the full 390×844 viewport. Both a mouse swipe and a simulated touch swipe cleared three cars, and the best score persisted across a reload through browser IndexedDB. Browser console capture confirmed WebGL 2 Compatibility rendering, `crossOriginIsolated=false`, and no script or loading errors. The web export and browser evidence are in `build/web/` and `build/web-verification/`. Version 1.10.0 was deployed at [Gridlock](https://michael-baker-us.github.io/gridlock/), verified on 21 December 2026 from main commit `a53ab2e`. The [Pages deployment](https://github.com/michael-baker-us/gridlock/actions/runs/50829339632) succeeded.

## Version 1.16.0 verification

- Tuning 20, build 29. Spiral Terrace cleared all 120 pressure-aware simulations across the two control modes and three difficulty settings. Sixty endurance runs checked 152,368 ticks of spacing, crossing reservations and score accounting.
- All 108 legacy traces on seed 1725 matched the packaged 1.15.0 model over 1,800 ticks or until termination. The 62 focused-route, 1,287 traffic, 2,241 scenery, 933 interaction and 1,569 atmosphere checks passed. Individual fixtures verify continuous climbing, the four-stop trip, independent cross traffic on the two decks and replay determinism.

- Mac, unsigned iPhone and Web exports succeeded. The downloaded [Pages deployment](https://github.com/michael-baker-us/gridlock/actions/runs/51074991110) for commit `5eb2939` passed 1,287 traffic and 62 focused-route checks. Live Chrome and WebKit selected Spiral Terrace and exercised both phases in a 390×844 phone viewport. Captures are in `build/web-verification/1.16.0-live/`. Physical iPhone and human playtests remain pending.

## Version 1.15.0 verification

- Tuning 19, build 28. Twenty seeds across seven experimental routes, two controls and three difficulties yielded 833 of 840 clears for the pressure-aware policy. Every group met the 18-of-20 benchmark. On Rush Hour, Terminal Loop cleared 20/20 with the informed Flow policy and 9/20 with either fixed cadence. Skyway cleared 20/20 informed and 15/20 or 14/20 fixed. Garage, Highway Merge and Express Exit still clear readily under fixed rotation. These are playable prototypes for evaluating new interactions, with further decision-depth tuning and human feedback pending.
- Source checks cover 1,235 traffic rules, 47 focused route and replay assertions, 2,097 scenery checks, 931 interaction checks, 1,324 replay checks, 60 classic progression checks, 31 reward checks and 1,487 atmosphere checks. All 66 classic traces on seed 1725 matched the packaged 1.14.0 model over 1,800 ticks or until terminal state. Mac, unsigned iPhone and Web exports completed. The local capture directory includes real phone-sized gameplay.
- The 420 new-route endurance runs validated 1,293,313 ticks. The 1.15.0 GitHub Pages deployment succeeded from commit `8936bc8`. Its downloaded package passed 1,235 traffic and 47 focused route checks. Chrome and WebKit selected and exercised all seven new routes at 390×844.
- The optional full-lap circuit, school crossing, sweeper and multi-garage wave are later experiments. Physical iPhone and observed human playtests are still pending.

## Version 1.14.0 verification

- Godot 4.7.2, tuning 18, build 27. The source suites passed 943 traffic, 1,398 scenery, 1,324 replay, 916 interaction, 60 progression, 31 reward and 913 condition checks. New fixtures verify per-space pressure during draining and closure, preservation of the meter on a rejected swipe, a grant-based reset after reopening, and overload before reopening across both gate levels, difficulty settings and controls.
- The focused gate policy comparison exercised 720 runs with 0.75-second swipe opportunities. The pressure-aware policy cleared 235 of its 240 runs, including 80/80 Normal, 80/80 Busy and 75/80 Rush Hour. Every combination met the 18-of-20 benchmark. The 120 gate endurance runs validated 354,745 ticks of vehicle spacing, ownership and scoring.
- Mac and unsigned iPhone device builds and Web export succeeded. Phone-sized packaged-renderer captures of the closing countdown, critical gate queue and gate overload are in `build/release-1.14.0/screenshots/`. Physical-device and human playtests remain pending.

- The packaged Mac and Web builds passed 943 traffic, 60 progression and 31 reward checks each. [GitHub Pages deployment](https://github.com/michael-baker-us/gridlock/actions/runs/50964814753) succeeded for commit `40fe804`. The downloaded Pages package passed 943 traffic and 31 reward checks. Live Chrome and WebKit exercised both gate neighborhoods through closing and closed phases, with visible pressure bars, countdowns and no runtime errors. Browser captures are in `build/web-verification/1.14.0-live/`.

## Version 1.13.0 verification

- 847 rule checks passed against source and both local exported packages. Dedicated fixtures exercise a held up/down or left/right phase on Downtown, incoming vans, successive crossings and safe perpendicular phase changes. Every board and difficulty continues to overload when one green phase is held indefinitely. An additional audit held each phase independently on all eleven layouts and three difficulties (66/66 overloads). The 330 Continuous Flow endurance runs covered 1,013,282 ticks with no spacing, crossing ownership or score violation. All 33 paired policy comparisons passed. A pressure-aware policy completed 600/600 finite trials and survived 150 seconds in 59/60 endless trials.
- 916 interaction checks, 1,324 replay checks, 1,398 scenery checks, 25 reward checks, 913 weather checks and 60 packaged offline progression checks passed. Fresh profiles default to Continuous Flow, legacy profiles without a stored preference use that default, and explicit stored preferences are preserved. Both compact and large rendered swipe tests passed.
- A 60.014-second packaged night rain test in Downtown cleared 89 vehicles with no losses and 99.28% of frame intervals below 18 ms (p95 17.14 ms).
- Local and live Chrome and WebKit builds verified default Flow on a fresh profile, swiping down to activate the up-only first road, swiping left to release all three horizontal streets on Old Town, and persisting the mode across reload. Mac, unsigned iPhone and Web exports succeeded. [GitHub Pages deployment](https://github.com/michael-baker-us/gridlock/actions/runs/50963078261) succeeded for commit `3f78952`. The downloaded Pages package passed 847 traffic and 25 reward checks. Live browser evidence is in `build/web-verification/1.13.0-live/`.

## Version 1.12.0 verification

- All 913 condition checks passed in source, Mac package, local Web package and downloaded published Web package. All twenty concrete combinations apply to each of the eleven neighborhoods without replacing the current model, vehicle mesh, camera or scene. Tests cover manual and Auto choices, replay seeds, changing conditions during a paused run, reduced motion, local persistence and switching neighborhoods.
- Traffic, scenery, input, replay, progression and rewards regressions passed at 790, 1,398, 892, 1,389, 59 and 24 checks respectively. The packaged offline progression passed all 59 checks. Compact and large rendered controls passed, and synthetic input p95 measured 33.71 ms. Real rendered previews include morning, day, sunset, night, clear, overcast, rain, snow, fog and combined conditions. The 375 × 667 picker and large screen controls fit.
- A 60.011-second packaged Downtown stress run at Night and Rain recorded 3,598 frame intervals with 95.53% below 18 ms, p95 of 17.83 ms and maximum 39.56 ms. It cleared 83 vehicles with zero losses. The desktop benchmark covers the new active weather shaders.
- Local and published Chrome and WebKit verified night rain, switching to snow, changing neighborhoods, persisting choices across reload, and switching back to day clear. Browser screenshots are in `build/web-verification/1.12.0-live/`. Both native exports and Web export succeeded. [GitHub Pages deployment](https://github.com/michael-baker-us/gridlock/actions/runs/50922131525) succeeded for commit `c25da98`. Physical iPhone verification remains pending.

## Version 1.11.0 verification

- All 790 traffic, 892 interaction, 1,389 replay and 1,398 scenery checks passed. The 660 endurance runs across both modes and all three traffic difficulties validated 2,072,026 ticks. All 66 policy comparison groups passed. The pressure-aware policy cleared 600/600 single-release finite levels and 595/600 Continuous Flow finite levels. Endless survival at 150 seconds was 60/60 and 58/60 respectively. Continuous Flow results matched the 1.10.1 policy log exactly. The playtest summarizer fixture passed, including legacy logs and same-seed replays. Model checks include nonstop trips, initial waits, mid-route stops, three-stop vans, simple crossings and simultaneous winning-tick final clearances. The 24-check rewards suite compares identical seed replays, checks staged settings and cancellation, menu navigation, daily stamps and score isolation. Native, local Web and deployed Web packages passed the focused suite. The native package passed the 59-check offline progression suite.
- A 90-second Continuous Flow stress run on the final Mac package rendered 5,338 intervals, with 99.68% below 18 ms and p95 of 16.99 ms. It cleared 101 cars with no losses. The maximum interval was 1,020.82 ms during the concurrent verification run. The 15-minute benchmark from 1.10.0 remains historical evidence. Physical-phone performance still needs validation.
- On macOS, both compact left-thumb and large projected-axis rendered tests passed. Synthetic input timing measured 33.51 ms p95 for grants and 16.78 ms for retries. These are renderer callback measurements.
- The isolated phone-sized WebKit and Chrome browsers on the published 1.11.0 build passed staged controls, held green arrivals, real Market Corner completion, entering and leaving the daily drive, reload persistence and navigation to Old Town. The final deployed package from commit `d6e447f` also passed all 24 reward checks. See [deployment](https://github.com/michael-baker-us/gridlock/actions/runs/50919575690) and `build/web-verification/1.11.0-final/`. Both browser engines passed again against the final deployment.

## Version 1.10.1 verification

- Godot 4.7.2, tuning 16, build 23. All 783 traffic, 1,389 replay, 875 interaction, 1,398 scenery and 59 network-denied packaged progression checks passed. Seven close-following fixtures reproduced stops on the old model and passed on the fix. Coverage includes switching during a moving line and denying followers during bridge closure. The 330 Continuous Flow endurance runs across three difficulties checked 1,010,117 ticks without a spacing, ownership or scoring violation.
- For each legal direction on all eleven boards and three difficulties, seed 1725 received one swipe. Other approaches were empty and timed gates were held open. Runs ended at completion or 30 seconds. Across 93 trials, vehicles observed motionless at a green stop line fell from 129 in the previous package to zero in the new Web package. Of the 1,520 vehicles cleared in the new trials, 886 crossed multiple intersections.
- Mac, unsigned arm64 iPhone and Web builds succeeded. Compact left-thumb and large projected-axis rendered smoke checks passed. Single-release traces from both packages matched on every level and difficulty with seed 1725, sampling vehicle position, grants, score and pressure every second and at the end of each run. No physical device validation was performed.

## Version 1.10.0 verification

- The traffic suite passed 655 checks, including changing lights during an occupied crossing, automatic later arrivals, both timed crossings, and loss when holding a single direction across all eleven neighborhoods and three difficulties. The 1,388 replay checks include both control modes.
- The 875 interaction checks, 1,398 scenery checks and 59 packaged network-denied progression checks passed. Rendered compact and large swipe tests and synthetic responsiveness passed.
- The 330 Continuous Flow endurance simulations checked 1,025,648 ticks across all levels and three difficulties without a spacing, scoring or reservation violation. The shared policy test uses 20 seeds per board and difficulty, with 0.75-second swipe opportunities. Pressure-aware control achieved 597/600 finite clears in Continuous Flow and 57/60 endless sessions reached 150 seconds. Single release achieved 600/600 and 60/60 respectively. On Rush Hour Coastal Loop, the fixed direction rotation survived 1/20 Continuous Flow sessions and first-available selection survived 0/20.
- Local and deployed phone-sized Chrome and WebKit sessions each scored 40 points from one northbound swipe, including an automatically released arriving car. Both engines persisted the control setting and separate scores and switched back to single release. Screenshots and test logs are in `build/web-verification/1.10.0-live/`.
- Mac, unsigned arm64 iPhone and static Web exports succeeded. The web archive passed integrity checks. Physical iPhone signing remains unavailable because there is no valid signing identity or connected device.
- A packaged 900.006-second Continuous Flow stress run progressed from Market Corner through Coastal Loop. It cleared 2,027 vehicles, released 1,474 crossing groups and incurred no losses. On Apple M3/Metal at 390×844, 95.90% of 53,952 frame intervals were under 18 ms, p95 was 17.91 ms and the maximum was 56.40 ms. The test measured 54,001 physics ticks, 21 ms scene setup and a first process callback 520 ms after engine start. All 15 thermal monitor samples reported no warning. The full report and monitor samples are in `build/release-1.10.0/verification/continuous-stress-900*`.
- The compact 375×667 deployed WebKit session also verified that the flow setting and resume control fit and work. All locally executable roadmap checks have passed on 21 December 2026. Human playtesting and physical-device/signing checks remain outstanding.

## Version 1.9.0 verification

- Passed 603 traffic, 1,398 scenery, 863 interaction and 755 playtest checks. The endurance suite validated 1,061,909 ticks in 330 runs across the three difficulties. The packaged progression test passed 59 checks with networking disabled.
- Across all eleven boards, three difficulties and ten seeds (1725–1734), all 330 idle runs and all 330 runs attempting only north swipes every 0.2 seconds lost within 150 seconds. The comparison script and results are in `verification/play.gd` and `verification/play.log`.
- With one swipe opportunity every 0.75 seconds on Normal, the pressure-aware policy cleared all ten finite levels on all 20 seeds. Bakery District had 1 clear with fixed rotation, 7 with the first available direction and 20 with pressure-aware selection. These are automated comparisons. Human difficulty and warning comprehension still need playtesting.
- Rendered controls passed at 375×667, 390×844 and 430×932. On macOS, synthetic gesture-to-frame p95 was 34.05 ms for a release and 16.84 ms from retry to motion. Chrome and WebKit at 390×844 showed the directional warning, highlighted queue and swipe-up retry scoring three cars. Both sessions ran without console errors.
- Mac, unsigned iPhone and static web exports succeeded. The verified web archive is `build/Gridlock-web.zip`. Physical iPhone checks remain outstanding.
- The deployed GitHub Pages build passed 390×844 Chrome and WebKit countdown, overload and retry checks. Both engines also passed touch-release audio activation, nonzero audio output when enabled, silent swipes and mute persistence across reloads, sound reactivation, and persistent difficulty selection. The Mac signature and both distribution ZIP archives passed integrity verification. Live browser evidence is in `build/web-verification/1.9.0-live-*`.
- The packaged 15-minute desktop stress run completed 900.003 seconds with 53,482 frame intervals, 97.22% below 18 ms, p95 17.52 ms and 2,010 cleared cars. The longest interval was 1,504.79 ms during the run, which overlapped other automated checks and release builds. Evidence and thermal samples are in `build/release-1.9.0/verification/stress-900*`.

## Version 1.8.0 verification

- All 454 traffic rule checks, 1,041 scenery checks, 863 interaction checks and 755 replay checks passed. The endurance suite audited 1,074,385 simulation ticks over 330 runs at the three difficulties, including oriented vehicle spacing on curved and skewed streets, reservations, capacity and scoring. Normal reproduced the previous 337,822-tick endurance result and shared-swipe count.
- A pressure-aware strategy with one swipe opportunity per 0.75 seconds completed all ten finite neighborhoods on all 20 seeds at each difficulty. In Downtown, at least one entrance queue was full during 11.3% of Normal, 47.8% of Busy and 79.3% of Rush Hour ticks. The corresponding cleared-car targets were 100, 150 and 200. All 60 endless-mode policy runs survived the 150-second benchmark. Actual human difficulty remains to be measured.
- The packaged network-denied progression test passed all 58 checks. Phone-sized WebKit and Chrome sessions verified tapping the difficulty buttons, transitioning to Old Town with Rush Hour selected, and persisted mode changes through browser reload. Actual rendered previews show the traffic density and difficulty picker. Mac, unsigned iPhone and static Web exports succeeded.

## Version 1.7.2 verification

- All 847 interaction checks passed, including separate speaker and pause hit targets, immediate voice stop, saved mute preference and synchronized pause settings. The network-denied packaged progression test passed all 58 checks.
- Phone-sized WebKit and Chrome sessions simulated a suspended Web Audio context with resume restricted to a trusted touch release. Both resumed successfully and produced nonzero PCM samples from traffic cues. Chrome also verified playback from the first swipe with no separate activation tap. Muted swipes produced zero samples, the preference persisted through reload, and turning sound on produced confirmation audio. Logs and phone-sized captures are in `build/web-verification/`.
- The eleven-neighborhood screenshot capture, signed Mac export, unsigned arm64 iPhone compilation and GitHub Pages Web export succeeded. Audio from a physical iPhone Safari session remains to be verified after deployment.

## Version 1.7.1 verification

- The 216-check model suite verifies counterclockwise angular motion over every complete rotary approach, a common shared lane radius, and aligned entry and exit tangents. Actual westbound and northbound groups in Hilltop Circle safely circulate and score.
- The 1,041 scenery, 835 interaction, 317 replay and 110-run endurance suites passed, including 337,822 validated ticks and 855 shared gestures. A 20-seed policy comparison completed every finite level with the pressure-aware strategy.
- The 58-check packaged, network-denied progression and compact and large rendered swipe tests passed. Native and Web exports succeeded. Chrome screenshots and mobile-emulated swipes verify both Hilltop approach groups on the same counterclockwise rotary.

## Version 1.7.0 verification

- The 1,041-check scenery suite passed across all eleven levels at three portrait sizes, including authored landmark presence, reserved footprint clearance, complete playable approaches and rotary framing.
- All 835 interaction checks passed. A comparison with the exported 1.6.0 game confirmed every traffic layout, stop and clearance, sampled path, seeded score, tick and command outcome is identical across all eleven levels.
- Authentic captures show the new skyline, suburban homes and playgrounds, freight depot, beach and stadium, plus the other scenic landmarks. All eleven static neighborhoods were baked and verified during both native and Web export. The 58-check network-denied packaged progression test and compact and large rendered swipe tests passed. Chrome/WebGL2 rendered the five featured environments and accepted mobile-emulated swipes without script errors. The unsigned arm64 iPhone build succeeded.
- A packaged 25.008-second Downtown stress session on Apple M3/Metal measured 1,499 frame intervals, 96.0% below 18 ms, p95 17.55 ms, 46 peak draw calls and 30 ms scene setup.

## Version 1.6.0 verification

- The 193-check model suite verifies the new series has zero, one and two selective curved links. Garden Bend's internal bend is approximately 10.1 world units, and Crescent Circle's bends are 8.4 and 7.4 units.
- A comparison against the exported 1.5.0 model confirmed the original eight layouts, stops, clearances, sampled vehicle paths and seeded score/tick/command outcomes are identical.
- The 963-check scenery suite, 835 interaction checks, 317 replay checks and 110-run endurance suite passed. Endurance validated 337,823 ticks and 855 shared swipes, including actual oriented-body checks across skewed intersections.
- All ten finite levels completed on all 20 seeds using the pressure-aware policy. The network-denied packaged progression test verified 58 checks, completed the original series, triggered and retried genuine Coastal Loop gridlock, selected Old Town through its new picker row, completed the three new neighborhoods and confirmed persistence. Packaged compact left-thumb and large projected-axis smoke tests passed. Chrome/WebGL2 rendered all three new neighborhoods, verified the new row in a fresh profile and accepted ordinary mobile-emulated swipes. All eleven baked neighborhoods, the Mac package, unsigned native iPhone build and static Web export were verified.

- A 20.004-second packaged Crescent Circle stress run on Apple M3/Metal measured 1,199 frame intervals, 96.41% below 18 ms, p95 17.53 ms and 26 ms scene setup.

## Version 1.5.0 verification

- The 156-check model suite verifies safety during gate warning, closure, temporary backup and automatic reopening, along with arc-length curved approaches and raised roadway.
- The 681-check scenery suite, 818 interaction checks, 317 replay checks and 80-run endurance suite passed. Endurance validated 270,251 ticks and 722 shared swipes with no bumper, reservation, curved-vehicle or timed-gate safety failures.
- On 20 seeds, the pressure-aware policy completed all seven finite boards in every trial. The 150-second Coastal Loop median was 274.5 cars. A careless fixed swipe trace caused authentic network deadlock.
- The 47-check network-denied packaged progression test reached all eight neighborhoods, exercised both timed obstacles and paused during a closure, generated true gridlock, retried and verified persisted scores and settings. All seven finite levels completed without retries. The Mac app, unsigned arm64 iPhone app and single-threaded Web package built successfully. Packaged compact left-thumb and large projected-axis smoke tests passed. Desktop and mobile-emulated Chrome swipes, the ferry passage and reopening, train barrier closure and raised curved road rendered without script errors.
- A packaged 30.011-second Rail Yard stress run on Apple M3/Metal rendered 1,800 frame intervals, 96.5% below 18 ms, with p95 17.40 ms, 55 peak draw calls and 70 ms scene setup.
- The earlier Downtown scores remain associated with level four. A former record of at least 1,000 unlocks Harbor Drawbridge automatically.

## Version 1.4.1 verification

The 351-check scenery suite verifies the tighter framing at three portrait resolutions, including the boundary arrival indicators and complete roundabout. All 816 interaction checks passed. Packaged compact left-thumb and large projected-axis smoke tests passed, along with desktop and mobile-emulated Chrome swipes. Mac signing and unsigned arm64 iPhone compilation succeeded. The refreshed web archive and native captures are available in the build directories.

## Version 1.4.0 verification

- Model: 113 checks passed, including an outside queue that stays full indefinitely, a physical blockage that can be recovered after ten seconds, all crossings temporarily busy while traffic moves, and actual network deadlock from ordinary global swipes with seed 1725. Loss occurs only after all cars stop.
- Geometry and input: 178 scenery, 816 interaction and 317 replay/log checks passed. Endurance validated 211,788 ticks across 60 runs with no safety invariant failures.
- A full packaged, network-denied test completed the first three levels in 15.12, 18.87 and 32.20 simulated seconds, generated real Downtown gridlock through touch commands, retried, and verified saved state on relaunch. All 29 checks passed.
- Across 20 seeds at one swipe opportunity per 0.75 seconds, all finite levels completed under every tested policy. The 150-second Downtown median cars cleared were 289 for pressure-aware, 247 for clockwise rotation and 187 for first-available. A separate 180-second comparison of 20 seeds used a fixed up/right/left/down rotation and the updated pressure-aware policy at the same cadence. All 20 rotation runs reached gridlock, while the pressure-aware runs all survived, including six with recoverable spillback.
- Rendered screenshots show real recoverable spillback and the final all-intersections loss. Packaged compact left-thumb and large projected-axis play tests passed. Mac signing, ZIP generation and unsigned iPhone compilation passed. The updated web package loaded in Chrome at phone portrait and desktop sizes and accepted swipes without script errors.

## Version 1.3.1 final qualification

| Gate | Observed result |
| --- | --- |
| Rules | 56 checks passed against the exported package |
| Scenery | 178 checks passed, including curved routes, continuous offscreen roads, pooled shadow and car mesh invariants |
| Interaction | 816 checks passed; no leaked-object exit warning after the prefetch cleanup |
| Log and replay | 315 checks passed |
| Endurance | 60 simulations, 179,558 checked ticks, 738 multi-crossing swipes and 42 completed levels |
| Seeded policies | Downtown median 129 cleared cars with pressure-aware selection versus 31 rotation and 22 first available; finite level completion 20/20, 20/20, 19/20 |
| Offline full progression | 28 checks passed in a process with network access denied. Completed levels 1–3 in 15.12, 18.87 and 33.02 simulated seconds without retries, reached Downtown, then genuine warning interruption, loss, quick retry and persisted relaunch |
| Rendered touch | Compact 375×667 left-thumb smoke under network denial; large 430×932 projected swipe smoke passed |
| Synthetic responsiveness | 50 down and grant samples from alternating thumb positions, 10 retries, zero failures. p95 17.06, 33.89 and 17.23 ms on Mac respectively |
| Visual verification | Captures rendered directly from the final exported PCK, with all four baked neighborhoods verified at package creation |
| Package | Mac bundle, archive and unsigned native arm64 iPhone Release build verified |
| Extended performance | 900.004 seconds, 53,954 frame intervals, 95.97% below 18 ms, p95 17.74 ms, p99 19.40 ms, 50.92 ms maximum, 1,744 vehicles cleared, 1,981 crossing releases, five jams and retries |

Reproduce the offline lifecycle test with the pinned engine and the exported package from the repository root.

```sh
sandbox-exec -p '(version 1) (allow default) (deny network*)' godot --headless --main-pack "$PWD/build/release-1.3.1/macos/Gridlock.app/Contents/Resources/Gridlock.pck" --script "$PWD/tests/progression_test.gd"
```

The long packaged test began at Market Corner using seed 1725 and progressed through Bakery District into Downtown. It completed at approximately 59.95 fps on Apple M3/Metal at 390×844, with 33 ms scene setup and 352 ms first process since engine start. The Mac reported no thermal or performance warnings before, during or after the run. Process RSS sampled between approximately 145.5 and 223.6 MiB, and peak renderer video memory was 42.9 MiB. The final JSON, minute-by-minute monitor samples, thermal snapshots and logs are in `verification/`. These are desktop engineering observations; real-device battery, touch and display timing remain outstanding.

The supplied simulator engine library is x86_64-only and the installed iOS 26.5 runtime is arm64-only. The native iPhone target compiles with a minimum iOS version of 16.0 and portrait orientation. No physical iPhone was listed by Xcode's device tool; signing, real-device measurements, and the ten-person observed playtest remain pending.

## Version 1.3.0 verification

The model implements exclusive circulation reservations, curved body spacing, shorter downstream capacity, repeat global releases through regular and curved intersections, and deadline rescue for the circle queues. The 56 rule checks, 816 interaction checks, 178 scenery checks, 315 replay/log checks and 60-run endurance test all passed. Endurance validated 179,558 ticks and 738 multi-crossing swipes, with no invariant failures. The compact and large rendered swipe tests passed. On 20 tuning seeds, the pressure-aware policy completed Bakery District in 19 trials at one input opportunity per 0.75 seconds; an independent 20-seed set completed 18. The respective median completion/survival times were 32.20 and 31.28 seconds. Human play remains unmeasured. The current arrival schedule uses tuning version 7. The final packaged 35.009-second stress run began in Bakery District, cleared the level and continued into Downtown, with 2,099 frame intervals (approximately 60 fps), 94.9976% below 18 ms, p95 18.006 ms, 54 peak draw calls and 35 ms scene setup. The actual package supplied the roundabout screenshots. The universal Mac signature and ZIP integrity passed, and the unsigned arm64 iPhone build compiled successfully.

## Version 1.2.1 verification

The 178-check scenery suite passed, including combined car and van color and brake variants, instanced vehicle shadows, pooling, road alignment and scenic exits. The 814 interaction, 39 traffic and 315 logging/replay checks also passed. The baked-scene build verifies all four static resources and immediate level transitions. The packaged scene verification loaded each neighborhood and checked its solid and shadow meshes; the screenshots were captured from that package using the actual Mobile renderer. The compact rendered smoke test and signed Mac bundle/ZIP integrity checks passed, as did unsigned native iPhone Release compilation.

On the same 25-second Bakery District-to-Downtown stress scenario, the first optimized package rendered 96.33% of intervals below 18 ms. The final package rendered 1,499 intervals in 25.002 seconds (approximately 60 fps), 94.53% below 18 ms, p95 18.16 ms and a 46.87 ms longest interval. The earlier visual build had 89.45% below 18 ms and a 551.38 ms maximum. Peak draw calls fell from 143 to 60, and scene setup fell from 361 ms to 34 ms. The final transition repetition falls slightly below the 95% interval target; the results show substantial improvement and remaining frame-to-frame variation. A separate final 30.014-second Downtown stress run rendered 1,800 intervals, with 96.11% below 18 ms, p95 17.72 ms, 46 peak draw calls and 22 ms scene setup.

## Version 1.2.0 verification

The 130-check scenery suite passed at compact and large portrait sizes, including continuous roads beyond both screen edges, clear extended roads, full roundabout framing, route clearance around its island, visual departure retirement and score consistency. The 814 interaction checks, 39 traffic checks and four-level compact rendered smoke test passed. The final build compiled on both platforms following a recovered transient editor asset-import crash. Captures use the game's actual Mobile renderer. Mac code-signature and ZIP integrity passed. Scenery culling reduced measured setup time from 1,276 ms in the first visual build to 361 ms in the final build. A 25-second final packaged run on Bakery District, including transition into Downtown, rendered 1,469 intervals at 390×844, about 58.8 fps. p95 was 18.42 ms and 89.45% were below 18 ms, short of the earlier 95% frame-interval target. The longest measured interval was 551.38 ms. Actual iPhone frame timing remains to be measured.

## Version 1.1.2 verification

Tuning 6 was selected from five seeded pace comparisons and checked on 20 independent seeds at one swipe opportunity every 0.75 seconds. The four-layout pressure-aware policy completed all 20 trials of each finite level. Median completion times were 15.75, 19.17 and 26.25 seconds. On the final endless board, the pressure-aware policy cleared a median of 129 cars in 84.38 seconds, compared with 31 cars in 29.33 seconds for a fixed directional rotation and 22 cars in 20.48 seconds for the first available policy. The third board completed in 13 of 20 first-available trials and zero of 20 fixed-rotation trials. These automated comparisons measure different control policies, and actual difficulty and enjoyment await human playtesting.

39 model, 814 interaction and 315 log/replay checks passed. The endurance run validated 176,722 ticks, 721 multi-crossing swipes and 45 completed levels across 60 simulations without invariant failures. The compact rendered smoke test passed, and fresh captures show the opening shared-swipe cue and roadside warning. Mac signature and ZIP verification passed; the unsigned native iPhone build succeeded. A 30.013-second final packaged Downtown stress test at 390×844 on Apple M3/Metal completed 1,800 frame intervals, with 96.17% below 18 ms, p95 17.61 ms and 80 crossing releases. Scene setup took 370 ms.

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

## 1.22.0 · 23 December 2026

Implemented the [interface overhaul](SOL_UI_OVERHAUL_PLAN.md) with the original Gridlock wordmark, wait-for-input title, compact in-play HUD, shared sheet layout, nested navigation, larger compact-screen controls, and results with frozen-scene inspection. The road and special simulation files have identical content to the previous release.

The pinned 4.7.2 source imported cleanly. Native and Web exports succeeded. The locally signed macOS bundle passed strict code-signing verification and the archive integrity test. Xcode built the unsigned arm64 iPhone Release app. The final Web package deploy succeeded from `fa41581b1af2d6edf07ba6503af127880805097a` in [GitHub Pages workflow 51347728231](https://github.com/michael-baker-us/gridlock/actions/runs/51347728231). The hosted `game.pck` was 4,541,688 bytes with version 1.22.0 and the new logo. SHA-256 was `4f2490bfc5056466cfabf88bc66598c22bc45aafaaf23ed0298d8977855b3076`.

The source passed 49,520 layout, 58 navigation, 941 interaction, 1,399 traffic, 66 new-route, 29 two-lane, 20,901 scenery, 1,733 condition, 32 reward, 297 route-order, 1,324 playtest, 286 progression, 1,872 special-rule and 54 special-integration checks. Both campaign modes completed every finite board. All 126 policy groups pass, with 2,386 informed clears in 2,400 finite attempts. The endurance test covered the original 1,260 seeds and mode combinations with exactly 3,826,745 validated ticks and zero invariant failures. Long simulations were run in difficulty and mode groups, using the original test logic and seed sets. The Python summarizer test passed. Right-thumb, left-thumb and projected-axis rendered smoke tests each passed over all 21 boards.

Synthetic macOS responsiveness passed 50 down, 50 grant and 10 retry samples. Under concurrent workload, p95 was 17.194 ms down, 50.786 ms grant and 17.702 ms retry. A quieter attempt lost focus during the test and had 12 failed samples. Restoring the fixture's active window state before trials gave 17.163 ms down, 33.716 ms grant and 17.146 ms retry with zero failures. These are renderer callback timings on the Mac. They do not measure phone touch latency.

The final local web export passed trusted tap and mouse-swipe flows at 390 × 844 and compact menu checks at 320 × 568 in WebKit and Chromium. Both live engines completed Market Corner, restored the score and muted preference after reload, and opened and returned from all three shifts. Chromium scored 224 and WebKit scored 237 in separate seeded sessions. An earlier live WebKit script advanced an extra neighborhood when an upward swipe arrived after completion; the corrected comparison alternated down and right to keep the vertical and horizontal phases without advancing results. The hosted pack also passed the 55-check navigation fixture and all 54 special integration checks. Actual audible Safari sound and user ergonomics remain physical-device checks.

Native game screenshots and the actual [implemented overview](review/ui/implemented.png) are available. The local release artifacts and logs are under `build/release-1.22.0/`. Human testing and a physical iPhone run remain outstanding.

## 1.22.1 · 23 December 2026

The shared menu sheet keeps its position and primary footer across direct Run, Levels, Specials and Settings tabs. Level rows are selectable directly and contain personal records. The score breakdown and control reminders appear inline. Tap the exposed town or pull the sheet down to dismiss it. A dismissed result remains available through the Results action. The gesture follows the finger unless reduced motion is enabled. The active simulation resumes with its existing state and traffic-control changes require explicit confirmation.

Source verification passed 107,710 layout, 84 navigation, 941 interaction, 1,733 conditions, 32 rewards, 54 special integration, 297 level-route, 1,399 traffic, 20,901 scenery, 1,324 logging, 66 new-route, 29 two-lane and 286 progression checks. The summarizer test and all three rendered input smokes passed. The desktop responsiveness check recorded 17.357 ms down, 33.937 ms grant and 17.148 ms retry p95 with zero failed samples. Traffic and dispatch rules match 1.22.0, whose complete 126-policy and 1,260-run endurance verification remains applicable. The new UI-specific verification is in the release's test logs.

Final WebKit and Chromium builds were tested locally and on GitHub Pages at 390 × 844 and 320 × 568. Both use trusted touch taps. Chromium uses touchscreen drag events, and WebKit tests the shared mouse-drag path. The exported game maintained fixed tab positions, selected levels in one tap, dismissed via outside tap and downward drag, and discarded staged traffic edits on dismissal. The published pack passed all 84 navigation checks. The physical iPhone Safari and human ergonomics checks remain pending.

Mac and Web exports succeeded under Godot 4.7.2, with local Mac signing and archive verification. Xcode built the unsigned iPhone Release bundle. [Pages workflow 51411267525](https://github.com/michael-baker-us/gridlock/actions/runs/51411267525) deployed commit `51c10888c86b6e2ff346e0b31430a6c71dcf97aa`. The live 1.22.1 pack contains 4,543,544 bytes, SHA-256 `3a6519b3de13c0726fea1428432714123acee5bc7153918702c096f865cf62bb`. See the [rendered tab comparison](review/ui/menu-tabs.png) and local `build/release-1.22.1/` artifacts.
