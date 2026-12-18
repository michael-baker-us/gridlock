# Gridlock · Game design and development proposal

**For review · 17 December 2026 · No implementation yet**

## 1. Make a gap, then catch the cars

A little yellow convoy is headed up Market Street. A delivery van is waiting on the cross street. Can you slip the van through before the convoy arrives?

**Swipe through a crossing in the direction you want traffic to go.** One group goes. The crossing then closes itself. Send cars up the block, fit cross traffic into their travel time, and open the next crossing just before they have to brake. Catch the group in motion and a green ripple follows it all the way out of town.

The first reward is seeing a queue unspool. The second is discovering that a moving convoy is a clock you can read. The design goal is for an expert to slip a side group through a gap a beginner would leave empty. A missed catch leaves an ordinary queue, so there is room to recover.

Design for a first satisfying action in five seconds, an early run of roughly 45–90 seconds and a fresh attempt with one swipe. All counts, timings, scores and thresholds below are proposed test values. None are measured results.

## 2. Choose the gesture

| Criterion | Green Wave · swipe through a crossing | Cut the Line · swipe along a queue | Switchyard · flick a fork toward an exit |
| --- | --- | --- | --- |
| What one gesture controls | Give one direction passage for one marked group | Sweep from a chosen tail car to the front to send exactly that many | Set the route for the next group before it reaches a split |
| One hand | High. Short strokes at two fixed locations | Medium. Long queues demand reach and the thumb hides the cut | High if the forks stay central |
| Learning | High. Follow the road arrows | Medium. Players must discover where a stroke starts matters | Medium. Must read destinations and predict both routes |
| Depth | Fit a crossing into a moving gap or reserve it early | Trade small frequent releases against efficient long batches | Balance route length, merges and downstream storage |
| Replay value | Changing gaps break memorized rhythms | Good until one batch size dominates | Strong with varied layouts, weaker on one solved fork |
| Visual payoff | Two streets knit together without a brake light | A precisely selected string peels away | Streams fan out and rejoin |
| Skill growth | Read speed, length and time to clear | Precise selection and capacity estimates | Plan routes several groups ahead |
| Technical cost | Medium. Two reservations and a bounded middle lane | Medium. Reliable moving hit targets and readable previews | Higher. Branches, merge priority and route previews |
| Short sessions | Excellent. First swipe works on one road | Good once selection is learned | Fair. More board reading before the first choice |

**Pick Green Wave.** It keeps the decision visible after the thumb lifts. Borrow the queue idea's clearly marked group, but let the game choose its size. A persistent priority swipe would let players park a light on green. A tap to stop or resume adds a hidden mode and makes accidental touches consequential. Redirecting individual cars adds a destination-reading task. Leave all three out of the first build.

The risk is a rote sequence of up, across, up. Vary **when** a gap exists and **what fits** in it. If a fixed sequence performs as well as observing traffic, change the traffic before adding controls.

## 3. The whole board

One quiet shopping block, seen in portrait. Arrows show legal strokes. Each cross street runs one way. The letters are for this document only.

```text
               north exit
                   ↑
    west exit ←─── B ───← bakery queue
                   ↑
              five spaces
                   ↑
    park queue →── A ───→ east exit
                   ↑
              south queue
```

- **A**, the lower crossing, accepts ↑ and →. **B**, the upper crossing, accepts ↑ and ←. Players swipe on either crossing, never at the far edge of a queue. The three incoming roads each have a visible end marker.
- Only northbound cars use both crossings. A cross-street car exits after one. The middle block holds five car lengths including gaps. Its painted spaces make spillback visible. It has no separate failure timer.
- A single evolving crossing is a useful control for testing, but offers little reason to look ahead. Two crossings let a decision at A change the options at B. A scrolling world hides a threat under the thumb or offscreen. Random road layouts would make players relearn where to touch. Keep the map fixed and vary the arrivals.
- Reserve roundabouts, rail gates, highway merges and other settings for later experiments. Each changes what a swipe promises.

