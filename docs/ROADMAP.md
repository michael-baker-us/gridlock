# Roadmap

## Final local release candidate · version 1.3.1

The user approved a global directional swipe mechanic and multiple levels. Implemented four neighborhoods with one crossing, two connected crossings, three conventional crossings plus a controlled roundabout, and a four-crossing endless grid, with level-completion goals followed by endless play, safe simultaneous grants, per-block capacity, persistent unlocks, an unlocked-level picker and matching isometric scenery. Version 1.1.1 removes the multi-arrow intersection controls and ongoing reservation arcs. The prior Green Wave gates below document the earlier design and are historical.

Automated results for the global mechanic include 39 rule checks, 812 interaction checks, 298 logging/replay checks, and 60 endurance simulations validating 209,651 ticks and 766 multi-crossing swipes with no invariant failures. The first three levels completed on all 20 seeds under each of the three bounded control policies. The fourth level is endless; human difficulty, preference and one-thumb feel remain unmeasured.

Version 1.1.2 (tuning 6) increases demand in later layouts, rotates short arrival surges and introduces a contextual shared-swipe tutorial and road-edge countdown. On 20 held-out seeds with 0.75-second swipe opportunities, the pressure-aware policy completed all three finite boards every time and cleared a median 129 cars in the endless layout versus 31 during fixed rotation and 22 with first-available selection. The median endless survival times were 84.38, 29.33 and 20.48 seconds respectively. The updated endurance suite validated 176,722 ticks across 60 runs without invariant failures. These are automated policy outcomes and require human evaluation for difficulty and enjoyment.

Version 1.2.0 adds continuous roads, visually distinct neighborhoods, original shops, stalls, parks, offices and apartment geometry, a river bridge and a scenic roundabout with automatic exit traffic. The 130 scenery checks passed across compact and large viewports. The simulation and tuning remain version 6.

Version 1.2.1 combines vehicle geometry and shadows and pre-bakes static neighborhoods in the release to reduce frame cost and level-change latency. The expanded scenery checks and interaction suite passed. In the 25-second packaged transition stress, draw calls fell from 143 to 60, setup from 361 ms to 34 ms and the longest interval from 551 ms to 47 ms. Two optimized repetitions measured 96.33% and 94.53% of intervals below 18 ms. A final 30-second Downtown stress run measured 96.11% below 18 ms and 46 peak draw calls.

Version 1.3.0 completes the playable intersection-variety milestone. Bakery District’s former scenic circle becomes a fourth controlled junction with two directional curved paths, three-space approaches, automatic safe circulation and global-swipe grants. The pressure-aware policy cleared 19 of 20 tuning seeds and 18 of 20 independent seeds, and 179,558 endurance ticks passed safety checks including curved vehicle-body and island clearance. The final packaged 35-second roundabout stress run reached Downtown and rendered at approximately 60 fps with 94.9976% of frame intervals below 18 ms.

Human acceptance now focuses on understanding global release, identifying a downstream block, balancing shared traffic directions, voluntary retries, and reaching later levels. Physical iPhone and human sessions remain deferred. See [Release](RELEASE.md) for current build evidence.


## Current roadmap acceptance

The approved global-swipe design is implemented, including four levels, the controlled roundabout, continuous original isometric scenery, traffic physics, queue pressure, score and unlock persistence, quick retry, sound, haptics, reduced motion and offline play. Version 1.3.1 fixes cleanup of outstanding baked-neighborhood prefetches on exit, and adds final packaged progression verification. The earlier Green Wave and paired-layout targets below are historical. The following gates apply to the current game.

| Gate | Current evidence | Status |
| --- | --- | --- |
| Game design and content | All four layouts, one global directional gesture, cars and vans, roundabout, escalating demand, visual jam countdown and saved progression | Implemented |
| Traffic safety and scoring | 56 rule checks, 178 scenery checks, 315 log/replay checks, 179,558 validated ticks across 60 simulations including curved-body and island clearance | Automated pass |
| Full progression and retry | Actual packaged PCK, injected directional touch events from a comfortable origin, all three finite levels completed with no retries, reached Downtown, genuine loss and one-swipe retry | Automated pass |
| Persistence and offline | 28-check network-denied progression and lifecycle test; saved scores, all unlocks, learned cues, preferences and relaunch verified. Compact rendered smoke also passed with network denied | Automated pass on Mac |
| One-thumb input | 816 interaction checks, 800 varied cardinal/projected strokes at both portrait sizes; compact left-thumb and large projected-axis rendered smoke passed | Automated pass; real grip pending |
| Skill and decision depth | 20-seed Downtown median 129 cars pressure-aware versus 31 fixed rotation and 22 first available, exceeding the 20% improvement goal. Bakery District completed on 19/20 tuning seeds and 18/20 independent seeds | Automated pass; human intent pending |
| Responsiveness | Final package at 390×844 on Apple M3, 50 synthetic down/grant samples split across grips and 10 retries. p95 17.06 ms down, 33.89 ms grant and 17.23 ms retry motion | Desktop callback target passed; physical latency pending |
| Sustained renderer | Completed 900.004 seconds beginning at Market Corner through all layouts and repeated Downtown runs. 53,954 intervals, 95.97% below 18 ms, p95 17.74 ms, 1,744 cars, five jams and retries | Desktop target passed; phone measurement pending |
| Release packaging | Mac universal bundle and verified ZIP, native unsigned arm64 iPhone Release compilation, portrait-only iPhone target with iOS 16 minimum | Local build complete; device signing pending |
| Human comprehension | At least 8/10 first-time players swipe unaided within five seconds and predict the affected direction and groups | Requires observed participants |
| Human anticipation | At least 7/10 deliberately release a pressured direction and explain a blocked downstream queue by their third run | Requires observed participants |
| Human fairness and replay | At least 9/10 identify the jam cause, 8/10 suggest a saving move and 6/10 voluntarily retry twice | Requires observed participants |
| Physical iPhone | Both thumb grips, 50 strokes per hand, 95% intended gestures, p95 touch feedback ≤50 ms, cold launch ≤2 s, retry ≤250 ms and 95% of frames below 18 ms over 15 minutes, temperature/energy and airplane-mode lifecycle | Deferred at user's direction; no connected device |

The 1.3.1 native iPhone bundle compiles for arm64. Local inspection confirms Xcode's installed iOS 26.5 simulator runtime supports arm64 only, while the pinned Godot 4.7.2 simulator engine archive contains x86_64 objects only. The `devicectl` device list was empty. These are specific outstanding deployment constraints. The Mac results and simulated policies support the local engineering checks; human and physical measurements still require the actual [playtest protocol](PLAYTEST.md) and [device acceptance](DEVICE_TEST.md).

**Local roadmap completion:** All implementation, local release packaging and locally executable verification gates are complete. The 15-minute run passed the earlier 95% frame-interval target on the Mac, with no recorded thermal or performance warnings. Physical iPhone deployment, device measurements and the ten-person observed playtest remain unmeasured.

All locally executable current outputs and verification reports live under `build/release-1.3.1/`. See [Release](RELEASE.md) for detailed results.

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
