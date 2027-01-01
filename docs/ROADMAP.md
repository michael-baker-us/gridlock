# Roadmap

## Open-source distribution · Unreleased

- Added the [MIT license](../LICENSE), [third-party inventory](../THIRD_PARTY_NOTICES.md), [privacy and reporting guide](../SECURITY.md) and [contributor instructions](../CONTRIBUTING.md). A fresh Godot 4.7.2 import left the source tree unchanged outside the editor cache.
- The [release builder](RELEASE.md#building-and-packaging) checked 13 notice files inside each Web, Mac and iPhone pack. The upstream comparison passed. A stale pack failed the check. The HTTP preview, extracted Mac ZIP and generic unsigned iPhone Release app contained byte-identical combined notices. The extracted app's ad hoc signature verified.
- All 19 release suites passed from source (494,819 checks) and on the Web pack (494,834 checks). The Web scenery check covered 100 landmarks, 100 companion scenes and 100 fleets with zero errors. Additional source fixtures passed for traffic (6,389 checks), scenery across five portrait sizes (677,459), playtest logs (1,475) and conditions (12,718). Local repository, workflow, Python and JavaScript checks passed. History and source scans found no credential matches.
- Before wider distribution, confirm the original Atlas map inputs and review the Live service terms for the intended use. The iOS template still warns about empty camera, microphone and photo usage descriptions and a splash property. Apple signing for distribution, physical iPhone testing and hosted workflow execution remain open. No release was published during this review.

## Gameplay frame pacing · Unreleased

- The [traffic clock](GAME_DESIGN.md#traffic-motion) smooths car positions between deterministic 60 Hz ticks. Recovery spans both halves of each slow step. Departing cars keep their speed as they leave the simulation. The title and recorded drives interpolate too. Repeating a learned swipe no longer schedules an unnecessary profile save.
- Active Web frames follow the browser refresh. The Web canvas uses up to 1.6 million pixels. On Web and mobile, sustained late frames reduce 3D resolution in two steps. This can soften the town on dense screens. The camera, HUD layout and hit targets stay fixed.
- On Barcelona seed 1725, the first emergency lights triggered 12 WebGL shader compilations near the 15-second mark in a WebKit trace. A Chrome trace showed a 76 ms callback there. Release builds now bake vehicle templates, roof lights and tow gear. Equipment shares the vehicle material in clear weather and rain. The Web pack used for timing was 78,507,056 bytes.
- In separate instrumented drives, the standard deviation of a cruising car's travel per regular refresh was 0.8% of one tick of travel over 721 Chrome intervals and 0.2% over 691 WebKit intervals. These samples exclude dropped refreshes, Recovery and changes of car. The [benchmark](RELEASE.md#measuring-active-traffic) includes late frames in its timing results.
- All 19 release suites passed on the Web pack with 494,834 checks, including 954 frame pacing checks. The damaged-save test triggered two expected parse errors. Separate layout, traffic, conditions, playtest and Python summary checks passed during development. Synthetic input on Mac Metal passed 50 presses, 50 grants and 10 retries. The 95th percentile times to a rendered frame were 17.22, 33.67 and 16.85 ms respectively.

The [recorded drives](review/web/frame-times.json) used a Mac with an Apple M3, Continuous Flow and 20 seconds of active traffic after three seconds of warmup. The browser runs used a 1512 × 982 window at 2× density and a 390 × 844 phone viewport at 3×. All three updated browser runs recorded zero shader compilations after the loading screen.

| Runtime and conditions | Average FPS | 99th percentile frame | Longest frame |
| --- | ---: | ---: | ---: |
| Chrome, clear day, original | 49.71 | 74.6 ms | 222.8 ms |
| Chrome, clear day, updated | 59.96 | 17.9 ms | 19.5 ms |
| Chrome, rainy night | 59.95 | 18.0 ms | 19.2 ms |
| WebKit phone viewport, clear day, original | 59.61 | 26.0 ms | 100.0 ms |
| WebKit phone viewport, clear day, updated | 59.90 | 22.0 ms | 49.0 ms |
| Godot Mobile on Mac Metal, clear day | 59.96 | 17.2 ms | 33.2 ms |

Long frames remain possible. A separate 45-second Chrome drive during development averaged 59.97 FPS with a 44.4 ms maximum. Check sustained play on physical iPhones in Safari and the native app, including thermal load, device rotation and high-refresh displays. Verify perceived smoothness and the clarity of small vehicles with human players.

## Responsive Web layout · Unreleased

- The [app icon](../assets/icon.png) and browser tabs use the yellow taxi. Chrome and WebKit loaded the 16 and 32 px favicons and 180 px Apple touch icon from the exported game. All 16 entries in the iOS icon catalog matched their expected dimensions and used opaque RGB. A physical home screen check is still open.
- Fixed the [World Tour background at intermediate widths](review/web/tour-stacked.jpg). The sky covers the window when the landmark moves above the map or postcards. The rendered regression test found eight exposed areas on the old build at 850 × 720 and 620 × 790. All 317 scene checks and 703 map routes passed on the updated Web pack. Chrome and WebKit on Mac resized from 1280 × 720 to 390 × 844 and back with the Tour open.
- The [browser layout](GAME_DESIGN.md#browser-layout) uses the full safe viewport. The dock and title share the horizontal centerline. Wide windows center the menu panels. The Tour map sits between the landmark and a road sign with the selected stop’s targets. The map keeps the cities at the edges of a group in view when zooming. The short landscape layout scales controls using the browser's CSS dimensions.
- The [loading screen](review/web/loading.jpg) shows progress using a taxi and the game's title lettering. It stays in place until the first town frame renders. A failed download offers a retry. The web export includes the logo, Nunito Black and its license. A Chrome test blocked the first script request, clicked Try again, delayed the game pack and verified that the loader showed 33% before the title appeared.
- Added a landscape view to the scenery bake. Where the wider camera reveals a traffic spawn, incoming vehicles use the available road before the spawn point and meet the simulation at the queue boundary. Traffic tuning, saves and scoring are unchanged.
- Godot 4.7.2 exported the single-threaded Web build. The first responsive build grew from 64,287,004 to 78,319,868 bytes. Its 18 release suites passed 493,880 checks, including 703 map routes. The damaged-save fixture produces two expected parse errors. The layout suite passed 1,937,111 checks across eight sizes, including centered wide menus, separated footer targets in short landscape windows, van entry and queue alignment at 1920 × 1080. The rendered 390 × 844 motion fixture passed 45 checks. The Tour art fixture verified 100 landmarks, companion scenes and fleets.
- Tested [the title](review/web/title.jpg), [Tour](review/web/tour.jpg), map zoom, keyboard controls, pause, resizing and mouse drags in Chrome and WebKit at 1280 × 720, 760 × 820 and 1520 × 680. Touch WebKit at 3× density rotated from 390 × 844 to 844 × 390 and back. At 844 × 390 the beginnings of 11 of 533 incoming roads were inside the camera view. A vehicle can appear at the visible end of the road on these wide screens.
- The source scenery run passed 677,459 checks on the expanded scenery before the visual entry adjustment. The Python playtest summary test passed. A separate scenery run against an earlier Web pack was interrupted by replacing the pack during the test. The responsive Web checks above used a stable copy.
- Check physical iPhone Safari rotation, the native portrait app and desktop play with human players. Review short-screen text, touch targets, the outer ends of roads on ultrawide screens and loading time on a mobile connection.

## Version 1.50.0 · Build 66

[Matched Las Vegas screens](RELEASE.md#open-exits--build-66) · [Every road and control mode](review/exit-audit.csv) · [Phone checks](DEVICE_TEST.md)

- In Las Vegas, Continuous Flow with two-second changes used to freeze at tick 340 after one trip. A five-second outlet wait stopped counting when the final junction backed up. A long van could still occupy the intersection. A shorter version of the same rule applied to circles. Tuning 32 replaces both stops with a rolling speed limit. The same drive now finishes all 92 trips with either Queue Overload setting.
- Divided lanes reserve downstream space, including cars already granted. Six one-way layouts also reserve space on one link to prevent a shorter cycle from leaving an empty, unreachable crossing. During development, the extended Berlin replay found a stall at 59 cars. The final replay completes all 92 in 7,347 ticks. A new test checks every Tour junction for such cycles.
- Replayed Rush Hour seed 1725 on each Web pack with Queue Overload off. The [audit](../tests/exit_sweep.gd) cycles up, right, down, left every 180 ticks in Continuous Flow and 90 in Single Release. Run it with `godot --headless --path . --main-pack build/web/game.pck --script tests/exit_sweep.gd -- /tmp/exits.csv`. Each exit stop counts one tick with the lead car stalled beyond its last line on a road leaving the board. This excludes transfers. The two modes cover 121 roads and 497 exits. Separate fixtures place both vehicle sizes at every exit.
- Across 242 drives per version, 1.49 recorded 105,594 stopped lead-car ticks on 96 roads. Version 1.50 recorded zero over 1,114,990 simulation ticks. Gridlock losses fell from 55 to one. Single Release in Lima still fills all six crossings with no legal release or scored vehicle left. At 9,000 steps 224 drives had finished and 17 were running. Extending those 17 cleared all 15 remaining finite drives. Both endless Coastal Loop runs kept scoring. CSV follow-up columns show the extended results. This fixed input comparison does not measure player difficulty.
- In targeted testing, all 60 Las Vegas endurance runs passed 190,156 ticks of geometry, reservation and scoring checks across both modes and three difficulties. Of 18 additional policy runs, the first-available policy overloaded one red queue on Rush Hour. All 72 network trials passed 142,454 validated ticks. The full legacy policy and endurance matrices were not repeated.
- All 18 release suites passed 360,712 checks each on source and Web, including 1,607 spillback checks. The damaged-save test triggers two expected parse errors. Traffic passed 6,389 checks, conditions 12,718, playtest 1,475, level route 297 and the Python summary test passed. Web passed 1,196,533 UI layout and 454,354 scenery checks. WebKit and Chromium both started, scored, paused and resumed. Three rendered swipe runs passed. Desktop synthetic p95 was 32.4 ms from input to frame, 17.7 ms from grant to frame and 18.4 ms from retry to motion.
- The Mac archive and unsigned iOS build passed. Both native packs passed the exit, rotary, World Tour and scenery placement suites on desktop Godot. The exporter still warns about the boot splash property. A physical iPhone and human playtesting remain open for traffic readability and balance, especially with Queue Overload off.

## Version 1.49.0 · Build 65

[Activity preview](review/life/streets.mp4) · [Seasonal routes and sources](CITY_LIFE.md) · [Device checks](DEVICE_TEST.md)

- Replaced the uniform 16-second flock and the second landmark orbit. Thirteen stops have local flights. Five have seasonal passage based on the destination date. The remaining 82 have no bird pass. Cape Town and Garden Bend have football, Adelaide has cricket, Amsterdam has rotating sails and Vienna has moving cabins. The live offset reuses the weather response. No additional request, traffic rule, score, control or save change is required.
- All 17 prior release suites passed on source and the exported Web pack, with 358,185 checks each including the intentional damaged-save errors. The new activity suite passed 1,182 checks on source, Web, Mac and unsigned iOS and now runs in the release checks. The suite samples both sides of local midnight, movements in March and October, quiet periods, adverse weather, pitch containment, offscreen entry and exit, and the instance budget. Traffic passed 6,424 checks, conditions 12,718, playtest logging 1,475, level routing 297 and the Python summary test passed.
- Web passed 454,354 scenery and 1,196,533 layout checks. All three packs passed the 100-stop landmark, companion and fleet checks. All three visible swipe runs passed. Synthetic desktop p95 times were 33.2 ms from input to frame, 19.2 ms from grant to frame and 23.5 ms from retry to movement. WebKit and Chromium reached San Francisco, started traffic, scored, paused, switched tabs and resumed.
- The Mac archive and unsigned generic iOS build succeeded. The exporter still warns about the boot splash property. The next phone check should cover visibility in daylight, possible confusion with pressure or traffic cues, sustained performance and human reactions to the frequency. The seasonal routes are estimates. This presentation pass did not repeat the full legacy policy or endurance matrices.

## Version 1.48.0 · Build 64

[Score display and menu review](SCORE_HUD.md) · [Phone checklist](DEVICE_TEST.md)

- The new header groups trips, score and direction with the multiplier. It keeps the existing vertical allowance, first-swipe hint, best-run marker, final rush tick and pause target. Results compare the individual point awards against the largest one. The previous Cars column showed points for clearances and is now called Base. The scoring formula, traffic, saves and unlocks are unchanged.
- Reviewed matching Barcelona drives in the 1.47 and 1.48 Web packs and checked layouts at 390 × 844 and 320 × 568. Checked four-digit night play in Tokyo, San Francisco in daylight, a New York loss, Single release, Survival, each Special, settings, the Tour map, Bonus and the title. WebKit and Chromium both browsed to San Francisco, started a run, scored, paused, switched to Settings and returned to the road.
- All 17 release suites passed on source and the Web pack with 358,185 checks each. The damaged-save fixture deliberately logs two parse errors. The Web pack passed 1,196,533 layout checks, 454,354 scenery checks and the placement checks for all 100 destinations. Traffic passed 6,424 checks, playtest logging 1,475, conditions 12,718, level routing 297 and the Python summary test passed.
- The frozen-scene test could catch the title animation or resume the simulation on a focus event. The test now settles the transition and disables simulation processing while drawing the HUD. All 14 checks passed on four consecutive runs, including seven-digit totals, Reduce motion, the pause target and unchanged street pixels. All 45 UI motion checks passed. The standard, left-thumb and projected swipe runs passed. Synthetic macOS p95 times were 34.2 ms from input to frame, 21.4 ms from grant to frame and 21.2 ms from retry to movement.
- The Mac archive and unsigned generic iOS build passed. Both native packs passed 9,744 World Tour checks and the 100-stop placement checks. The exporter still warns about the missing boot splash property. A physical phone and human playtesting remain necessary for glare, cutout clearance, sustained performance and how quickly players can read the score. This UI pass did not repeat the full legacy policy or endurance matrices.

## Version 1.47.0 · Build 63

[Visual review and sources](TOUR_LIGHT.md) · [Highlights across 32 views](review/light/highlights.csv) · [Device checklist](DEVICE_TEST.md)

- The lighting map now records the height of nearby buildings and plants. Nine bridge channels use the actual bank cut for shading. Terraces, garden houses, fir stands and lit signs fit existing lots. The two links above the Golden Gate have raised flower beds. Traffic tuning 31, score version 4, swipe controls and progression stay unchanged.
- Inspected all 100 stops in the exported portrait gallery and compared 32 matched views on Web Compatibility. Across those views, the average share of pixels with a clipped color channel fell from 1.889% to 1.281%. The changes increased clipping in four scenes by at most 0.046 percentage points. Desktop Mobile captures provided a second lighting check. WebKit tested all seven pairs in the interactive comparison at 320 × 568, 390 × 844 and 1280 × 800.
- Source and the Web pack each passed 358,185 checks across the 17 release suites. The damaged-save fixture intentionally logs two parse errors. Weather and time passed 12,718 checks on each, including the new skyline and bridge lighting checks. Traffic passed 6,424 checks, playtest logging 1,475, level routing 297 and the Python summary test passed. All 100 landmarks, companion scenes and fleets passed placement checks on source, Web, Mac and unsigned iOS.
- The Web pack passed 1,196,533 layout and 454,354 scenery checks across five portrait sizes. All three rendered swipe sweeps passed. Synthetic macOS p95 times were 34.7 ms from input to frame, 21.3 ms from grant to frame and 17.4 ms from retry to movement. WebKit and Chromium both navigated to San Francisco, started and scored. The Web pack grew by about 1.25 MiB to 61.3 MiB.
- Two headless scenery tests reported a retained texture at shutdown. Test teardown now frees the game and shared shadow texture before exiting. The complete scenery rerun and the three exported World Tour art reruns ended cleanly.
- A 120-second San Francisco night-rain run on an M3 Mac with the Mobile renderer at 390 × 844 recorded 7,174 frames, a 16.67 ms median, 17.39 ms p95, 18.58 ms p99 and 38.78 ms maximum. Peak draw calls stayed at 124. This measures desktop performance.
- The Mac archive and the unsigned generic iPhone build succeeded. The exporter still warns about the missing boot splash property. Check the launch screen, heat, sustained performance, touch input and visibility behind the bridge railings on real iPhones. Human landmark recognition and glare remain open. This visual pass did not repeat the legacy policy and endurance matrices.

## Version 1.46.0 · Build 62

[Plan, 100-stop review and gallery](TOUR_PASSAGES.md) · [1,800 drives](review/passages/drives.csv) · [40 Rush Hour retries](review/passages/retries.csv) · [Device checklist](DEVICE_TEST.md)

- Nine fixed bridges carry traffic. The Golden Gate connects Lombard Street to a fourth junction. Nine new timed walks join Shibuya. Passengers board at the curb in 50 cities. Each destination uses local vehicles for its arriving groups. Tuning 31 keeps score version 4, stop IDs and controls.
- At one decision every 45 ticks, GapPolicy cleared 1,790 of 1,800 runs across three difficulties, two control schemes and seeds 1725–1727. Every combination cleared on seed 1725. The ten losses were all on Rush Hour with Continuous Flow. Each of those ten seeds cleared at both 36 and 55 ticks between decisions. The four retry intervals produced 38 clears in 40 runs and 152,500 validated ticks. The original results still include the losses.
- Normal on seed 1725 passed tick validation across all 100 stops in both modes, with 305,310 ticks on Continuous Flow and 312,275 on Single release. The 72 network trials validated another 142,454 ticks. Tuning remains experimental. This run did not repeat the complete legacy policy and endurance matrices.
- Inspected all 100 portrait views, then checked selected streets during play and the Golden Gate, Sydney and Times Square in night rain. Extended the Mumbai, Sydney and Hạ Long approaches after the portrait fixture exposed vehicles entering too close to the edge. The Web pack passed 1,196,533 layout checks and 454,354 scenery checks across five portrait sizes. The previous and current packs both retained a shadow image at headless test shutdown. Releasing the shared shadow texture in test teardown cleared the warning on the full rerun.
- Both 17-suite runs passed 357,852 checks on source and the Web pack, including the intentional damaged-save errors. The expanded World Tour fixture then passed 9,744 checks on source, Web, Mac and unsigned iOS. These include a second vehicle arriving on the held green across the Golden Gate and a fresh Single release after boarding. All four passed placement checks for 100 landmarks, companion scenes and fleets. The Web pack has 7,405 path and terrain details. Traffic, playtest logging, conditions, level routing and the Python summary test passed.
- All three rendered swipe sweeps passed. Synthetic macOS p95 times were 33.6 ms from input to frame, 17.8 ms from grant to frame and 21.6 ms from retry to movement. WebKit and Chromium navigated from Barcelona to San Francisco, started play and scored. The signed Mac archive and generic unsigned iPhone build passed. The iOS exporter warned about a missing boot splash property. Confirm the launch screen, glare, sustained performance, touch latency, pickup cues and balance on physical phones with players.

## Version 1.45.0 · Build 61

[100 streets and before-and-after views](TOUR_STREETS.md) · [All 1,800 drives](review/streets/drives.csv) · [Device checklist](DEVICE_TEST.md)

- All 100 stops received three local arrival groups. The first two groups produce 100 distinct lane sequences at the spawn boundary. Existing routes, gestures, stamp IDs and scoring version 4 remain in place. Tuning 30 changes the traffic from previous versions. The release test repeats all three groups and checks the observed vehicles.
- The first sweep exposed five Rush Hour losses on seed 1725. Adjusting the lead and following lanes and spacing restored those clears. Chicago also needed its paired bridge traffic to preserve both the recoverable 90-tick swipe trace and the confirmed 180-tick gridlock trace. All 262 spillback checks passed with the final service.
- GapPolicy cleared 1,791 of 1,800 drives across seeds 1725–1727, two controls and three difficulties. All nine losses occurred on Rush Hour Continuous Flow. Every stop cleared on seed 1725 in each combination. The normal-speed runs on that seed validated every tick, including the revised Chicago profile, for 304,675 ticks on Continuous Flow and 311,799 on Single release. The separate 72 network trials validated 143,559 ticks.
- The two Broadway blocks, bridge landings, off-shore locations, rapids, curb activity, landmarks, companion scenes and local fleets have automated placement checks. Review covered the complete 390 × 844 gallery. All 100 scenes passed on source and on the exported Web, Mac and unsigned iOS packs. The baked Web gallery had 7,513 reserved path and terrain details. The Pages workflow now runs this check before deployment.
- Each 17-suite release run passed 352,592 checks on source and on the Web pack. The two parse errors in the corrupted-save fixture are intentional. Traffic passed 6,418 checks, playtest logging 1,475, conditions 12,574, level routing 297 and the Python summary test passed. The Web pack passed 1,196,493 layout checks and 426,814 scenery checks across five portrait sizes. One early scenery run read an export during replacement and produced invalid resources. A complete run against the finished pack passed. The van retirement fixture now uses a repeatable seed and holds later service groups until after the test cohort.
- All three rendered swipe sweeps passed. Synthetic macOS p95 input-to-frame time was 33.7 ms, grant-to-frame 19.1 ms and retry-to-motion 21.5 ms. WebKit and Chromium started Niagara Falls and scored after navigating from Barcelona through Bali. WebKit also opened Rome from the Tour list. The Mac and generic unsigned iPhone builds succeeded.
- The Web pack is about 59.5 MiB. Physical iPhone touch latency, sustained performance, recognition without labels and human difficulty still need playtesting. Desktop tests did not cover the full legacy multi-policy and endurance matrices.

## Version 1.44.0 · Build 60

[All 100 stops and driving tips](WORLD_TOUR_100.md) · [100 island previews](review/tour100/islands.png) · [Calibration by traffic mode](review/tour100-calibration.csv)

- World Tour gained 52 destinations across the six passport regions. The 17 collections now contain 391 control points. The new stops start with Rome and finish at Niagara Falls. The first 48 IDs, Bonus and Specials retain their original positions.
- The catalog checks distinct map pins and street geometry for the additions. On five portrait sizes the map passed 503 selection routes. The 3D preview fixture passed 307 checks on 100 islands. The Web layout sweep passed 1,196,493 checks. The save tests cover preserving regional vehicles and completing the longer collections on new profiles.
- With a swipe opportunity every 45 ticks, GapPolicy cleared 1,554 of 1,560 calibration drives on the final layouts. Both controls and all three difficulties had at least four clears in five seeds per new destination. Two Zanzibar runs reached the 8,100-tick test limit. The other four misses were on Rush Hour Continuous Flow. These figures describe the automated policy. Human difficulty and long-term engagement remain open.
- A separate Normal run on seed 1725 checked each simulation tick on all 52 additions. Continuous Flow cleared 52/52 across 175,301 ticks and Single release cleared 52/52 across 179,188 ticks. The checks cover capacity, body overlap, reservations and scoring. The complete all-road multi-policy sweep was outside this expansion.
- The 17 release suites passed 350,594 checks each on source and on the Web pack. The damaged-save test emits two expected parse errors. Rotaries passed 185 checks, including all five new rotary layouts. Conditions passed 12,574 checks, playtest logging 1,475 and route migration 297. The Python summary fixture passed.
- The initial viewport sweep found short approaches in Venice, Zanzibar, Cartagena and Tahiti. The extended approaches passed 12,401 checks at five resolutions. The full Web sweep passed 428,694 scenery checks and 6,418 traffic checks. Three rendered input sweeps passed across all 121 roads and were repeated on the four revised approaches. WebKit and Chromium exercised Barcelona → Niagara Falls → Bali and the return to Niagara Falls, then started and scored. WebKit also reached Rome through the list shortcuts.
- The Web pack contains 100 primary landmarks, 100 companion scenes and 100 local fleet palettes. The same catalog and scenery tests passed on the unsigned iOS pack and the macOS pack using desktop Godot. A headless Mac run reported a null mesh during a vehicle check. Three fresh processes passed the complete art test on the same pack. The cause remains unconfirmed. Mac signature verification and the generic iPhone Release build passed.
- The Web pack grew from about 34 MiB to 58 MiB. Measure download time, memory use, touch latency, heat, readability and difficulty on [physical iPhones](DEVICE_TEST.md). No device was connected for this release.

## Version 1.43.1 · Build 59

[Rotary repairs and paired screenshots](RELEASE.md#rotary-exits--build-59) cover the broken road joins, exit storage and the short link in Twin Circles.

- The [new fixture](../tests/rotary_test.gd) tests asphalt triangles along both edges of each mouth and under the vehicles. It found gaps on 11 of 18 approaches in the previous public Web pack. All 18 now pass across eight layouts with nine rotaries. The fixture also checks both control modes under spillback and 64 southbound vehicle draws. All 145 checks passed on source and the Web, macOS and iOS packs using desktop Godot.
- In 64 Rush Hour simulations with Queue overload off, the longest continuous stop inside a ring fell from 241 to 5 ticks. The comparison used four seeds (1725, 1769, 58 and 231), both controls, eight layouts, GapPolicy every 85 ticks and a 4,200-tick limit. Other seeds and driving patterns can still cause genuine backups.
- The focused road sweep covered six regular layouts, both controls and all three difficulties. The pressure-aware policy cleared 108 of 108 drives. The 36 endurance drives validated 110,929 ticks without an invariant failure. One Crescent Circle drive ended in Queue overload. All 72 network trial drives cleared with 158,552 validated ticks. The full all-road seed sweep was outside this patch.
- All 17 release suites passed on source and on the Web pack with 143,665 checks each. Traffic passed 3,823 checks, playtest logging 1,475, conditions 7,166 and exported scenery 197,371. The Python playtest summary fixture passed. The damaged-save fixture intentionally logs two parse errors.
- Reviewed all eight layouts at 390 × 844. WebKit and Chromium opened Twin Circles and drove the Paris mission on the local Web export. The Mac signature and unsigned generic iPhone Release build passed. Physical iPhone driving and readability checks remain [open](DEVICE_TEST.md).

## Version 1.43.0 · Build 58

[District lighting](DISTRICT_LIGHT.md) includes the research, paired Web captures and brightness measurements. Street materials, water, trees, rooftops and local light now support the district silhouettes. Barcelona, Tokyo and Paris received additional landmark work. Traffic rules and progression are unchanged.

- All 16 release suites passed against source and the Web pack, with 143,520 checks each. The damaged-save test intentionally logs two failed parses. The Python playtest summary fixture passed.
- The conditions fixture passed 7,166 checks on each build, covering all 69 roads, 20 time and weather combinations and reuse of the lighting texture. The Tour art fixture verified all 48 landmark, companion and fleet sets in both builds. Scenery passed 197,483 checks.
- Traffic passed 3,823 checks and telemetry passed 1,475. Timed gates had 720 policy drives plus 120 endurance drives with 356,230 validated ticks. Full policy and endurance sweeps across every seed were outside this art pass.
- The Web pack passed 687,091 layout checks, 36,944 Tokyo scramble checks and seven rendered HUD checks. Standard, left-thumb, projected-axis and responsiveness tests passed. WebKit and Chromium completed the touch journeys, including Survival, weekly rally, Tokyo loss and replay, a PNG download and Endless Tour.
- Both native and Web exports baked 75 road scenes and three dispatch scenes. macOS signature verification and the unsigned generic iPhone build passed. The [release report](RELEASE.md) contains matched short captures, two longer runs with a roughly one-second frame interval in each and the remaining Xcode warnings.

**Open on hardware** · Use the [phone checklist](DEVICE_TEST.md) for daylight glare, curb readability, thermal performance and input latency on iPhone. Browser automation and a Mac benchmark do not establish those results.

## Version 1.42.0 · Build 57

[Quiet streets](QUIET_STREETS.md) covers the research, implemented changes and matched comparisons from Barcelona, Tokyo and Coastal Loop. Road arrows carry the phase, urgency grows along each curb and the compact header keeps track of points and records. The traffic, scoring and progression rules are unchanged.

- All 16 release suites passed on source and the exported Web pack, including 7,596 arrow checks and 51 reward and HUD checks. The damaged-save fixture deliberately produced two configuration parse errors. The Python playtest summary test passed.
- The seven rendered HUD checks passed in Mobile and Compatibility. The Web pack passed 687,091 layout checks across all 69 boards and 36,944 Tokyo scramble checks. Standard, left-thumb, projected-axis and synthetic responsiveness tests passed at 390 × 844.
- Traffic passed 3,823 checks, scenery 197,483, playtest telemetry 1,475 and conditions 5,669. Policy and endurance testing targeted the timed gates, with 720 policy drives and 120 endurance drives covering 356,230 validated ticks. The full multi-seed policy and endurance runs were stopped in favor of these focused checks.
- Both Chromium and WebKit passed the touch journeys through Arcade, City Survival, the weekly rally, Tokyo, Watch, PNG export and Endless Tour. The additional runs opened Sky braid and Nested bends through the third trials page and returned through pause.
- Web, macOS and unsigned generic iOS exports built successfully. See [release notes](RELEASE.md) for screen response measurements and remaining Xcode warnings.

**Open on hardware** · Verify curb visibility, urgency recognition, touch latency and thermal performance on iPhones. The [device checklist](DEVICE_TEST.md) includes a muted, one-thumb comparison in rain and on compact approaches. The captures and automated tests do not establish human recognition rates.

## Version 1.41.0 · Build 56

[Streets in motion](WORLD_TOUR_141.md) includes the design references, before and after screenshots, the four new trials and the balance study. [Network trial objectives](WORLD_TOUR_ROADMAP.md#network-trials) now cover twelve routes.

| Focus | Delivery | Evidence |
| --- | --- | --- |
| Difficulty | Faster pressure on busy red approaches. Twin marks show the extra pressure. A critical save always resets the clock. | [934 of 960 clears](review/gridlock-1.41.0-rush.csv) with a queue-aware driver. Across six matched rhythms, [fixed switching](review/gridlock-1.41.0-cadence.csv) cleared 203 of 288 attempts, down from 262. |
| Roads | Market hairpin, Sky braid, Orchard bypass and Nested bends live on page three of Network trials. | 72 clears across both controls and all difficulties on all twelve trials. The Web pack validated 158,552 ticks. |
| Living environments | Directional shadows, illuminated signs, tile and glass details, gardens, water, cable cars, a moving wheel and district pedestrians. | All 48 cities passed scenery, fleet and landmark checks. Sampled street activity peaked at 105 instances. |
| Performance | Prebuild six alternate networks, reuse vehicle data and the contact shadow texture, and update car shadows and lights together. | [Packaged frame timings](review/gridlock-1.41.0-stress.json) and [release measurements](RELEASE.md). |

### Verification

- The [weekly timing check](review/gridlock-1.41.0-timing.csv) passed on seed 2547. The driver reading queues cleared 47 cities. The varying driver cleared 28. The strongest fixed rhythm cleared 42. The biggest change between neighboring timings was ten cities.
- All 16 release suites passed on source and Web. The roadmap fixture passed 2,899 checks. The corruption fixture deliberately produced two configuration parse errors. The playtest summary test passed.
- Traffic passed 3,823 checks, scenery 197,371, conditions 5,669, playtest telemetry 1,475, new routes 162 and two-lane roads 29. Targeted timed-gate coverage included 720 policy drives and 120 endurance drives with 356,230 validated ticks. The full multi-seed policy and endurance matrix for every board and control setting was not repeated.
- The rendered layout, Tokyo scramble, standard, left-thumb, projected-axis and responsiveness suites passed. Chromium and WebKit exercised Arcade, City Survival, Twin Circles, a weekly rally, Passport, Tokyo loss and replay, a PNG download and Endless Tour. Both browsers reached the third page, opened Sky braid and Nested bends and returned through pause.
- After the final scenery pass, both native and Web exports baked 75 road scenes and three dispatch scenes. The four new routes loaded baked geometry in both packs. The full Web release suite and both browser checks of the new page passed again.

**Frame pacing** · The 15-minute Mac run recorded 96.76% below 18 ms, with p95 of 17.62 ms. A 1.02-second stall during the opening did not recur in the [two-minute repeat](review/gridlock-1.41.0-repeat.json), which peaked at 57.48 ms. Isolating that stall remains open.

**Still open** · Use the [phone checklist](DEVICE_TEST.md) to measure iPhone frame pacing and thermals, test Safari and native gestures, and observe whether players recognize the faster queue cue. The fixed rhythms remain viable on some cities. Human difficulty, enjoyment and return play are unmeasured.

## Version 1.40.0 · Build 55

The [World Tour roadmap](WORLD_TOUR_ROADMAP.md) covers all nine implemented milestones. Open **Arcade** for City Survival, eight Network trials, a weekly rally through five cities and seasonal rewards. The title demonstrates traffic on the selected road. The HUD compares your progress with your best drive and animates points into the score. [Approved rules](GAME_DESIGN.md) describe the new arrival patterns, pressure and records.

### Balance

[Results by city](review/gridlock-1.40.0-rush.csv) cover Continuous Flow on Rush Hour, with Queue overload enabled. The pressure-aware driver checked for a release every 45 ticks. The Web pack exactly reproduced 68 selected drives, including all 19 losses. On seeds 1725–1744 it cleared **941 of 960 drives**, with 16 gridlocks, 3 overloads and no timeouts. Each of the 48 cities met the 18/20 threshold. The two missed clears in Addis Ababa both came from overload. The previous release had 950 clears, 7 gridlocks and 3 overloads on this test.

The direct comparison below uses one seed, 1725, across 48 cities. The fixed driver changes axis every 120 ticks. It still finishes most cities. The larger difference in clears on this seed is evidence for testing with players. It cannot establish the right human difficulty.

| Strategy | Previous clears | Build 55 clears | Previous points | Build 55 points |
| --- | ---: | ---: | ---: | ---: |
| Read the queues | 48 | 48 | 90,563 | 90,303 |
| Change every two seconds | 46 | 43 | 70,568 | 71,680 |

Early tuning stacked extra demand over paired gate closures. A Chicago recovery regression and the seed trials led to keeping the original cadence on paired closures, rotaries, La Paz, Sani Pass, Mae Klong and Banff. All gate queues still accumulate pressure.

### Verification

- All 16 release suites passed from source and the exported Web pack. The roadmap fixture includes 2,881 checks for deterministic input, six Survival tiers, separate title traffic, pause, retry, saved medals, pace data, calendar changes and finishing a complete rally.
- A targeted 2,898-drive sweep covered all 69 regular roads, both controls and all three difficulties. Per combination it used two seeds for three policies and one endurance run. The 414 endurance runs validated 1,222,789 simulation steps. This is smaller than the previous full 28,980-drive sweep.
- All eight trials cleared in both controls and all three difficulties. The exported pack validated 128,438 ticks across 48 trial runs. The timed-gate checks covered 720 policy drives and another 356,230 endurance ticks.
- Traffic, scenery, new routes, divided roads, playtest telemetry, conditions, special vehicles, Tour artwork, Tokyo pedestrians and all three rendered swipe tests passed. The layout suite passed 681,431 checks. The playtest summary test passed.
- Local Chromium and WebKit at 390 × 844 exercised Survival, Twin Circles, the first rally city, Passport, Tokyo loss and replay, PNG download, return and Endless pause. The [release notes](RELEASE.md) record the build and timing measurements.
- The two-minute packaged Mac run averaged 59.95 fps with 98.60% of frame intervals below 18 ms. [Timing data](review/gridlock-1.40.0-stress.json)

**Outstanding** · [Physical iPhone and player checks](DEVICE_TEST.md) remain open for sustained heat, actual touch latency, readability, challenge, comfort and repeat play. No connected phone was used.

## Version 1.38.2 · Quieter crossings

Build 54 removes automatic in-play announcements and obstacle badges. [Phone-sized captures](RELEASE.md#crossings-during-play) show the train, drawbridge and Tokyo crossing. Traffic timing, pressure and scoring rules are unchanged.

The release suite passed from source and the exported Web pack. The HUD fixture records drawn text for approach, draining and closed phases on four boards, including critical queue markers at the railway and bridge. WebKit and Chromium passed the local touch flow through a Tokyo mission, replay and return. Physical iPhone readability and player recognition of the crossing cues remain open.

## Version 1.38.1 · Active roads and recovery

Build 53 adds [arrows for the selected roads](RELEASE.md#active-roads-and-traffic-recovery), faster partial drainage for a well-timed release and shorter crash holds. It also corrects the Rotterdam bridge and Monte Carlo race counters. Tests found that opposing queues could trap both connectors with a free junction elsewhere. Rotterdam, Lagos and Harderwijk now reserve a space beyond the crossing. All 1,260 drives across those three cities finished before the simulation limit.

The [road sweep](review/gridlock-1.38.1-sweep.csv) retains separate results for both controls and all difficulties on each road. Run `python3 tools/road_sweep.py` to repeat the policy and endurance checks. The policy fixture offers a swipe every 45 ticks for up to 9,000 steps. Rotation cycles through each board’s headings. First selects the first available heading. Smart reads pressure and available gaps. The endurance fixture offers a swipe every 15 ticks, with two random-input seeds per ten, and checks geometry and scoring after each step.

The sweep completed 24,840 policy drives and 4,140 endurance drives. All 408 finite combinations passed the 18/20 minimum for the pressure-aware driver. The median survival on endless Coastal Loop beat the first-available driver in all six combinations. In 27 finite drives, a simpler policy reached the 150-second test limit. Continuing those drives with pressure-aware swipes finished 26 and overloaded one. None stayed stuck. The summary keeps the original timeouts.

| World Tour Rush Hour, Continuous Flow | Clears | Overloads | Gridlocks | Timeouts |
| --- | ---: | ---: | ---: | ---: |
| Pressure-aware | 950 | 3 | 7 | 0 |
| Rotating directions | 870 | 50 | 38 | 2 |
| First available | 814 | 104 | 42 | 0 |

Endurance covered 12,171,608 steps. A projection-only check initially flagged uphill vans on Cape Town’s climb. The geometry fixture now checks for separation along the pitched vehicles, including roof and trim, before testing their footprints. It rejects a deliberately overlapping pair. All 60 Cape Town runs passed on replay.

The [Rush Hour timing sweep](review/gridlock-1.38.1-timing.csv) compared 36 fixed cadences in Continuous Flow. The largest change from one tick to the next was five cities. On seed 2547 the pressure-aware driver cleared 47 cities against 46 for randomized timing. On shared clears the median scores were 24.5 and 21.6 points per car. On seed 1725 a two-second timer still cleared 46 of 48 cities. The small clear-rate gap is worth testing with players before raising traffic density again.

The exported Web pack matched the recorded results for 77 selected drives. The source and Web release suites cover the active light, amber transition, blocked lanes, opposite traffic, replay and mission boundaries. Rendered checks covered right-thumb, left-thumb and angled swipes, Tokyo’s scramble, menu motion and 48 city previews. Local WebKit and Chromium at 390×844 completed the Arcade, replay and PNG download checks. [Release notes](RELEASE.md#active-roads-and-traffic-recovery) include Mac frame timings and Web pack screenshots.

Still open · Mac frame pacing (91.94% under 18 ms on the isolated 15-minute run, below the earlier 95% target), [physical iPhone testing](DEVICE_TEST.md) and player sessions for difficulty, arrow readability, warning clarity and voluntary retries. The iPhone build is unsigned.

## Version 1.38 · Tour Arcade

Build 52 implements the [World Tour arcade plan](TOUR_ARCADE_PLAN.md). The [288-run comparison](review/gridlock-1.38-balance.csv) covers both Continuous Flow policies on all 48 cities at all three difficulties. Both policies clear Normal on this seed. On Rush Hour the traffic-aware driver finishes 37 cities, with six overloads and five gridlocks. The fixed timer finishes 31, with thirteen overloads and four gridlocks.

The 207 Arcade assertions include all eight missions, the Endless transition and return, replay isolation, calendar boundaries, local records and street activity. The release suites passed on source and the Web pack. The exported layout fixture passed 680,621 checks at five portrait sizes. Chromium and WebKit opened the passport, played Tokyo, replayed a loss, downloaded a PNG and entered Endless at 390×844. Native macOS verification and the unsigned Xcode build passed.

Still open · [Physical iPhone acceptance](DEVICE_TEST.md), including the native file destination, and player sessions to assess warning clarity, difficulty and replay value. The full multi-seed policy and endurance sweeps are separate from the release suite.

## Version 1.37 · Optional Queue overload

Build 51 adds [Gridlock only](GAME_DESIGN.md#gridlock-only--137) to the existing [Settings sheet](review/ui/gridlock-only.png). Queue overload remains on by default. With it off, full queues stay urgent and the only road loss is a fully blocked network.

In the exported game, all 69 roads in both control modes survived full queues with overload disabled. On Tokyo Rush Hour seed 1725, a single upward swipe produced an overload on tick 444 with the option on. With it off, the same drive reached gridlock on tick 2041. The 240 spillback checks and 106 navigation checks passed from source and the browser pack. WebKit and Chromium retained the selection on reload, showed it on Pause and restored overload when switched back on. The first native export stopped on a Godot font import error. A separate retry passed, including the unsigned iPhone build and Mac signature and archive checks.

Still open · Verify the toggle and full-bar feedback with players on physical iPhones. Some simpler Bonus streets cannot gridlock and can be left idle indefinitely in this mode.

## Version 1.36 · World Tour gridlock

Build 50 keeps scoring at version 3 and advances traffic tuning to 25. World Tour previously reserved downstream space on every road, which prevented a widespread backup from blocking the crossings. The [revised rules](GAME_DESIGN.md#world-tour-congestion--136) introduce restricted exits when multiple junctions are under pressure. The loss still requires stopped vehicles inside every intersection. A single neglected queue can still overload.

[Paired simulations across the 48 cities](review/gridlock-1.36-balance.csv) compare 1.35 and 1.36. Each cell counts simulated drives. No drive reached the 9,600-step timeout.

| Difficulty | Drives per build | Old clears | Old overloads | Old gridlocks | New clears | New overloads | New gridlocks |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Normal | 336 | 336 | 0 | 0 | 332 | 0 | 4 |
| Busy | 336 | 280 | 56 | 0 | 314 | 12 | 10 |
| Rush Hour | 528 | 354 | 174 | 0 | 403 | 58 | 67 |
| Total | 1200 | 970 | 230 | 0 | 1049 | 70 | 81 |

To reproduce, run `godot --headless --path . --script tests/tour_balance.gd -- POLICY DIFFICULTY SEED OUTPUT.csv` on each build. Difficulty 0 / 1 / 2 selects Normal / Busy / Rush Hour. Seed 1725 uses 45, 120, 210, 300, smart and single on every difficulty, plus 420 on Normal and Busy or jitter on Rush Hour. Seed 2547 adds 45, 210, jitter and smart on Rush Hour. Numeric policies alternate axes every N ticks. Jitter alternates after 25–41 seeded ticks. Smart and single follow the respective build’s warnings every 45 ticks in Continuous Flow and Single Release. Those policies adapt to the simulation. These runs compare timing strategies and do not predict human win rates.

| Two queues reach their dots | Six blocked crossings on Chicago | Result and retry |
| --- | --- | --- |
| ![Early pressure cue](review/ui/exit-warning.png) | ![All six crossings blocked](review/ui/chicago-gridlock.png) | ![Gridlock result](review/ui/gridlock-result.png) |

On Chicago, Rush Hour seed 1725, a switch every 210 ticks reached gridlock at 55 of 88 cars. Switching every 45 ticks cleared the same city after recovering from a blocked crossing. The spillback fixture checks both traces and the five-second outlet rule. The source and Web pack passed all twelve release suites. A targeted endurance run checked 256,450 steps across 74 traces with backups for vehicle overlap, reservations, gate safety and scoring. WebKit and Chromium exercised Tokyo, Rush Hour, queue relief and same-seed retry at 390 × 844. Mac signature and archive verification and the generic unsigned iPhone build passed.

Still open · Check the warning timing and meaning of exit stripes with players on physical iPhones. Assess difficulty and Gold targets against human runs.

## Version 1.35 live time and weather

Build 49 adds opt-in destination time and weather in World Tour, including the daily city. The [design](GAME_DESIGN.md#live-world-tour-conditions--135) describes the snapshot, preset mapping and fallback. The [service notes](RELEASE.md#live-city-conditions) cover attribution and hosting.

| Barcelona at 03:45 | Tokyo at 11:45 |
| --- | --- |
| ![Live overcast night](review/ui/live-barcelona.png) | ![Live clear day](review/ui/live-tokyo.png) |

Both captures use [Open-Meteo](https://open-meteo.com/en/docs) model data adapted to the game’s presets under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Verified all 48 coordinate pairs with the service. The offline fixture passed 120 live-condition checks and the existing atmosphere fixture passed 5,669 checks. Source and Web pack passed the eleven release suites. The layout fixture passed 644,631 checks across five sizes. One packed interaction run logged a headless dummy texture initialization error. It did not recur on a full rerun or three additional interaction runs. WebKit and Chromium switched from Barcelona to Tokyo and back to a manual preset. Blocking the weather endpoint in WebKit showed the saved fallback and allowed play. Mac signature verification and unsigned iPhone compilation passed.

Still open · Verify on physical iPhones, including Safari, background and resume, poor reception and daylight transitions.

## Version 1.34 city postcards and continuous signals

Build 48 keeps scoring version 3 and advances traffic tuning to 24. The [implementation record](TOUR_1_34.md) covers the daily city, four marks per stop, exact in-session return from detours, committed amber changes, arrival forecasts, Special efficiency targets and release tests. Five portrait sizes passed 634,746 layout checks. All 96 repeat-command pairs matched.

Open checks include physical iPhone memory and latency, human difficulty calibration, recognition of the new cues and voluntary retries. See the [device checklist](DEVICE_TEST.md).

## Version 1.33 scoring and traffic

[Design review](SCORE_AND_DIFFICULTY_REVIEW.md) · [Phone captures](review/ui/score.png) · [1,872-run comparison](review/gridlock-1.33-balance.csv)

The revised World Tour adds an amber interval on Busy and Rush Hour, a final surge, tighter queue limits and a shared-tunnel convoy fix. Scoring version 3 uses a capped quick-trip multiplier. The HUD shows grouped point gains at exits, car progress, the selected phase and the next multiplier. Previous scores remain archived.

On seed 1725 the 45-tick controller cleared 42/48 Rush Hour cities in each mode. All twelve misses cleared on the same seed when the timing changed. The bundled Web game passed 46 streak and signal checks, 1,291 Tour checks, 575,061 layout checks at five phone sizes, 1,037 interaction checks and 1,324 playtest checks. Browser checks covered the Tokyo walk cycle at 390 × 844 in WebKit and Chromium. Web, macOS and unsigned iPhone exports succeeded.

Still open · Test whether first-time players understand amber and streak loss, compare voluntary same-traffic retries and check readability during rain and darkness on a physical iPhone. The fixed-interval policy and long endurance sweeps are separate from the two-seed comparison. Neither full sweep was completed for this build.

## Version 1.32 Tokyo scramble

[Recorded crossing cycle](review/world/tokyo-walk.gif) from the Web export. The new renderer test checked 12 walkers through two crossing cycles, including spacing, vehicle clearance, sidewalk arrivals and Reduced motion. All 36,944 checks passed with the Web, macOS and iOS game packs loaded in the desktop renderer. The World Tour suite passed 1,290 checks including a late van, a held green and Single Release. Tokyo and Kruger cleared all 12 seed 1725 runs across both control modes and three difficulties, with geometry checked every tick.

Traffic, weather, interaction, layout and all 48 district art checks passed. WebKit and Chromium showed the walk countdown and reopening at 390 × 844. A physical iPhone check of crowd legibility is still open.

## Version 1.31 title gestures

Players can browse all 48 Tour cities or their unlocked Bonus roads from the title and swipe up to start. Confirmed gestures move one board. A cancelled drag preserves the current board and seed.

The exported Web pack passed 63 home and save checks, 84 navigation checks, 1,037 interaction checks and 573,711 layout checks across five portrait sizes. A rendered motion test passed 44 checks, including camera movement, cancellation and rapid changes. WebKit and Chromium passed browsing in both directions, wrapping, reloading and starting Rio de Janeiro. Confirm thumb comfort and slide smoothness on a physical iPhone during [device testing](DEVICE_TEST.md).

## Version 1.30 World Tour home

[The new home screen](review/ui/tour-home.png) starts a new player in Barcelona and returns existing players to their selected Tour city. All 48 stops are playable immediately. Tour and Bonus remember separate boards. The 21 original roads keep their unlock tracks. Bonus also holds Today's drive and the three Specials.

The local Web and macOS exports passed home and save migration (36 checks), navigation (84) and map routing (115,907 across 243 routes). The Web export passed 573,601 layout checks across five screen sizes. Rendered checks covered 48 city previews and 34 motion checks. Both control modes passed Bonus progression. WebKit and Chromium touch runs at 390 × 844 verified choosing New York, visiting Bonus, reloading into New York and pausing a drive.

Physical iPhone testing and human feedback on first-run difficulty and discovery of Bonus remain open.

## Version 1.29 World Tour districts

The [48-stage review and gallery](WORLD_TOUR_REVIEW.md) pairs the earlier views with captures from the Web export. Every stage has a larger network, two local scenes, specific vehicle profiles and a ground plan tied to the road coordinates. The [design record](SOL_WORLD_TOUR_PLAN.md#expanded-districts-in-1290) explains the timing and compatibility decisions.

Automated verification covered the 48 boards in both modes at three difficulties. All 288 seed 1725 runs cleared. The World Tour rules (1,104 checks), traffic (3,823), level routes (297), interaction (1,037), layout (398,212), conditions (5,669) and animated map (128,999 across 243 selection paths) passed. The Web pack passed 157,084 scenery checks at four portrait sizes. The Web and macOS packs passed all 48 primary landmarks, 48 companion scenes and 48 fleets, with 2,022 reserved details along paths and terrain. The unsigned iPhone build succeeded.

A second seed (12943) yielded 272 clears out of 288 on the first attempt, including all 96 Normal runs. The 16 remaining combinations cleared on retries with different decision times. Prioritize Rio on Rush Hour in Single release for human timing. The Web export passed left-thumb, right-thumb and projected swipe tests across all 69 boards. WebKit and Chromium verified selection, reload and play on the local export. An initial preview check missed the spin and drag gestures. An isolated repeat passed all 151 checks.

Open checks include phone performance and download time on mobile data, player recognition with the level name hidden, sightlines on a device in difficult weather, and human difficulty across the longer routes. Scores from earlier versions remain available, although direct comparisons may be affected by the changes in traffic.

## Version 1.28 iPhone controls and HUD

The [iPhone interface update](SOL_UI_OVERHAUL_PLAN.md#iphone-controls-in-128) adds press depth, interruptible transitions, a fixed tab row and a goal meter within the existing score display. The [animation preview](review/ui/controls.gif) uses frames from the running game.

The source, Web and macOS packs passed the 34 rendered motion checks. The project also passed layout (396,482 checks across five portrait sizes), navigation (84), interaction (1,037), World Tour map (128,999 over 243 routes), landmark previews (151), special integration (54), level routes (297), rewards (32) and conditions (5,669). The Web pack passed right-thumb, left-thumb and projected swipe checks on all 69 road levels with a fresh Continuous Flow profile. Each test tracks an eligible car so that an empty receiving lane cannot invalidate the check.

WebKit and Chromium passed touch checks at 390 × 844 and 320 × 568, including dismissing the menu, restoring a city on reload and saving a motion override. Web, macOS and unsigned iOS builds succeeded. On a physical iPhone, check the native haptic cue, touch latency, reach, safe areas and sustained frame times. Browser emulation and desktop rendering leave these questions open.

## Version 1.27 3D World Tour

The [map](SOL_WORLD_TOUR_PLAN.md#3d-world-tour-in-1270) now has raised terrain and a floating, rotatable [landmark island for each stop](review/world/islands.png). The source project, Web pack and macOS pack each passed 128,999 map checks on 243 routes across five portrait sizes. A separate rendered fixture passed 151 checks in each build, covering 48 distinct island previews, rotation by button and drag, reduced motion, scene cleanup and isolation from traffic. The two exported packs also passed all 48 in-game landmark checks.

UI layout (396,482 checks), navigation (84), interaction (1,037), level routes (297) and World Tour rules (777) passed. Local WebKit and Chromium exercised rotation, zooming into London, switching to the list, selecting New York, reloading and pausing. Web, macOS and unsigned iPhone builds succeeded. Physical iPhone frame times, thermal behavior and thumb comfort remain unverified.

## Version 1.26 interactive World Tour map

The [map and screenshots](SOL_WORLD_TOUR_PLAN.md#interactive-map-in-1260) cover all 48 destinations. The new touch fixture reached each stop from the overview at five portrait sizes from 320 × 568 to 430 × 932. It also exercised cancellation, panning, switching views, choosing a board while paused and dismissing the sheet without releasing traffic. Source, Web and macOS packs each passed 243 routes and 116,029 checks, including presence of the overview and 32 detail tiles.

Additional passing suites covered UI layout (387,362 checks), interaction (1,037), UI navigation (84), level routes (297) and World Tour rules (777). At 390 × 844, local WebKit and Chromium opened London from the map, used the list to reach New York, reloaded and paused the saved selection. Web, macOS and unsigned iPhone builds succeeded. One-handed comfort, map readability and pan performance on a physical iPhone remain unverified.

## Version 1.25 World Tour landmarks

The [48-destination gallery](WORLD_TOUR_SCENERY.md) records the new landmark models, local architecture and terrain. Every board passed the individual landmark check in source and in the exported Web pack. The full scenery suite completed 112,143 checks. The Web pack passed 71,720 World Tour scenery checks across four portrait sizes. The World Tour rules and conditions fixtures passed 777 and 5,669 checks respectively. WebKit and Chromium completed local World Tour navigation and reload checks. Web, macOS and unsigned iPhone exports built successfully. A 60-second Tokyo night and rain sample on an Apple M3 at 390 × 844 measured 17.447 ms p95 and 66 peak draws. After the first build, a weather review led to a darker etched border for the Nazca hummingbird so it stays visible under snow. Physical iPhone performance and recognition by players remain open.

## Version 1.24 World Tour

Adds 48 playable destinations (69 road boards plus three dispatch shifts). The [implementation record](SOL_WORLD_TOUR_PLAN.md) includes the compressed traffic layouts, local landmarks, screenshots and remaining more elaborate prototype ideas. All 288 primary runs cleared in both control modes at all three difficulties. On held-out seed 8201 all 96 Normal and 93 of 96 Rush Hour runs cleared, with per-tick vehicle separation checks. The original 21 boards matched all 126 recorded traffic traces across modes and difficulties. The focused World Tour fixture passed 777 checks, the final tour scenery fixture passed 71,676 checks, and the full layout fixture passed 382,310 checks. Web, macOS and unsigned iPhone exports succeeded. The Web pack is 22,526,224 bytes, compared with 5,880,632 bytes for 1.23.0. GitHub Pages deployment [51435676293](https://github.com/michael-baker-us/gridlock/actions/runs/51435676293) succeeded. The downloaded pack is 22,526,224 bytes, with SHA-256 `2ba86de4df8fd18bb282d7d8a669193e465caaf2570259df14a545e4a43bf6a4`. It passed the 777 focused World Tour checks. Local and deployed WebKit and Chromium tests selected several collections, returned to City, reloaded the selected location and entered gameplay. Two 60-second native samples on the Apple M3 at 390 × 844, night and rain, gave Downtown p95 17.477 ms and 65 peak draws, and Tokyo p95 17.392 ms and 66 peak draws, both with zero losses. The earlier three-sample 1.23 Downtown median p95 was 17.634 ms. These are desktop samples. Human landmark recognition, enjoyment and physical iPhone performance still require playtesting.

## Version 1.23 neighborhood scale and density

The [environment plan](SOL_NEIGHBORHOOD_SCALE_PLAN.md) is implemented across all 24 boards. The 21 ordinary boards now have 1,088 accepted registered scenery sites and 630 site origins inside the standard portrait, up from 749 and 451. The stadium, skyline, residential variants, frontage extensions and low courtyards preserve the existing roads and camera. The scenery suite passed 40,423 checks, and the atmosphere, navigation and dispatch integration suites passed. All 24 static scenes bake for native and Web export. The 5,880,632-byte Web game pack includes the denser art. Three completed 60-second night/rain desktop samples per version yielded median p95 frame times of 17.70 ms before and 17.63 ms after. Human recognition and physical iPhone testing remain open.

## Version 1.22.1 menu navigation

The menu uses a single fixed-height sheet at each portrait size. Run, Levels, Specials and Settings are direct tabs; weather returns through the Settings tab. Levels show records inline and select directly. Results include the score breakdown. Tap elsewhere on the visible town or swipe down to close the sheet without sending a command. Downward pulls on results expose the frozen scene. Staged traffic changes require explicit confirmation. The 107,710 layout checks and 84 navigation checks pass with the same sheet, tabs and footer across five portrait sizes. The live WebKit and Chromium flows pass at 390 × 844 and 320 × 568.

## Version 1.22 interface overhaul

The approved [UI overhaul](SOL_UI_OVERHAUL_PLAN.md) is implemented. The title waits for the player, driving keeps a compact counter, and the bottom sheet navigation exposes levels, specials, settings and recovery. First-touch dispatch, tap confirmation, same-seed replay and the paused road state are verified. The 49,520 layout and 58 navigation checks pass across 21 road boards, three special shifts and five portrait sizes. Source and hosted-package integration checks pass. All 126 policy comparisons pass, with 2,386 of 2,400 informed finite clears. All 1,260 endurance runs validated 3,826,745 ticks. The native and web releases use the same UI and simulation. Physical iPhone interaction and human comprehension testing remain open.

## Development history through version 1.3.1

The user approved a global directional swipe mechanic and multiple levels. Implemented four neighborhoods with one crossing, two connected crossings, three conventional crossings plus a controlled roundabout, and a four-crossing endless grid, with level-completion goals followed by endless play, safe simultaneous grants, per-block capacity, persistent unlocks, an unlocked-level picker and matching isometric scenery. Version 1.1.1 removes the multi-arrow intersection controls and ongoing reservation arcs. The prior Green Wave gates below document the earlier design and are historical.

Automated results for the global mechanic include 39 rule checks, 812 interaction checks, 298 logging/replay checks, and 60 endurance simulations validating 209,651 ticks and 766 multi-crossing swipes with no invariant failures. The first three levels completed on all 20 seeds under each of the three bounded control policies. The fourth level is endless; human difficulty, preference and one-thumb feel remain unmeasured.

Version 1.1.2 (tuning 6) increases demand in later layouts, rotates short arrival surges and introduces a contextual shared-swipe tutorial and road-edge countdown. On 20 held-out seeds with 0.75-second swipe opportunities, the pressure-aware policy completed all three finite boards every time and cleared a median 129 cars in the endless layout versus 31 during fixed rotation and 22 with first-available selection. The median endless survival times were 84.38, 29.33 and 20.48 seconds respectively. The updated endurance suite validated 176,722 ticks across 60 runs without invariant failures. These are automated policy outcomes and require human evaluation for difficulty and enjoyment.

Version 1.2.0 adds continuous roads, visually distinct neighborhoods, original shops, stalls, parks, offices and apartment geometry, a river bridge and a scenic roundabout with automatic exit traffic. The 130 scenery checks passed across compact and large viewports. The simulation and tuning remain version 6.

Version 1.2.1 combines vehicle geometry and shadows and pre-bakes static neighborhoods in the release to reduce frame cost and level-change latency. The expanded scenery checks and interaction suite passed. In the 25-second packaged transition stress, draw calls fell from 143 to 60, setup from 361 ms to 34 ms and the longest interval from 551 ms to 47 ms. Two optimized repetitions measured 96.33% and 94.53% of intervals below 18 ms. A final 30-second Downtown stress run measured 96.11% below 18 ms and 46 peak draw calls.

Version 1.3.0 completes the playable intersection-variety milestone. Bakery District’s former scenic circle becomes a fourth controlled junction with two directional curved paths, three-space approaches, automatic safe circulation and global-swipe grants. The pressure-aware policy cleared 19 of 20 tuning seeds and 18 of 20 independent seeds, and 179,558 endurance ticks passed safety checks including curved vehicle-body and island clearance. The final packaged 35-second roundabout stress run reached Downtown and rendered at approximately 60 fps with 94.9976% of frame intervals below 18 ms.

Human acceptance now focuses on understanding global release, identifying a downstream block, balancing shared traffic directions, voluntary retries, and reaching later levels. Physical iPhone and human sessions remain deferred. See [Release](RELEASE.md) for current build evidence.


## Current roadmap acceptance

Version 1.21.0 adds Canal Steps, Pine Pass and Beacon Field in the [Specials chapter](SOL_SPECIAL_DISPATCH_PLAN.md). The 1,800 dispatch simulations cover every difficulty and five decision policies. All 360 informed runs completed, while all 360 idle attempts expired. The 1,872 rule checks and 54 integration checks pass, alongside the existing 21-road campaign tests. Local WebKit and Chromium cleared every special and restored their best scores. The live package passed all 54 integration checks. Mac, unsigned iPhone and Web packages build with all 24 authored scenes. Human comprehension, preference and phone validation remain pending.

Version 1.20.0 implements the [scoring plan](SOL_SCORING_PLAN.md). Cars earn 10 clearance points, up to 10 for short waits and 5 for Nonstop trips. The finite target remains a car count. Result cards explain the score and compare same-seed completed drives. New score records preserve classic scores, difficulty and control categories, daily stamps and neighborhood access. All 756 paired simulations match the proposed points and earlier traffic outcomes. Additional stress comparisons tested held greens, rapid swipes, prioritizing fresh cars and possible completion bonuses. The initial three-part formula is ready for human evaluation. Both campaigns cleared twenty finite boards, and WebKit and Chromium completed Market Corner and persisted their scores after reload. All 1,260 endurance runs validated 3,826,745 ticks and all 126 policy groups passed, with 2,386/2,400 informed finite clears. Live Pages browser tests also passed after deployment.

Version 1.19.0 implements the [two-lane road plan](SOL_TWO_LANE_ROADS_PLAN.md) with two new neighborhoods. Same-axis opposing flows and parallel turn lanes use compatible reservations and shared receiving queues. The new lanes are tested in both controls. The focused rules passed 29 checks, the 120 endurance runs validated 309,848 ticks without invariant failures, and informed play cleared 477/480 runs on two separate seed sets. All 480 idle and 480 vertical-only trials ended in overload. Both full campaigns reached Coastal Loop through all twenty finite boards with no retries. Mac, unsigned iPhone and Web builds succeeded. GitHub Pages deployed version 1.19.0, and local and live WebKit and Chromium exercised both boards. Human comprehension and physical iPhone checks remain pending.

Version 1.18.0 implements the five-chapter [level progression plan](SOL_LEVEL_ORDER_PLAN.md). The picker and result action share stable board identities and the new route. A versioned set of available levels preserves legacy unlocks. Both controls cleared all 18 finite boards in sequence into Coastal Loop with no retries in the automated campaign. All 262 progression, 292 access/migration, 933 interaction, 31 rewards, 1,324 replay, 1,287 traffic and 62 route checks passed. Human evaluation of the difficulty curve remains pending.

Version 1.17.0 completes the nineteen-board [streetscape redesign](SOL_STREETSCAPE_PLAN.md). Each board uses an authored composition. The scenery fixture verifies composition coverage, mesh extents, road clearance, pier clearance, access links and projected queue visibility. All 19,995 scenery checks passed. All 114 matched traffic traces agree with 1.16, and the Web package decreased by 33.8%. Human visual recognition, preference and iPhone validation remain open.

Version 1.16.0 adds Spiral Terrace, with a climbing half-turn joining two ground-level and two upper-level intersections. Both floors remain active and use the same global swipes. The route is available from Neighborhoods → More. All 120 informed-policy trials cleared, and 60 endurance runs validated 152,368 ticks. All 108 pre-existing model traces matched 1.15.0.

Version 1.15.0 implements the seven playable prototypes in [Sol’s level variation plan](SOL_LEVEL_VARIATION_PLAN.md). Roads and Events are immediately selectable for evaluation. Per-stop directions, an elevated roadway, shared-lane transfers, garage waves, independent tram closures and police and tow trips have automated fixtures. The pressure-aware policy cleared 833 of 840 simulations across every prototype, difficulty and control mode. Every group met the 18/20 threshold. Terminal Loop and Skyway met the proposed informed-play advantage against both fixed rhythms on Rush Hour. Several other prototypes remain forgiving under fixed rotation. The later full lap, school crossing, sweeper and stadium wave experiments await evaluation.

Version 1.14.0 charges stopped vehicles throughout the draining and closed phases of Harbor Drawbridge and Rail Yard. Gate approaches have a fixed larger pressure budget to accommodate the timed interruption. Closing and reopening countdowns remain visible, critical warnings highlight the blocked queue, and the loss screen advises managing incoming traffic. The scheduled closure durations are preserved. All 943 rule checks passed, including 96 new gate-pressure checks. The pressure-aware policy cleared 235 of 240 gate runs at a 0.75-second command cadence, and 120 gate endurance runs validated 354,745 ticks. Mac, unsigned iPhone and Web exports succeeded.

Version 1.13.0 makes Continuous Flow the default control for new profiles and introduces two green phases shared by all neighborhoods. Either vertical swipe serves both up and down, and either horizontal swipe serves both left and right. New arrivals follow the selected phase until the player changes it. Existing reservations clear before cross traffic, and saved control preferences and scores persist.

Version 1.12.0 adds independent runtime time-of-day and weather presets across all eleven neighborhoods. The player can change either from Pause while preserving their exact traffic state, or select Auto for seeded variety. Fog, snow, rain and nocturnal lighting preserve the original scoring and safety model.

Version 1.11.0 implements the [player feedback and replay review](SOL_GAME_REVIEW.md). The finite HUD shows cars first, warning and release messages share one priority order, and results explain progress and offer same-seed practice. Park Avenue and Bakery District have completed-run nonstop records. Named neighborhoods, earned stamps, staged settings and the offline daily drive are implemented. Playtest logs distinguish retry, replay and advance choices. The milestone still needs human comparison and physical-device tests for enjoyment, retention and ergonomics.

Version 1.10.1 keeps Continuous Flow moving when earlier cars in the same lane are still crossing. In 93 isolated open-road trials covering every legal direction and all difficulties, 129 vehicles stopped at green in 1.10.0 and zero did in 1.10.1. These trials exclude cross traffic and gate closures. Separate tests verify that switching lights and closing gates prevent new followers from joining.

Version 1.10.0 adds optional Continuous Flow. A swipe sets a green direction until another swipe changes it. Automatic releases respect the shared crossing reservations. The control mode persists, and records are independent for each mode and difficulty.

Version 1.9.0 starts traffic after a three-second countdown, measures the time and space occupied by stopped vehicles at each open crossing, and warns the player before a neglected queue overloads. All eleven neighborhoods can now end in Queue Overload. Physical network gridlock remains a separate outcome.

Version 1.8.0 adds three traffic difficulties with scaled finite clearance targets and independent best scores. Version 1.7.2 adds a persistent speaker button and Web Audio gesture activation. Version 1.7.1 corrects all three rotary paths to counterclockwise circulation. Version 1.7.0 adds distinct authored scenery throughout the eleven neighborhoods while preserving all traffic layouts. Version 1.6.0 adds three separate neighborhoods and preserves the eight existing layouts and progression. Old Town has straight angled intersections, Garden Bend has a single long curve across two staggered crossings, and Crescent Circle has two long curves across three crossings including a rotary. The new series is accessible through the pause menu and unlocks independently from the original series.

| Gate | Current evidence | Status |
| --- | --- | --- |
| Game design and content | Twenty-one original neighborhoods, global one-thumb directional traffic, compatible two-lane movements, timed obstacles, rotaries, raised decks and selective long curved links | Implemented |
| Layout preservation | Version 1.7.0 matched all eleven 1.6.0 model layouts and runs. Version 1.7.1 changes the shared rotary circulation direction while preserving the layouts and controls. | Verified |
| Traffic safety and scoring | 1,399 traffic, 66 new-route and 29 two-lane checks, 756 matched scoring simulations and 3,826,745 endurance ticks across 1,260 runs in 1.22.0 | Automated pass |
| Progression | 286 campaign checks across both controls, 297 route and save migration checks, all 20 finite boards cleared in chapter order, Coastal Loop gridlock and retry, daily and persisted progress | Automated pass |
| Persistence and input | 941 interaction, 32 reward and 1,324 playtest checks, including score migration, same-traffic replay, daily score isolation, stamps and one-thumb directions | Automated pass |
| Skill and decision depth | All 126 policy groups passed in 1.22.0 with 2,386/2,400 informed finite clears. Holding one axis or direction failed in all 126 additional scoring stress trials. | Automated comparison, human difficulty pending |
| Atmosphere and feedback | 1,733 condition and 40,423 scenery checks pass. Scoring and results captured at compact and standard portrait widths with day, snow and night. | Verified |
| Release packaging | Twenty-one baked road neighborhoods and three special shifts, signed local Mac app and ZIP, unsigned iPhone device build and Web package for 1.23.0 | Local build complete |
| GitHub Pages deployment | Version 1.23.0 confirmed live at [Gridlock](https://michael-baker-us.github.io/gridlock/) on 23 December 2026 from commit `bd8afaa`, [workflow 51418538048](https://github.com/michael-baker-us/gridlock/actions/runs/51418538048) | Verified |
| Browser play | Local and live WebKit and Chromium verified the touch menus in 1.23.0 and entered and returned from every redesigned shift on Pages. The hosted pack passed 40,311 scenery, 84 navigation and 54 special integration checks. The earlier 1.22 releases cleared Market Corner and persisted records. | Automated pass, physical iPhone Safari pending |
| Sustained renderer | 900.003 seconds in single-release mode at 97.22% below 18 ms, and 900.006 seconds on version 1.10.0 Continuous Flow at 95.90% below 18 ms. Both exercised progression into Coastal Loop. The 1.13.0 Night/Rain Downtown regression measured 60 seconds with 99.28% below 18 ms and p95 of 17.14 ms. | Desktop passes, current 15-minute run pending |
| Human comprehension | At least 8/10 first-time players swipe unaided within five seconds and predict affected direction and groups | Requires observed participants |
| Human anticipation | Players recognize the pressure bars, recover endangered queues and distinguish overload from gridlock | Requires observed participants |
| Physical iPhone | Both thumb grips, touch feedback, cold launch, retry timing, sustained performance and airplane-mode lifecycle | Deferred at user's direction |

Current builds and screenshots are in `build/release-1.23.0/` and `build/web/`. See [Release](RELEASE.md) for current and historical qualification results.


## Earlier development milestones

The approved proposal is the detailed rationale for the phases below.

| Phase | Status and target |
| --- | --- |
| 0 · Paper test | Short, long and rescue gap fixtures run against the actual motion model. Human tabletop observation is unmeasured. |
| 1 · Device input | Touch/drag, audio, graded haptics, settings, safe areas, offline persistence and interruption are implemented and regression-tested. Physical iPhone validation deferred at user direction. |
| 2 · Prove the catch | Both linked and single-crossing control are available, with local paired study records and replay tests. Human preference and anticipation are unmeasured. |
| 3 · Prove a run | Tuning version 2 adds authored arrival patterns and rotating surges, and meets the initial automated skill target. Human run-length and fairness tests are pending. |
| 4 · Finish the block | Finished isometric voxel-style town art, block-built vehicles and shops, soft shadows, typography, feedback, sound, settings, batched geometry and release packages are implemented. Physical-device profiling remains deferred. |

## Earlier Green Wave acceptance criteria

These are the historical targets for the original two-crossing concept. The current global-control gates are above.

| Test | Target |
| --- | --- |
| Comprehension | 8 of 10 new players release unaided in five seconds and predict the next group. |
| Anticipation | By run three, 7 of 10 deliberately catch a convoy and explain when a side group will fit. |
| Preference | 7 of 10 prefer linked crossings and 6 voluntarily restart twice. Counterbalance layout test order. |
| Skill | Across 20 paired seeds, a gap-reading policy beats fixed rotation and fastest legal release by 20% in median score with identical input cadence. |
| Fairness | 9 of 10 identify the cause of failure and 8 suggest a saving move. No overlap, concealed arrival, duplicate score or forced deadlock. |
| Ergonomics | Both grips on compact and large iPhones, 50 strokes per hand, 95% intended selection and no grip change or double release. |
| Responsiveness | 95th-percentile input feedback within 50 ms, cold start within 2 s, retry to motion within 250 ms on the oldest supported phone. |
| Performance | At least 95% of frame intervals below 18 ms in a 15-minute release stress run. Check heat and power. |
| Offline | Airplane-mode cold start, play, lose, retry, suspend during warning, resume, relaunch and saved best. |

Before expanding content, recruit ten first-time players including left-handed players, observe without coaching and ask them to describe decisions. Compare a deliberately simplified single-crossing control prototype. Keep separate counts for observed results and hypotheses.

## Verification log

Verified on 17 December 2026 with Godot 4.7.2 and Apple M3 using the Mobile/Metal renderer.

- Traffic suite passed 373 checks including deadline relief, catch and recovery scoring, safe following, crossing conflicts and twenty same-seed replay comparisons.
- The rendered smoke test passed at compact (375 × 667) and large (430 × 932) window sizes, covering rejected/cancelled touches, opening swipe, catch, pause, persistence and one-stroke retry.
- The 20-seed strategy comparison used one command opportunity every 15 ticks and ran to loss or 120 seconds.

| Policy | Median score | Median survival |
| --- | --- | --- |
| Fixed rotation | 1,240 | 99.88 s |
| Fastest legal | 1,525 | 116.75 s |
| Gap-aware | 1,870 | 117.97 s |

The gap-aware policy scored 22.6% above the fastest legal policy and 50.8% above fixed rotation. This meets the initial automated skill threshold for the current arrival director. Human skill and enjoyment remain unmeasured.

- Godot exported the Xcode project and Xcode built the unsigned Debug arm64 iPhone app. The installed simulator requires arm64, while the supplied 4.7.2 debug simulator archive contains x86_64 objects only. Simulator deployment is pending a compatible template.
- A physical device, signing team, human playtest, release-build thermal/latency checks, and the single-crossing comparison are still outstanding.


## Validation iteration · tuning version 2

- Added seeded authored arrival patterns, separate lane sequences, rotating surges, stopped-queue regrouping and clearer catch availability/arrival-size cues.
- Added a development-only single-crossing comparison, a paired playtest protocol, local run logs and a summary script. See [Playtest guide](PLAYTEST.md).
- Model suite passed 366 checks. The playtest/replay suite passed 140 checks, and the real rendered input smoke passed for the single board and linked board, including logging, pause, scoring and retry.

| Policy | Median score | Median survival | Shortest run | 120-second runs |
| --- | --- | --- | --- | --- |
| Fixed rotation | 1,212.5 | 101.01 s | 55.02 s | 0/20 |
| Fastest legal | 1,462.5 | 112.71 s | 81.72 s | 6/20 |
| Gap-aware | 1,820 | 120 s | 98.35 s | 11/20 |

The gap-aware policy improved on the fastest legal policy by 24.4% and on fixed rotation by 50.1%. The automated target still passes. Every tested gap-aware run survived the opening and transition to vans. These are simulated policies and cannot establish real-world enjoyment or intentional use.

The standalone macOS release is in `build/macos/Gridlock.app`. Both packaged layouts were launched with explicit seeds and verified to write valid local run-start and run-end records. Synthetic verification logs are kept in the ignored build folder, separate from human sessions. The unsigned native iPhone release is in `build/ios-release/`, with an exported Xcode project and a successful Release arm64 device build. The Apple Silicon simulator archive remains affected by the upstream Godot issue ([4.7.x](https://github.com/godotengine/godot/issues/122379), [4.8](https://github.com/godotengine/godot/issues/126450)). A connected phone and signing team are still required for the physical test. The paired ten-person pilot remains the next unmeasured acceptance gate.

## Version 1.0 · Isometric release candidate

Completed the implementation and locally executable verification stages on 17 December 2026. Following the requested visual refinement, the town uses an angled orthographic camera, diagonal projected roads, bright grassy lots, cubic trees, block-built houses and chunky original toy vehicles. The swipe recognizer accepts projected road axes and their cardinal equivalents. The native build and Mac bundle were regenerated from this design.

- All 920 rule, replay and interaction checks passed, and an extended 60-run test validated 388,291 simulation ticks without an invariant violation.
- The paired policy comparison retained its 24.4% advantage over fastest-legal swipes. The final board passed rendered control and queue-visibility checks at four portrait sizes.
- Synthetic Mac render-callback p95 was 33.9 ms for a grant and 16.7 ms for retry-to-motion.
- The earlier visual build rendered for 853.975 seconds before the window was closed, with 97.76% of intervals below 18 ms. The final isometric release completed a 300-second render run with 97.50% below 18 ms and p95 of 17.38 ms. One isolated 1.02-second interval was observed. Neither run substitutes for the physical-phone benchmark.
- The packaged Mac app passed a network-denied run, bundle signing verification and archive integrity. The final unsigned arm64 iPhone Release build succeeded.

The latest builds, gameplay stills, icon and reports are under `build/release/`. See [Release and verification](RELEASE.md) for the artifact map. The user requested continuation without a connected phone. Signed installation, real-device profiling, and the ten-person human pilot remain deferred and unmeasured.

## Version 1.0.1 · One-thumb controls

Added two stacked, full-width swipe rows in the lower safe-area region. The upper and lower crossings are selected directly by the swipe's starting row. Both remain directly interactive in the map. The two rows leave all queue and arrival cues visible, including the simulated generous home-indicator inset.

The interaction suite now passes 813 checks, including both left-edge and right-edge row gestures and same-thumb alternating catches. Compact and large rendered smoke tests passed. Row-origin synthetic grant-to-frame p95 measured 33.9 ms. The new Mac app, archive, screenshots and unsigned iPhone Release build are in `build/release-1.0.1/`. Physical grip comfort remains unmeasured.

## Version 1.0.2 · Direction-only input

Following feedback about the one-thumb rows, the whole play area now accepts directional swipes. Up advances the next available northbound crossing, prioritizing the convoy closest to the exit. Left and right clear their respective side roads. The map highlights the upcoming forward target. No intersection-selection controls remain.

The new input passed 812 interaction checks, and the model and replay suites passed 376 and 140 checks. The route-constrained endurance suite validated 391,493 ticks across 60 runs without invariant failures. The gap-aware policy's median score remains 1,820. Against direction-only baselines it beats fastest-legal by 18.6% and fixed rotation by 23.0%, slightly missing the provisional 20% fastest-legal target. Human tests should guide any further balance changes.

Current release artifacts and verification reports are in `build/release-1.0.2/`. Physical grip, haptics and comprehension still need human testing.