### A typical run after the opening lesson

1. **See.** Three cars wait at A. A traveling stripe points north. The board is live to touch, but time and arrivals wait for the first valid swipe. No title screen.
2. **Send.** Swipe up at A. A painted bracket identifies the departing group. The front lifts slightly, the others follow, and three spaces in the next block light up.
3. **Read.** A bakery car waits at B. A short trail of road studs counts down the approaching convoy's travel. Either send the bakery car left now or reserve B for the convoy and leave the bakery car waiting.
4. **Catch.** Swipe up at B while the lead car crosses the bright studs and before the brake stripe. The convoy sails through, the road glows from A to B and two notes resolve. An early reservation is safe but ties up the crossing. A late swipe clears a stopped queue for regular points.
5. **Adapt.** The park road starts filling. Swipe right at A while B is busy. Watch for the next bunch, decide which queue can wait, then repeat.
6. **Recover or retry.** A full approach starts a visible countdown. Free space in time to save it. Otherwise the camera stays still, the jammed road remains highlighted and a fresh swipe on the starting road launches the next run.

### The decision in numbers

Measure from the moment the lead car leaves A. In a test fixture it reaches B's brake stripe at **1.6 s**. The bright stretch starts at **0.7 s**. A single waiting car sent left immediately clears B at **0.9 s**, leaving **0.7 s** to catch the convoy. A longer group taking **1.9 s** would force a stop. Its striped tail projects past the brake mark on the same timing guide.

For that longer group, if the bakery has room, hold the side street and time the north swipe for the bright stretch. With the bakery near failure, take the stop, save the street and restart the chain. Both are good decisions in different states. These times are example outputs to tune against the motion model. Players see moving marks, never a stopwatch.

## 4. Thumb and phone experience

- Center A and B around 68% and 44% of usable height, respectively, on the same vertical axis. Start with generous 88 × 88 pt crossing regions extended a short way along each incoming lane. Keep regions disjoint. A short stroke beginning on an incoming lane or the junction itself works. No reach to the top exit. Test mirrored grips before adding a handedness setting.
- Keep action and score inside safe areas. Fit the complete board to the smaller available dimension. On taller phones extend scenery outside the board. Preserve hit sizes and visible queue capacity on short screens. Apple's [game control guidance](https://developer.apple.com/design/human-interface-guidelines/game-controls) recommends at least 44 × 44 pt for frequent controls.
- On touch-down, lock the nearest eligible crossing under the finger. Raise its curb tabs immediately. As direction emerges, highlight the selected group *ahead* of the thumb. Commit once displacement reaches 24 pt within 35° of a legal arrow. Use logical points after viewport conversion. Stroke speed and length never change group size.
- One finger, one command until lift, even across two crossings. Ignore extra fingers, off-road starts, short taps and system-cancelled strokes before commitment. A diagonal can straighten before lift. A wrong-way stroke briefly reveals valid arrows. A committed move stands after lift.
- A busy crossing shows a shrinking bar tied to the last departing bumper. A blocked exit shows occupied spaces. Reject both locally with a soft curb movement. Never store a surprise future release. Preview and commit use the same eligibility check. Test near-boundary misses before considering a small input buffer.
- Freeze simulation, countdowns and audio on interruption. Discard touches. Return to a still board with a large tap-to-resume surface that consumes the tap. Never simulate elapsed background time. A small pause affordance outside the roads opens the same surface with sound and haptic toggles. Persist preferences and best score locally. Cold launches start a fresh board.
- Package everything offline. Preload the tiny scene, reuse vehicles and effects, reset in memory, throttle idle screens and stop work in the background. Target 60 fps, with effects reduced first under load. Avoid continuous vibration and unnecessary high-refresh rendering.

## 5. Rules that make the puzzle fair

### Passage and vehicle behavior

