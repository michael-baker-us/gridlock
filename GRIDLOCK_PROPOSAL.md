# Gridlock
## Game design and development proposal

**Original proposal · 17 December 2026**

Current rules, status and run instructions are indexed in the [README](README.md).

> Draw a string of greens across a tiny seaside town. Watch the first car pull away, hear the next light click just in time, and see the whole queue slip through the market square. Now the ferry has unloaded on the other side of town.

**The bet** is that players will enjoy spotting a gap *several seconds in the future* and sending a convoy through it. The best decision might be letting a crowded road wait while you clear its exit. The payoff is watching the cars prove you right.

**Recommendation** — Start with one hand-built board, five automatic lights, a tap and a drag. Build a short, replayable Endless run. Test whether players deliberately set up a second wave and want another try. Spend the next development budget on what that test reveals.

**Review scope** — The intended experience, first experiment, project boundaries and technical direction are up for approval. All timings, dimensions, budgets and playtest thresholds below are starting hypotheses. No playtests or performance measurements have taken place.

[Design choices](#1-design-choices) · [First run](#2-the-first-run) · [Rules](#3-playing-the-board) · [Scoring and pacing](#4-scoring-pressure-and-replay) · [Scope](#5-what-to-build) · [Art and sound](#6-art-and-sound) · [Technology](#7-technology-decisions) · [Architecture](#8-project-architecture) · [Traffic](#9-traffic-simulation) · [Generation](#10-controlled-variation) · [Quality](#11-performance-and-verification) · [Roadmap](#12-implementation-roadmap) · [Review](#13-review-and-handoff)

## 1. Design choices

Traffic already supplies anticipation, little characters and visible consequences. Its biggest design weakness is divided attention. Every additional manual light is another chore, and an optimally timed junction can look broken when its exit is full. Give routine service to the town. Give the player the exceptions, make downstream storage visible, and keep the entire cause and effect on screen.

| Candidate loop | Decision and payoff | Main risk | Verdict |
| --- | --- | --- | --- |
| Tap individual lights | Switch now or let one more car through. A queue visibly starts moving. | Repeated scanning and a speed advantage for frantic input. | Teach first and retain as a precise rescue. Use as the comparison build. |
| Draw a Green Wave | Choose a direction, distance and moment. Catch the same pack at successive lights. | Feels like an automatic win if the route always clears. | **Core loop.** Competing routes share a square. Waves promise time, never space. |
| Spend tokens on diversions and lane reversals | Predict demand, commit scarce capacity, watch a district reroute. | Route editing, regret over hidden destinations and saving tokens for later. | Revisit in a puzzle prototype only if route choice becomes the attraction. |
| Hit a beat to extend a combo | Match a release to arrival. The city plays a phrase. | Players chase timing prompts instead of reading the roads. | Use music to acknowledge actual flow. No rhythm requirement. |

The distinctive feature is the delay between drawing a wave and finding out whether it worked. Keep a visible trace of the promise on the street. A player should be able to point to where a convoy will meet the next green, change something elsewhere, then look back for the payoff.

**Repeat every few seconds**

1. Read brake lights, available road beyond the next signal, and the next arriving pack.
2. Choose to wait, rescue a side street, flush the far end, or launch a wave.
3. Follow the moving ribbon. Did the pack catch the green? Which road took the delay?
4. Collect arrivals, relieve the queue closest to overflowing and set up the next opening.

Quiet intervals do useful work. Leave room to enjoy a successful move. If a player must touch every light every cycle, reduce the number of simultaneous demands before adding more controls.

## 2. The first run

### Bellweather Quay

Two one-way avenues cross at Market. Each of the four outer signals also serves a short local street. All six routes have a distinct entrance and destination. The waterfront, pier clock and striped market awnings provide fixed landmarks.

```text
                             Pier
                               ↑
    Bakery ────────────────── [N] ───────────────────→ Park
                  Hotel        ↑        Depot
                    ↑          ↑          ↑
                    │          │          │
    Ferry ════════ [W] ══════ [M] ══════ [E] ═══════→ Station
                    ↑          ↑          ↑
                    │          │          │
                   Mill        ↑        Docks
    School ────────────────── [S] ───────────────────→ Beach
                               ↑
                            Orchard
```

The diagram is schematic. Mill to Hotel runs through W. Docks to Depot runs through E. Both begin and end between the horizontal roads. Only bracketed positions are crossings. The west–east and south–north avenues each have three signals. The other four streets take one green to get home. The letters are development labels.

**Opening sequence** — Begin in the town, with vehicles already queued and the clock waiting for input. The first prompt, “Tap the light to let the ferry cars out,” points at W. A few cars move and brake at Market. Show a short dotted stroke from M to E with “Drag along the road to catch the next green.” Fade it on first success. Allow free play immediately, including a full W–M–E wave. Skip the prompts on retry. Start audio with the first interaction. Keep the first arrivals forgiving enough for players who ignore both prompts.

**Opening fixture** — Start with four ferry cars, W ready to switch from local service and a small northbound group due at Market. Set Market to begin its northbound green around second three, before the first ferry car reaches it. Let E favor local traffic when that pack would arrive. An ordinary tap at W should produce a visible stop, while a correctly timed wave can prevent it. Tune against the actual acceleration curve. Once running, the normal signal rules apply to all three lights.

### A choice worth replaying

In a test position at 110 seconds a ferry has dropped six cars at W. The block from Market to E is packed. Five orchard cars approach S. The short crossing at E has nearly emptied.

| Move | What the player sees | Consequence |
| --- | --- | --- |
| Sweep W through E immediately | Green at W, then Market. A striped marker appears beyond Market. | The convoy runs out of road. E opens last, wasting some of Market's window. |
| Tap E first, then sweep from W as gaps open | The E queue peels away. An empty strip grows back toward Market. | The ferry pack can travel through the square without braking. Orchard has waited longer. |
| Send Orchard through Market first | A vertical chain plays while E drains on its normal cycle. | Easier on Orchard, dangerous if the ferry entrance is already flashing. |

Use this as a **reproducible test position** with authored initial phases, queues and arrivals. Verify the outcomes in the simulation before relying on it for teaching. A full downstream block must be obvious even with the sound off and all development overlays hidden.

## 3. Playing the board

### Two gestures

| Intent | Pointer or touch | Keyboard equivalent | Feedback |
| --- | --- | --- | --- |
| Serve a waiting street | Tap one signal to request the other axis next. | Arrow keys move focus between nearby lights. Enter requests the switch. | The requested arrow lifts immediately. A short dial shows clearance. |
| Send a Green Wave | Press a signal and drag with traffic through one or two more lights. Release to commit. | Space anchors a signal, arrows extend an allowed path, Space confirms. Escape cancels. | Preview connected arrows and traveling marks, then watch each mark become a green. |
| Pause or retry | Pause button, then resume or restart. One prominent retry after loss. | Escape pauses when idle. R retries from results. | Freeze on the actual board. Preserve the failed street in view. |

Use generous screen-space hit regions, at least 44 CSS pixels where supported. Snap to the avenue once the drag clears a small dead zone. Interpolate skipped signals on fast strokes. A short tap must end on the original target. A reversed, disconnected, canceled or off-board drag spends nothing and never becomes a tap. Permit releasing back at the anchor to cancel a drag. Keep the preview visible above a finger. No hover, multi-touch chord, camera movement or precision tracing required.

### The Green Wave contract

- **Left alone**, a signal serves one axis at a time. Start with four seconds of green, then switch if cross traffic is waiting. Hold an idle green until needed. Stagger starting phases. Automatic service can handle the opening and will eventually struggle with uneven packs.
- **A tap** requests an early switch at the next safe moment. Guarantee at least two seconds of green before switching again. Allow one pending request per light. Repeated taps on a pending light just highlight the request. An empty green is a possible mistake.
- **A wave** reserves a three-second green at each selected signal. Offset the start of each window by the free-running travel time between stop lines. For equally spaced blocks and a clear start, windows could be 1–4, 4–7 and 7–10 seconds after release. The actual first start slides later to respect safety. Show the scheduled timing before commitment.
- **One wave at a time** keeps the board legible and forces a choice between the avenues. A two-light wave frees the gesture sooner. Taps still work on unaffected lights. Release each light back to automatic control when its window ends. Mark the remaining commitment on the road, with no inventory or recharge meter.
- **The promise has limits.** A wave can extend an existing green or call a new one. It never teleports cars, reserves empty asphalt, shortens clearance or adapts to a slow pack. Preview a barred exit wherever the next block is currently full. Let the player judge whether space will open in time.
- **Prevent permanent monopolies.** After a wave passes, a waiting cross street gets a minimum turn before another override at that light. Show its raised arrow. Honor pending taps and this owed turn when computing eligibility. Reject overlapping requests visibly. Never silently queue a second wave.

**Timing example** — A car already at cruise enters W at 1.1 seconds, reaches M at 4.1 and E at 7.1. Three little clicks land under its wheels. A car that stops for two seconds behind it might miss E. That separation gives the player a reason to prepare the road and choose a shorter stroke next time.

**Watch for a dominant move.** If long sweeps always win, vary the competing arrival time and reduce the window slightly. If players wait passively for a lock to clear, test allowing a new stroke once the previous wave reaches its last light, with occupied lights still protected. If drawing feels awkward, test selecting the two endpoints. Change one rule per comparison.

## 4. Scoring, pressure and replay

### Reward what actually happened

Each vehicle reaching its exit earns **10 points**. Each consecutive pair of signals crossed without a stop in between earns that vehicle **2 additional points** at delivery. A clean three-light trip earns 14, a trip with one clean link earns 12, and a local delivery earns 10. A stop means speed below 10% of cruise for at least 0.3 seconds between successive stop-line entries. Waiting before the first light is free of combo penalties.

A successful second crossing immediately sounds a rising note and leaves a small paired mark. The third resolves the phrase. Award clean links equally for a tap, a wave or wise inaction. Pay only once on exit. Show total score and a temporary chain mark during play, then deliveries, clean links and best score at the end. Keep mean and worst waits for development. No global multiplier to lose when the player rescues a side street.

**Example** — Three clean avenue trips and two local deliveries earn 62. Leaving the side street to overflow for one more perfect trip risks the whole run. Track the share of points from avenue traffic during tests. Reduce the bonus if sacrificing local service becomes optimal.

### One visible way to lose

Every entrance has a painted limit eight car spaces back from its first signal. Count all trips on that approach yet to cross its first stop line, including arrivals waiting for room at the edge. Show those extra cars as a stack of ticket shapes at the entrance. The edge of the world must never hide a queue.

- At six vehicles, hatch the final two spaces and raise a small flag. At eight, a ring around that entrance begins filling. Each entrance has its own ring.
- At or above eight, add one second of danger per simulation second. Below eight, drain two seconds per second to zero. The ring visibly unwinds. Clearing one car buys real time without resetting an entire crisis.
- At 10 of 15 seconds, pulse the flag and show the seconds left. If several entrances are critical, emphasize the fullest ring while retaining every local warning.
- At 15 seconds, freeze, highlight the approach and explain the loss in plain language, e.g. “Ferry Road stayed full too long. The block past Market was full.” Use the second sentence only when the recorded blockage supports it. Retry the same seed in one action.

Resolve movement and arrivals before evaluating rings each tick. A rescue that brings the count below eight on the last tick counts. Break simultaneous losses by stable entrance order and highlight all that filled. A single stopped car, a missed combo, and a frame stall cannot end a run on their own.

### Pacing Endless

| Elapsed play | Demand plan | Player lesson |
| --- | --- | --- |
| 0–30 s | One ferry pack, a few locals, then the orchard. No entrance can reach eight in the teaching interval. | See a tap work and try a wave. |
| 30–90 s | Alternate packs of 3–5. Leave space between surges. | Read travel time and recognize a clean run. |
| 90–180 s | Overlap the avenues, add a short lull after each pair of bursts. | Choose who waits and clear the exit first. |
| 180 s onward | Repeat roughly 30-second rounds with a warning, a crest and a recovery. Increase one variable at a time. | Trade short rescues against a long chain. |

Target a first loss around 3–6 minutes once the tutorial is understood. Calibrate demand against measured discharge rates. Begin around half of sustainable capacity at the busiest intersection and move toward saturation. Increase burst overlap, then pack size, then baseline traffic. Keep acceleration, clearance and warning rules stable. Telegraph ferry arrivals with a docking animation and countable vehicle silhouettes about five seconds early. Avoid sudden random closures.

For long runs, cap individual bursts and shorten lulls gradually. Aim for challenging but recoverable cycles at the cap. An expert who stabilizes the town earns a long run. If stable runs become automatic, test alternating demand patterns before raising the ceiling. Record time spent in warning, longest recovery, and losses per entrance. A sharp loss spike at a particular burst suggests a scheduling problem.

**Progression choice** — Keep the camera and road geometry fixed during a run. The town evolves through traffic and dock activity. Expanding the map shrinks hit targets and hides consequences. Separate boards later can teach a different problem each. Shared seeds and a same-seed retry give players a reason to improve their decisions before any unlock system exists.

## 5. What to build

| Stage | Include | What it proves |
| --- | --- | --- |
| First playable slice | One authored board, one repeatable demand script with an escalating tail, uniform cars, two gestures, automatic signals, chains, warnings, loss, pause, instant retry. Simple 3D blocks, real brake lights, one audible phrase. | A player can predict a wave, recover a jam and want to repeat the run. |
| Browser MVP | Keep that board and Endless. Add tested seeded demand, same/new seed, one finished art set, sound and motion controls, local bests, responsive input, browser checks and a static build. | The decision stays interesting across runs and survives real device constraints. |
| First expansion experiment | Choose **one** new challenge from evidence. A long delivery van tests spacing. A second authored district tests transfer of skill. | The new feature creates a decision players can explain. |

**Mode order** — Endless gives the cleanest test of sustained interest. A timed Rush Hour is the fallback if the first two minutes consistently beat the late game. Daily Challenge is cheap only after seeds and rules are stable. Puzzle needs crafted constraints and reliable resets. Campaign needs varied districts. Sandbox needs editing tools and serves a different audience. Defer all five.

**Explicit non-goals for the MVP** — No road construction, lane painting, two-way traffic, turning decisions, free camera, live road generation, driver temperaments, collisions as entertainment, vehicle collection, upgrades, economy, account system, online leaderboard, app packaging or second environment. No requirement to use every technology discussed below.

**Other ideas and their costs**

- Try a predictable train gate later if players enjoy preparing for a known interruption. A drawbridge tests much the same skill. Pick one.
- Test emergency priority only after players can read ordinary pressure. A rescue should reward a clear path, with no surprise instant loss.
- Buses or trucks can change queue length and acceleration visibly. Taxis and sports cars can start as visual variants. Hidden aggressive driving, filtering motorcycles and weather-dependent grip weaken the player's timing model.
- Pedestrians, merges, reversible roads and closures change who can occupy an intersection. Introduce them separately on purpose-built boards, each with a visible rule. Keep weather cosmetic until it earns a decision.

## 6. Art and sound

### A painted harbor town

Make Bellweather Quay look like a wooden travel toy on a cutaway base. Use rounded vehicle roofs, thick enamel signal paddles, cream road paint and a scalloped water edge. Faded turquoise water and apricot storefronts frame dark slate streets. Reserve bright mint chevrons for open movement, black-and-cream bars for a blocked exit and vermilion pennants for danger. Match each color with a distinct shape.

- **Camera.** Fixed orthographic view, around 62° above the ground and 12° off the street grid to show side walls without disguising the two axes. Fit the board with margins for the HUD and touch. No scrolling or rotation. Test a steeper angle first if near-side roofs overlap a lane.
- **Composition.** Give the central square empty pavement. Place taller props at the back and keep foreground buildings below sight lines. Group rooftops into quiet masses. A clock tower, a ferry ramp and a fruit shed distinguish the exits and entrances. The ferry ramp lowering is a forecast. Small ripples, laundry and gull shadows belong outside the road bed.
- **Vehicles.** Start with one footprint. Use a dark wraparound window, pale roof, paired rear lamps and a contrasting front bumper so heading reads at thumbnail size. Vary paint within a muted family. Later give longer vehicles longer bodies and obvious axles. Reserve turn indicators for actual turns.
- **Light.** One warm directional light and broad cool fill. Contact patches ground moving cars. Favor baked or vertex shading for buildings. Trial one small soft shadow map only if it improves depth at target cost. Avoid glare, night effects and heavy post-processing.
- **Motion.** Physical positions come from the simulation. Add a tiny body dip on braking and a quick paddle flip on service. Animate a disappointed horn with a single roof wobble, sparingly. Confetti belongs at the receiving curb after a clean chain. Never hide a queue. Reduced motion removes rocking, particles and pulsing while preserving static warnings and timing marks.

### Information in order of importance

| Player question | Answer on the board | Sound |
| --- | --- | --- |
| Where am I about to lose? | Hatched curb, rising flag, filling ring, final countdown. | One low double knock on entering the final warning. |
| Why did they stop on green? | Brake lights lead to a barred marker on the full receiving lane. Keep the green visible. | Brief muted clack on the first denied entry, rate limited. |
| What did I ask for? | Raised paddle and hollow timing marks, solid chevrons when open. | Dry switch click on acceptance, soft tick at each activation. |
| Did the convoy make it? | Paired marks follow the lead roof, then a small flourish at the exit. | Plucked notes rise through the same chord, then resolve. |

**Interface** — Put score and the transient chain in one corner, pause in the other. Keep rings in the world. Pause offers sound, reduced motion, resume and restart. On loss, retain the scene, show the cause and best score, focus Retry. Offer a new seed as a quieter secondary action in the MVP. Use semantic HTML controls, visible keyboard focus and text for the loss reason. Avoid relying on sound or color alone.

**Mix** — Use a brushed beat, pizzicato bass and marimba over quiet waves and tires. Add a percussion stem during sustained pressure and drop it as the ring drains. Group arrivals within about 150 ms into one chord. Limit horns to one every eight seconds across town, omit them in the slice, and let warning sounds duck the music. Never delay a signal for the beat. Start or resume Web Audio on a [user gesture](https://developer.mozilla.org/en-US/docs/Web/API/Web_Audio_API/Best_practices). Silent play must work from the first frame.

**Assets** — Model the signature paddles, ferry, road markings and cars from simple shapes first. [Kenney’s Car Kit](https://kenney.nl/assets/car-kit) is a CC0 candidate for proportion studies or adapted background traffic. Check the specific archive and its included license before import. Track creator, source URL, version, license, attribution, edits and included files per asset, including fonts and sound. Retain notices with the shipped materials. Prefer self-made tones, a system font and a small coherent palette to mixing unrelated packs.

## 7. Technology decisions

| Option | Fit for this game | Decision |
| --- | --- | --- |
| TypeScript and Three.js | Direct control over the orthographic scene, picking and repeated meshes. Team supplies loop, input, tools and audio. [WebGLRenderer requires WebGL 2](https://threejs.org/docs/pages/WebGLRenderer.html). | **Choose for the browser MVP.** The simulation and a handful of view systems fit a small codebase. Detect support before starting a run. |
| [Babylon.js](https://www.babylonjs.com/specifications/) | Built-in animation, audio, GUI and inspection facilities offer more engine services. | Strong alternative if scene tooling takes more time than gameplay. Limited benefit for one fixed board and HTML controls. |
| [Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) | Excellent visual authoring and a credible desktop-first path. Web export uses WebAssembly and WebGL 2. Single-thread export simplifies hosting. | Reconsider if native storefronts become the first target, or designer-authored scenes dominate. Higher cost to retain the proposed TypeScript workflow. |
| [Phaser](https://phaser.io/oss/docs/phaser/getting-started/what-is-phaser) | A good web-first 2D framework. Pre-rendered sprites could make an attractive fixed board. | Choose if playtests favor flat graphic traffic over miniature 3D. The chosen look benefits from real depth and shared 3D geometry. |

Use strict TypeScript, Vite, Vitest, plain HTML/CSS, Pointer Events and Web Audio. Keep Three.js as the initial runtime dependency. Pin compatible versions and commit a lockfile when implementation begins. No physics engine, UI framework, entity framework, worker, backend or general-purpose editor until a measured need appears.

**Hosting** — Type-check, run tests and build the static bundle in CI. Preview the production output at its real subpath. Use the [Vite Pages guide](https://vite.dev/guide/static-deploy.html#github-pages) to set the base to `/gridlock/` for a project site of that name, or `/` for a root domain. Resolve assets through the configured base, including audio. Publish the build artifact from a protected release workflow after approval. [GitHub Pages](https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages) supports public repositories on GitHub Free. Check eligibility for private hosting before choosing it. Keep repository visibility unchanged. Retain the previous build for rollback.

**Portability** — Keep inputs as actions. A directional pad can focus a light and two buttons can request or trace. Test thumb reach, safe areas and landscape touch early. If desktop distribution earns priority, evaluate [Electron](https://www.electronjs.org/docs/latest/) with a local bundle and isolated renderer. It brings Chromium consistency and distribution overhead. For Steam Deck, validate controller-only navigation, suspend/resume, legibility at 1280 × 800, heat and frame pacing on hardware before claiming support. Desktop packaging and storefront integration are separate decisions.

## 8. Project architecture

### Proposed tree after approval

```text
README.md                     project entry point, status, quick start
AGENTS.md                     durable working agreements
docs/                         design, architecture, simulation, art, roadmap
src/
  main.ts                     compose dependencies and start the app
  sim/                        graph, routes, vehicle motion, signals, occupancy
  game/                       run state, wave scheduling, demand, scoring, loss
  boards/                     board data, seeded schedules, validation
  input/                      pointer and keyboard to commands
  view/                       Three.js scene, camera, picking, interpolation
  audio/                      event sounds and mix
  ui/                         HTML controls and results
  storage/                    versioned local settings and records
  dev/                        overlays and replay inspection, development only
tests/                        fixtures, replay and cross-system tests
public/assets/                approved runtime files and notices
.github/workflows/            checks and eventual Pages release
```

Create directories when a feature needs them. Keep small unit tests next to the logic they exercise.

### Ownership and data flow

1. A board defines geometry and valid trips. A run combines board version, rules version, seed and a timed demand list. The game owns the clock, player requests, difficulty, score and danger rings.
2. Input maps screen coordinates to stable light IDs. Preview and commit call the same scheduling function. Only a committed command reaches the next simulation tick. Revalidate at release because the board keeps moving during a drag.
3. The simulation owns vehicles, lane order, signal safety, crossings and actual movement. It accepts scheduled requests and emits plain facts such as entered crossing, denied by downstream lane, stopped and delivered. It has no browser, audio, storage or Three.js imports.
4. Rules consume those facts once. Rendering reads previous and current poses plus the latest indicators. Sound consumes one-shot events. The HUD reads changed values. No view callback changes score, phase or routing.
5. Keep the simulation mutable inside one process. Export narrow read-only views. Store two pose buffers to avoid deep-copying the town per frame. A small function call and a per-tick event list are enough.

**Time and replay** — Start at 30 fixed ticks per second and interpolate visual motion on animation frames. Stamp actions with tick and sequence. Use stable numeric iteration order, a specified seeded random generator and independent streams for layout, arrivals and decoration. Store durations as ticks and distances in small integer units with explicit rounding. Keep trigonometry in the renderer. Test identical outcomes on the same rules version before promising cross-browser replay.

Cap catch-up at five ticks per frame. Discard excess elapsed wall time under overload and log the discrepancy in development. Pause on lost visibility or a long interruption, reset elapsed time and require resume. Never let background time fill a danger ring. Cancel an incomplete drag on pause, resize or lost pointer capture.

**Save data** — Version a small, namespaced [localStorage](https://developer.mozilla.org/en-US/docs/Web/API/Window/localStorage) record for sound, motion, tutorial state and bests grouped by board and rules version. Preserve the seed with each best. Validate on load, recover from corrupt or unavailable storage in memory, and write only on changes or run end. Make a failed save visible without interrupting play. No live-run persistence or network tracking in the MVP.

## 9. Traffic simulation

### Model the space a player can see

| Record | Authoritative data |
| --- | --- |
| Board | ID, revision, junctions, directed lanes, legal connectors, entrances, exits, landmark and warning positions. |
| Lane | Start and end nodes, length, centerline samples, stop line, ordered vehicle IDs and reserved entry space. One direction, no passing. |
| Connector | Incoming and outgoing lanes, crossing distance, phase group and conflict area. One shared conflict area per crossing in this board. |
| Signal | Current axis, earliest switch tick, clearance end, owed service and any committed window. |
| Trip | Stable ID, arrival tick, entrance, destination and ordered lane/connector IDs. Trips wait in first-in-first-out order at the entrance. |
| Car | Trip and route index, front position along path, speed, length, stop duration, clean links, crossing state and any reservation. |
| Run | Tick, seed and generator state, demand cursor, command order, active wave, danger per entrance, score and end reason. |

**Routing** — Six one-way routes have exactly one legal path apiece. Validate and store each once. Destinations are fixed at arrival. If a later board offers choices, precompute shortest free-flow travel times on a directed lane graph with connector costs using Dijkstra and stable ID tie breaks. Choose at spawn. Reroute only on an explicit closure at a legal decision point. Continuous replanning would hide the consequences of a release.

**Scale** — Try one stopped car plus its gap as one space. Put neighboring avenue stop lines nine spaces apart and set cruise to three spaces per second, giving a three-second offset. Allow eight spaces for every approach before the first light. Reserve room for the crossing separately when computing usable internal storage. Keep the two short vertical streets clear of the horizontal locals by ending them in courtyards or curving the approaches out toward the shoreline. Validate the actual fit on the smallest screen before detailing the town.

### One tick, in order

1. Apply commands in sequence, advance due signal transitions and add scheduled arrivals to the entrance queues. Spawn only when the whole car and gap fit. A blocked arrival stays visible in the count.
2. Read lane heads and receiving space from a consistent start-of-movement snapshot. A car near a red light, occupied crossing or full receiving lane sees a stationary obstacle at the stop line.
3. Grant entry only on an open movement with a free conflict area and enough unclaimed room beyond it for the whole vehicle and gap. Claim both resources together. Stable connector order resolves ties. Never hold a crossing while waiting for downstream space.
4. Advance cars front to back using a bounded acceleration toward cruise and a braking speed derived from free distance. Use the lower of cruise and the speed that can stop in the available gap. Clamp the final step to the leader's rear minus the safety gap, or the closed line, even if braking began late. Apply the same constraint across lane boundaries. Count hard clamps in development.
5. Transfer cars across connectors, consuming the reserved space exactly once. Retain the conflict claim until the rear clears. Release cars at their destination exactly once. Record movement and stop events in stable order.
6. Apply clean links, deliveries and pressure. Resolve loss, then expose the new poses and events. Account for every scheduled arrival as waiting, driving or delivered.

**Crossing simplification** — Start with one car in a crossing at a time. Use a short fixed traversal profile once admitted, with enough reserved space to guarantee rear clearance within one second for the single car type. Match the cruise crossing duration to the geometric path length at speed. A stopped car can launch more slowly. Test both extremes. If even an empty road looks like cars taking turns at a tollbooth, allow following traffic on the same connector with normal spacing before adding lane types.

**Safe switches** — Close admissions, show a one-second change interval and let admitted cars finish. Only open the conflicting direction once the crossing is clear. Model the phase as a time interval including its start and excluding its end. A car entering just before the end can finish under clearance. If the assumed traversal bound is ever exceeded, safety wins. Flag the seed and tick as a defect, and visibly defer any affected green.

**Scheduling a wave** — For each light find its earliest legal start on the desired axis, accounting for current service, pending requests, owed turns and clearance. Subtract that light's travel offset. The largest result, bounded below by the current tick, sets the earliest common launch. Keep serving traffic before each window only if the full minimum phase and clearance still fit. Otherwise hold the compatible phase or finish the current opposing turn until clearance is due. Preview the actual windows. Verify the entire plan before committing any part. Return to the normal cycle after each window, using time already spent green toward its minimum.

**Why the jam travels backward** — If the last car beyond Market leaves less than a car and gap, Market cannot admit the next one. That queue reaches W, which in turn stops admitting the ferry. The entrance ring rises. E can release the downstream car and reverse the sequence. No special congestion script is required. The directed straight routes have no cycle of lanes waiting on each other. Later layouts with loops need extra deadlock tests.

## 10. Controlled variation

**Generate traffic first.** A fixed street plan lets players learn that Market to Station takes a certain amount of time. Randomizing geometry and demand together would make a bad run hard to diagnose.

1. Hand-author short patterns such as ferry release, orchard convoy, local trickle and recovery. Give each a count range, headway range, eligible entrances, earliest round and warning lead.
2. Use the run seed to select compatible patterns and vary arrival ticks within bounds. Keep individual pack spacing readable. Draw demand independently of player actions. Retry reconstructs the same schedule.
3. Estimate actual capacity from saturated tests, including clearance and acceleration. For every rolling interval, compare traffic sharing each light with its available service and the empty spaces upstream. Permit temporary excess only with storage and a subsequent gap to drain it.
4. Screen a fixed seed corpus offline. Compare automatic cycling, indiscriminate longest waves, simple longest-queue taps and a policy that clears exits before releasing packs. Investigate openings that overwhelm all policies, runs where doing nothing dominates and large difficulty swings. A policy failure merits review. It cannot prove impossibility.
5. Ship a curated list of passing seeds first. Keep the authored script as fallback. Save the seed, board and rules revision with failure reports.

**Later street generation** — Begin with authored arrangements of two intersecting corridors and compatible local street sockets. Select a template, mirror it with direction and signage intact, then vary block lengths within readable travel times. Validate connected destinations, nonoverlapping crossings, legal phases, storage, minimum hit spacing, camera bounds, at least two competing waves and an escape route for every queue. Reject cyclic dependencies in the first generator. Test bursts and recoveries headlessly, then inspect surviving layouts by eye. Bound retries and fall back to an approved board. Generate scenery from a separate seed outside road and signal exclusion zones.

## 11. Performance and verification

### Starting budgets

Measure on a named integrated-graphics laptop and a midrange phone selected before the browser milestone. Record device, browser, resolution and thermal conditions with results. Treat these as targets for the busiest valid seed, including its warning effects.

| Measure | Proposed target | First response to a miss |
| --- | --- | --- |
| Desktop frame pacing at 1280 × 800 | 60 fps, 95th percentile frame interval ≤ 18 ms | Inspect draw calls, shadows and pixel ratio. |
| Mobile landscape frame pacing | Sustained 30 fps, 95th percentile ≤ 35 ms over 10 minutes | Reduce render scale and decorative motion, keep all signals visible. |
| Simulation | 95th percentile under 2 ms per tick on reference laptop | Look for repeated lane scans, path searches and allocations. |
| Input | Visible acknowledgment within 100 ms at the 95th percentile | Check hit testing and scheduling separately from safe green time. |
| Retry and memory | Restart in under one second after load. No upward trend in retained vehicles, meshes, audio nodes or listeners across 20 retries. | Inspect ownership, dispose resources and reuse the static board. |

Use lane-local leaders and tails for approximately linear work per tick. Build the board once. Share geometry and materials, batch stationary props and use [Three.js InstancedMesh](https://threejs.org/docs/pages/InstancedMesh.html) for repeated bodies and lamps when draw calls warrant it. Update only moving transforms and changed indicators. Use simple projected hit areas for five lights. Keep DOM updates event-driven. Profile on actual devices before adding pooling or moving the simulation to a worker.

### Evidence to collect

- **Unit tests in Vitest** cover exact green boundaries, safe braking at a red, minimum turns, delayed launches, invalid drags, hidden-tab pause, ring fill and decay, last-tick rescue, and single payment of a 14-point trip.
- **Scenario tests** recreate the full Market block, competing waves, an entrance with no spawn space, simultaneous arrivals and an empty board. Assert that filling E blocks Market and draining E restores flow. With arrivals stopped and ordinary service enabled, every legal fixture must empty.
- **Invariants every test tick** include nonnegative gaps, monotonic lane order, one owner per car, exclusive conflict claims, no entry on red or without downstream space, and conservation of trips. Save the first divergent tick.
- **Replay tests** feed identical commands at fixed ticks while rendering at simulated 30, 60 and 120 fps. Compare ordered state hashes at checkpoints and the result. Repeat a short fixture in target browsers. A replay records rules revision, board, seed and committed commands, excluding pointer samples.
- **Browser checks** cover Chromium, Firefox and Safari desktop, iOS Safari and Android Chrome in landscape. Test blocked storage, muted audio, keyboard-only input, canceled touches, high pixel density, resize, backgrounding, unavailable WebGL 2 and a production subpath load.
- **Development tools** start with pause, step one tick and reset fixture. Add lane occupancy, IDs, reserved space, crossing owner, predicted windows, arrival times, dropped ticks and frame timings as toggles. A local event log answers why a green did not move. Exclude these tools from the release UI.

### The playtest that decides the project

Recruit six fresh players for a first directional test. Alternate which version they see first. Give each the same opening in a tap-only build and in a build with waves, using equal time and the same tap instruction. Only the wave build shows the drag prompt. Then offer a fresh traffic pattern and the option to stop. Keep scoring identical and compare matched intervals rather than total score across runs of different lengths.

Observe the first unprompted wave, changes of plan after seeing a blocked exit, time in danger, actions per minute, deliveries, clean links, erroneous inputs and voluntary retries. Ask “What did you expect those cars to do?”, “What caused the last backup?” and “What would you try next?” Avoid coaching a downstream solution. Collect notes locally with consent.

| Observation | Decision |
| --- | --- |
| At least 4 of 6 intentionally set up a second wave, 4 prefer the wave version and 4 voluntarily retry. At least 5 explain their loss or the provided loss replay. | Proceed if the successful strategy also varies with the traffic. Treat this as a small qualitative gate. |
| Players notice the score but cannot follow the same pack. | Quiet the effects, strengthen the road trace and retest with score hidden. |
| Repeating the longest swipe matches careful play. | Adjust timing conflicts and short-wave opportunities. Rerun the same seeds before adding content. |
| Taps feel better or the lock produces dead time. | Test endpoint selection and shorter commitments separately. If preference persists, make taps primary and award chains for manual coordination. |
| Players understand the game but rarely retry. | Prototype a 90-second score attack using this board. Revisit the mode before investing in generation or final art. |

## 12. Implementation roadmap

Work in playable increments. Each milestone ends with a version that can be replayed, a test report and a decision about the next investment. Dependencies below refer to outcomes. Do not start production art or a second board to fill time while the core decision is unresolved.

### M1 · A playable evening at the quay

**Objective** — Determine whether preparing and releasing a convoy is enjoyable enough to sustain repeated play.

**Depends on** — Approval to begin the slice. No final assets, hosting account or generation system required.

**Build in this order**

1. Set up the minimal TypeScript build and test runner. Describe Bellweather Quay as data. Move cars through one intersection with automatic service, a working tap and a visible brake response. Test stopping, crossing clearance and exit.
2. Connect the five signals. Load the authored jam fixture. Add downstream reservation, projected input targets, snap and timing preview. Make M–E and W–M–E work, then test the competing south–north route.
3. Add the opening, repeatable demand ramp, score, chain notes, warning rings, pause, loss explanation and same-seed retry. Add one development switch to disable waves and one to replay the jam.
4. Tune the opening against automatic, tap-only and wave play. Run the six-player comparison in section 11 before deciding whether to proceed.

**Deliver** — A locally playable browser build using simple original geometry, one authored run, the diagnostic jam, a tap-only comparison, tests and observation notes.

**Acceptance** — A new player can experience a recoverable jam, a clean three-light chain, eventual loss and retry without developer intervention. The fixture shows a measurable benefit from clearing E first over the immediate full sweep, such as more clean ferry deliveries in the next 15 seconds. A repeated run with the same commands ends identically. Unlock M2 only when the playtest gate passes or a revised core loop passes a new comparison.

**Tests** — Exercise both input paths, the traffic invariants, two wave lengths, a rejected crossing, a final-tick save, pause/resume and ten consecutive retries. Compare results at different frame rates. Verify the onboarding pack reaches a red Market before the intended second gesture.

**Playtest focus** — Look for prediction, relief, voluntary retry and an accurate explanation of failure. If the game is tedious, change the interaction before extending the simulation.

### M2 · A fair, replayable Endless run

**Objective** — Keep the learned board interesting as the order and intensity of demand change.

**Depends on** — M1 evidence for the chosen controls and a stable movement model.

**Tasks** — Measure service rates, author demand patterns, implement seeded schedules, tune pressure and recovery, add same/new seed results, replay logs and a development inspector. Persist bests by rules revision. Keep the original fixture available.

**Deliver** — A playable seeded build, a curated set of at least 12 launch seeds, a reproducible balance report and regression fixtures for extreme cases.

**Acceptance** — Every launch seed protects the first 30 seconds, has a demonstrated recovery from its first major surge and offers a plausible decision at each early warning. A player can retry the exact pattern or choose another. Flag any seed where one repeated swipe dominates the calibrated comparison over the opening three minutes. Remove or revise outliers.

**Tests** — Run at least 100 candidate seeds for ten simulated minutes or until loss under each comparison policy. Check conservation, repeat hashes, pressure, starvation and lane-drain tests. Review the easiest and hardest cases manually. Test invalid storage and changed rules versions.

**Playtest focus** — Have returning players retry a loss and then play an unfamiliar seed. Look for a specific changed decision that improves the retry and transfers to the new pattern. Compare first-loss times with the 3–6 minute target. Investigate unexplained failures even if the median is on target.

### M3 · A readable, finished miniature

**Objective** — Make a moving town that remains easy to read in its busiest moment.

**Depends on** — M2's representative peak traffic, stable board geometry and known warning priorities.

**Tasks** — Finish one environment, vehicle family, signal paddles, dock forecast and animation pass. Mix the reactive score and effects. Add sound controls, reduced motion, responsive touch layout, keyboard focus and local preferences. Tune hit regions and camera fit before placing scenery.

**Deliver** — One finished district, asset register and notices, saved preferences, and comparison captures of the same peak moment with and without scenery.

**Acceptance** — All signal targets remain distinct at the minimum supported viewport. Players can follow the launch, recognize a blocked green, identify the critical entrance and retry in muted and reduced-motion play. Unavailable storage leaves the game playable. Gameplay hashes match the M2 fixtures unless an intentional rules revision is documented.

**Tests** — Exercise pointer cancellation, fast swipes, resize, focus order, silent start, warnings in grayscale and visibility changes. Compare peak frame times with and without shadows and decoration.

**Playtest focus** — Show a busy board for three seconds, then ask which road is in trouble and why. Aim for four of five fresh players to identify the entrance. Compare touch mistakes with mouse mistakes on the same fixture.

### M4 · Browser MVP release candidate

**Objective** — Establish repeatable delivery and reliable play across the supported browser matrix.

**Depends on** — M3 build, selected reference hardware and a confirmed hosting target for publication.

**Tasks** — Profile long sessions, fix stalls, check storage and WebGL failure paths, audit asset notices, automate checks and produce a production build. Validate project-path hosting locally. Configure the Pages workflow when a remote is available. Keep publication a separate release action.

**Deliver** — Versioned static artifact, browser and performance report, supported-device notes, smoke checklist and rollback instructions. A public link follows authorized deployment.

**Acceptance** — Pass the agreed frame and input budgets on reference devices, all required browser flows, 20 retries and one sustained 10-minute load test. No missing resources at the target path. Fresh and returning visitors can start, lose, retry and restore settings where storage is available. Record any unsupported devices explicitly.

**Tests** — Run type checks, unit and scenario suites, fixed replay comparisons, release-build smoke tests, memory profiling and a rollback rehearsal. Verify that a cached prior save and unavailable audio cannot block startup.

**Playtest focus** — Give fresh players only the build link. Watch whether they discover a wave, recognize the next ferry, recover from a queue and choose another run unaided. Resolve blockers before adding features.

## 13. Review and handoff

**Recommended approval boundary** — Authorize the first playable experiment, with the later milestones contingent on what people actually do. The largest design risk is a beautiful wave that plays itself. The largest technical risk is a green promise broken by unsafe or unreadable crossing logic. The same five-light fixture tests both.

Once the direction is approved, split the accepted decisions into the following sources of truth. Replace this proposal with links or archive it as historical context so it cannot silently compete with the current rules.

| File | Owns |
| --- | --- |
| `README.md` | Pitch, status, supported platforms, verified run/test/build instructions and documentation index. |
| `AGENTS.md` | Brief durable conventions for future contributors. Keep the simulation independent, preserve deterministic inputs, test behavior changes, check readability and update the owning document. |
| `docs/GAME_DESIGN.md` | Loop, controls, wave contract, scoring, loss, progression, mode scope and playtest findings. |
| `docs/ARCHITECTURE.md` | Stack decisions, module ownership, action and event flow, persistence, performance targets and deployment. |
| `docs/TRAFFIC_SIMULATION.md` | Units, graph, lane and crossing rules, tick order, generation, replay guarantees and invariants. |
| `docs/ART_DIRECTION.md` | Visual hierarchy, camera, animation, audio, accessibility and asset provenance. |
| `docs/ROADMAP.md` | Current milestone, acceptance evidence, open risks, decisions to revisit and deferred work. |

Keep tuning values in one versioned rules configuration once development begins. Document the intent behind each value and the evidence for changes. A future contributor should be able to reproduce the Market jam before modifying the rules that govern it.