| Rule | First playable specification |
| --- | --- |
| Group | Starting at the front, bracket consecutive waiting vehicles until the next would exceed three space units. A car uses one, a delivery van two. Never skip a van. New arrivals wait for another swipe. |
| Moving group | At B, the first northbound group is selectable as soon as its leader exits A, provided no stopped group is ahead. Keep the original membership for a moving catch. Once stopped, form a regular queue. |
| Commitment | One group owns a crossing from acceptance until its last rear bumper clears. Early B reservations wait for their moving group. Other lanes remain stopped. No timer can cut a vehicle in half. |
| Capacity | For northbound sends at A, shorten the bracket to fit the unclaimed middle spaces. Claim space for every member before granting passage. Hold each claim until its vehicle clears into the north exit. Exterior exits always drain. |
| Motion | Cars accelerate smoothly toward a capped speed, brake for the next bumper or a closed stop line and maintain a minimum gap. Vans accelerate more slowly and take longer to clear. Keep speeds readable and consistent within each class. |
| Spillback | If the middle fills, A's north stroke shows the blockage. B can always drain north once its current group clears. Both cross streets can still drain independently. |

Use a lane list ordered front to back and distance along a path. At each fixed tick consume due arrivals, resolve commands in input order, update leaders before followers, release cleared reservations, then evaluate timers and scoring. Constrain travel by braking distance and clamp final positions to safe gaps. Use a shared conservative prediction of rear clearance for the timing guide and tests. If a gap is uncertain, show it as tight. Never promise a fit the simulation cannot deliver.

Keep a stable group ID through A and B. A following group may queue behind a moving one. It cannot claim B ahead of it. A catch is judged on the lead car's position when B grants passage, with no prior forced braking in that group. Once the leader starts braking for the stripe, a swipe can still grant ordinary passage immediately, even before a full stop. Safety is automatic. No collision physics, driver randomness or player-caused crashes. Turns can later use curved paths and merges a shared exit reservation if a test justifies them.

### Scoring

- **10 points per vehicle** when its rear clears the final crossing. Count once, including vans. A is progress for northbound traffic, never a second payout.
- **Green Wave.** Grant B north while the moving leader is inside the marked catch stretch. Award an extra **5 points per vehicle × chain level** when that group clears B. First catch ×1, then ×2, then ×3 maximum. Three clean cars on a second catch earn 30 + 30 = 60.
- A northbound group that brakes for B or receives an early reservation breaks the streak. Store earned bonuses with the group so a later miss cannot erase them. Cross traffic neither advances nor breaks the streak. Show only total and a brief chain mark.
- The time saved by keeping traffic moving is the congestion reward. No idle points, points per swipe, near-miss rewards or separate efficiency meter. Check that players who serve side streets outscore those who farm the boulevard over a full run.

### Pressure and loss

Each outside approach holds five units. **When full, the final three curb segments drain over three continuous seconds.** The same warning applies if a waiting van cannot fit into the last single space. Show one waiting vehicle at the boundary, including a van's two-space marking. While it waits, pause that road's arrival sequence. Never accumulate an invisible backlog.

Release space as rear bumpers leave the approach. Reset the timer the instant the lane has room for its waiting vehicle, or one free space if nobody is waiting. On the deadline tick, relief wins. If the waiting vehicle then fills the road again, animate its entry and start a fresh three seconds. For example, at five occupied spaces with a van waiting, clearing one car leaves the warning active. Clearing a second admits the van. Mark both required spaces with hatching. If a jam persists, freeze on that road with a short cause such as “Bakery road full,” score and best. Ignore the losing finger until lifted. A fresh upward swipe on the reset ghost of A both restarts and sends the first group. No interstitial or forced animation.

| Active time | Arrival direction and pressure | What changes for the player |
| --- | --- | --- |
| Opening, 0–12 s | Stage the first north send, then offer a clear catch. On the next wave introduce one bakery car, then the park road. Keep a safe recovery gap. | Learn the two crossings without text. |
| 12–35 s | Stagger singles and pairs across all three roads. Start near one space unit per second total. | Spot room to clear a side street. |
| 35–65 s | Mix in vans and bunches. Try 1.4 units/s with short quiet intervals. | Compare tail length to the approaching wave. |
| 65 s onward | Alternate which side surges. Increase demand in small steps toward measured sustainable throughput. | Choose when to sacrifice a catch. |

Test three variations of the same opening picture. Keep the northbound group identical so the player learns to inspect the side road.

| At the moment the wave leaves A | Expected decision |
| --- | --- |
| One bakery car and another bunch in sight | Slip it through, then catch the wave. |
| A van and car bracketed together, two spaces free and no incoming bunch | Let the long group wait. Catch the wave first. |
| Same long group at the front, road full and only two seconds of warning left | Send the long group immediately, accept a broken chain and drain B next. |

Use short authored arrival patterns with seeded selection and a recent-repeat limit. Give every surge a visible approach cue. Keep the first lesson repeatable, shorten hints after success and vary the first decision on subsequent runs. Reject patterns or transitions that force failure from a healthy board with reasonable response time. Tune difficulty by demand and overlap, keeping vehicle physics and gesture thresholds stable.

## 6. Look and sound of Market Street

**A painted wooden town with working roads.** Picture a mint bakery with a striped awning, a tiny park kiosk, butter-yellow hatchbacks and a delivery van carrying an oversized loaf. Cars have chamfered corners, chunky inset wheels and a single bright windshield. Reserve the richest colors for things that move. The loaf makes the slow vehicle recognizable from above.

Use a fixed, steep orthographic 3D camera with no horizontal rotation. Road directions line up with thumb directions. Show enough facade to sell the miniature scale. Keep buildings low at corners and cast soft, short shadows away from stop lines. Slate-blue roads, warm ivory paint and muted grass give bright vehicles a quiet background. Bake static lighting and use simple contact shadows for cars.

| Moment | Picture | Sound and touch |
| --- | --- | --- |
| Ready | White road chevrons and a bracket around the next group | Quiet tire noise. No repeating prompt tone. |
| Release | A painted stripe runs ahead of the group. Bodies rock back slightly. | A wooden click and a light tick on acceptance. |
| Gap | Studs along the block go dark as the leader advances. A side group's projected tail is a short striped band on that path. | A soft rising note as the leader enters the catch stretch. |
| Catch | A mint ripple joins the crossings, with a few paper flecks behind the last roof. Leave the next target clear. | Resolve the note into a chord. One crisp pulse, with pitch rising across the chain. |
| Jam | Brake lights, compressed spacing and three hatched curb segments that shrink in order. | A single low horn on warning, then a muted clunk at loss. |

Never rely on hue, audio or vibration alone. Reduce motion by removing body bounce and paper flecks while retaining road cues. Cap simultaneous voices and combine overlapping haptics. Start without music so the player's successful releases supply the rhythm. For the screenshot test, show a moving group, one waiting van and a highlighted gap. Ask which way traffic can go with the HUD covered.

## 7. Technology decision

**Start with a pinned stable Godot 4 release, typed GDScript, the Mobile renderer and Xcode for iOS builds.** The scene is small enough to test real 3D immediately. Plain scripts, text scenes and repeatable headless scenarios give Codex changes a short feedback loop. Keep this choice conditional on the first device test.

| Stack | Fit for this game | Trade-off and decision |
| --- | --- | --- |
| Godot 4 | [MIT license](https://godotengine.org/license/), [mobile 3D rendering](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html), [headless execution](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html) and [Android export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html). Touch and audio can stay in the engine. | [iOS export requires macOS and Xcode](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html). Budget for device testing and possibly a small [native plugin](https://docs.godotengine.org/en/stable/tutorials/platform/ios/ios_plugin.html) for expressive haptics. Include license notices. Best balance here. |
| Unity with C# | Good alternative for a team fluent in C#, 3D profiling, mobile audio and Android delivery. Isolate rules in C# tests. | More editor and package management than this board needs. [Licensing depends on financial eligibility](https://unity.com/legal/editor-terms-of-service/software). Reconsider if existing Unity expertise or device profiling changes the balance. |
| Swift with SpriteKit | [SpriteKit](https://developer.apple.com/documentation/spritekit) suits a 2D board with pre-rendered toy sprites. Direct access to iPhone input, native haptics, audio and lifecycle, with one Xcode project. | My fallback if iOS feel dominates and sprites pass the art test. Multiple angles and animation variants require an asset pipeline. Android would need another client. |
| Swift with RealityKit or SceneKit | Native 3D and Swift tests would keep platform integration close. | Apple [deprecates SceneKit and recommends RealityKit](https://developer.apple.com/documentation/scenekit/). Evaluate RealityKit for an Apple-only 3D product. Limited reuse if Android follows. |
| Three.js with Capacitor | TypeScript rules are easy to review and test. [WebGL 2](https://threejs.org/docs/pages/WebGLRenderer), a [native iOS container](https://capacitorjs.com/docs/ios) and a [haptics plugin](https://capacitorjs.com/docs/apis/haptics) make a bundled offline game feasible. | We would own more of the game loop, asset handling, audio interruption behavior and web-to-native coordination. Choose this if web distribution becomes important. |

No backend, paid game service or remote configuration is needed. Apple signing and distribution requirements apply across the iOS options. Validate a signed device build, touch latency, audio interruptions and haptic quality before committing to a production scene. If the simple vibration available through the engine feels poor, compare a native impact on the same device before adding a plugin.

### Architecture and verification

| Responsibility | Boundary |
| --- | --- |
| Run model | Plain typed data for lanes, group IDs, reservations, counts, clocks and score. One fixed 60 Hz simulation clock. No scene nodes, engine physics contacts, wall clock or platform calls in the rules. |
| Input | Convert screen touches into a crossing, direction and simulation tick. Feed replay commands through the same validation. |
| Traffic director | Read versioned board and arrival data. Own the seeded sequence. Store seed, tuning version and ordered inputs for development replays. |
| Presentation | Interpolate between snapshots. Drive meshes, road paint, UI, sound and haptics from model state and one-time events. Never award points in an animation callback. |
| Phone services | Wrap local storage, active state, safe areas, audio and haptics. Save a new best promptly. Missing or invalid saves fall back to defaults. No network dependency. |

Start with a small number of scripts, one board scene and one vehicle scene with two looks. Use a fixed unit scale and stable iteration order. Limit catch-up work after a frame hitch and never fast-forward a paused run. Keep device-specific assets and exported build output out of gameplay logic. Pin export templates with the engine version. Require repeatable command-line checks for rule changes and device evidence for changes to feel.

**Test fixtures** should cover a van at a one-space gap, simultaneous swipes at a busy crossing, an early north reservation, the last valid catch tick, a blocked middle block, a full approach recovering on its last tick, pause during warning and restart with a finger down. For the same build, seed and commands, compare score, reservations, positions and failure tick under different render schedules. Validate all authored patterns with a feasible command trace at human input spacing. Recheck transitions as well as isolated patterns.

## 8. Smallest build worth judging

Ship to internal testers with one portrait board, two crossings, three feeds, a car and a van, one swipe grammar, safe groups, visible capacity, catch scoring, a short escalating arrival set, one loss rule, instant retry and a saved local best. Include the opening demonstration, minimal pause and settings, offline lifecycle support and one polished release, catch and jam effect each.

Draw the line there. Multiplayer, accounts, leaderboards, monetization, unlocks, missions, more modes, procedural street maps, new districts, emergencies and individual routing wait. If the prototype needs novelty to get a second run, revisit the decision at B.

## 9. Build order after approval

| Step | Smallest useful output | Advance when |
| --- | --- | --- |
| 0 · Paper test | Two paper crossings, five spaces and car tokens. Walk through a short gap, a van that will not fit and a rescue. | A player can describe why they would choose differently with the same convoy. |
| 1 · Device test | Export a portrait board of simple shapes. Test one crossing, both swipe axes, sound, haptics, safe areas and interruption on a real iPhone. | A clean checkout can reproduce the build. Both hands can swipe reliably and resume is safe. |
| 2 · Prove the catch | Add B, reservations, a moving group and three scripted choices. Use plain road markings and short tones. Compare against a one-crossing version with the same input. | Players deliberately create catches, change decisions for long groups and prefer replaying the linked board. Otherwise simplify the cue or change the timing. |
| 3 · Prove a run | Add seeded arrivals, vans, warnings, scoring, restart and saved best. Run scripted and human tests. | The fairness, replay and skill checks below pass. Avoid art production until then. |
| 4 · Finish the block | Build final toy assets, audio, haptics and low-motion feedback. Profile release builds on the device matrix. | Device and readability checks pass, and the finished art preserves the prototype's input accuracy. |

After review, capture the approved pitch and setup in `README.md`, development conventions and test commands in `AGENTS.md`, and the approved decisions in `docs/GAME_DESIGN.md`, `docs/ARCHITECTURE.md`, `docs/TRAFFIC_SIMULATION.md`, `docs/ART_DIRECTION.md` and `docs/ROADMAP.md`. Keep unvalidated tuning values marked as experiments.

## 10. Playtest and acceptance plan

Recruit ten first-time players for an initial directional test, including left-handed players and people who rarely play games. Observe silently for the first minute. Give each player both layouts in counterbalanced order, then offer a free choice. Record local development events and ask what they expected after a miss. Use fresh players after changing the tutorial. Treat small-sample thresholds as design gates, not market forecasts.

| Question | Proposed pass condition |
| --- | --- |
| Is the swipe obvious? | At least 8 of 10 release traffic unaided within 5 seconds of seeing the board. At least 8 of 10 predict the next departing group from a still frame. |
| Is it anticipation? | By run three, at least 7 of 10 deliberately catch a group and explain when to send a short side group versus hold a van. Repeat with sound and haptics off. |
| Is the second crossing worthwhile? | At least 7 of 10 choose the linked board for another run. At least 6 of 10 voluntarily restart twice without prompting during free play. |
| Does skill beat speed? | Across 20 paired seeds, a policy that checks whether the side group fits should beat both a fixed rotation and a fastest-legal-swipe policy by at least 20% in median score at the same input limit. Compare outcomes at 120 seconds or loss, whichever comes first. Confirm improvement with player replays. |
| Is failure legible? | At least 9 of 10 identify the failed street and 8 can suggest a saving move. Review every reported unavoidable loss against its replay. No concealed spawn, overlap, duplicate score or forced deadlock in scripted cases. |
| Can one thumb do it? | Across 50 prompted strokes per hand on compact and large phones, at least 95% select the intended movement in each condition. No grip change needed for either crossing. No accidental double release. |
| Does it feel immediate? | On the oldest proposed supported phone, aim for visible touch response within 50 ms at the 95th percentile, cold board ready within 2 s and accepted retry to moving cars within 250 ms. Measure touch with high-speed video. |
| Does it hold up? | In a 15-minute release-build stress run on compact, standard and large iPhones, target 60 fps with at least 95% of frame intervals below 18 ms. Record energy and thermal behavior, investigate sustained slowdown and verify no simulation work in background. |
| Is it self-contained? | In airplane mode, cold launch, play, lose, retry, suspend at a warning, resume and relaunch. Best survives, no background time elapses and no stale gesture fires. Verify mute, haptics disabled, safe areas and reduced motion. |

**Decision for review.** Approve a prototype of the two-crossing Green Wave with Godot as the first engine to test. The crucial result is whether players learn to see a gap, use it on purpose and want another chance when they miss.
