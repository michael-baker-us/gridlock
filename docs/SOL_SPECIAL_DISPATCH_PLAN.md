# Gridlock special levels · Dispatch by water, rail and air

**Plan for Sol · based on Gridlock 1.20.0, revision `3d0f90e` · implemented in 1.21.0**

Start with **Canal Steps**. A barge is ready, a little launch is seconds away and a boat is waiting upstream. Send the barge now and it takes the lock nearly alone. Wait for the launch and both can ride up together. The boat waiting at the top can then ride the same chamber back down. The whole decision is visible in the water, the empty space and the approaching hulls.

Build three optional, replayable shifts. Each gives the player direct authority over the featured vehicles. Keep the signature one-thumb swipe anywhere, close isometric camera and quick retry. Give each shift its own reason to wait.

![Three overhead route studies showing a lift lock, a train passing loop and an airport with a go-around path](review/special-dispatch.svg)

*Overhead diagrams for the design team. Use the existing angled view in play. The explanatory labels belong in the document.*

| Shift | What to watch | What the player decides | What a mistake looks like |
|---|---|---|---|
| Canal Steps · boats | Chamber level, boat lengths and the next arrival | How full to make a load and which side to serve next | An empty lift while boats wait |
| Pine Pass · trains | Train length, turnout position and the last wagon | Send a local through or tuck it aside for a freight | An approaching train brakes and has to regain speed |
| Beacon Field · planes | Arrival time, runway occupancy and fading wake | Whether a departure fits before the next landing | The inbound climbs away and flies another circuit |

## 1. Research translated into game rules

| Operational observation | Design implication |
|---|---|
| A canal lock raises or lowers boats inside a chamber. The exit gate opens once the water levels match. Boaters may wait to share a lock or let traffic from the other direction use it. [Canal & River Trust on lock operation](https://canalrivertrust.org.uk/canals-and-rivers/how-does-a-canal-lock-work) and [sharing locks](https://canalrivertrust.org.uk/boating/go-boating/a-guide-to-boating/safe-boating-in-all-seasons/saving-water-when-youre-boating) | Make room and water height persistent. Consecutive trips the same way cost an empty return. Let players see the next vessel before committing. |
| On a single line, one train can wait on a parallel loop while another passes. The usable length limits which trains fit. Signals and switches work together and trains need significant distance to stop. [Australian Rail Track Corporation crossing loop FAQ, p. 1](https://www.artc.com.au/library/Ambleside%20Loop%20-%20FAQs.pdf#page=1) and [Network Rail on signalling](https://www.networkrail.co.uk/stories/signals-explained/) | A local can pull completely off the main line. A long freight cannot. Show the physical length and brake point, then hold each switch until the last wagon clears. |
| Runway separation depends on the preceding movement. A larger aircraft can leave hazardous wake for a smaller follower. A go-around is a routine way to discontinue an approach and return for another attempt. [FAA on arriving aircraft](https://www.faa.gov/Air_Traffic/publications/atpubs/atc_html/chap3_section_10.html), [wake turbulence](https://www.faa.gov/air_traffic/publications/aim_html/chap7_section_4.html) and [go-arounds](https://www.faa.gov/newsroom/go-arounds-explained) | Make runway availability a timeline. Keep approaching planes moving. A missed slot costs time and produces another arrival the player can plan for. |

All durations, capacities, scores and aircraft classes below are **arcade design hypotheses**. Use the sources for the physical relationships. Real operating procedures and separation minima are outside the game’s scope.

## 2. How specials fit into Gridlock

- Add **Specials** as a separate destination in Pause → Neighborhoods, reachable from any chapter. Use a compact selector in the existing header area, keeping Today’s drive and Back accessible. Show three illustrated cards with the vehicle, one action sentence, difficulty and personal best. Open all shipped cards immediately for the pilot. Leave the six road chapters and their 20-clear count intact.
- Launch from pause. Finish or abandon a special back to the same paused road drive, including its seed, queues, green, camera and timers. Keep the road model in memory. Allow persistent sound, haptics, reduced motion, time and weather settings to carry across. In a daily drive, offer Return to town before browsing specials. On cold launch use the usual saved road level.
- Each valid swipe commits **one dispatch**. This is intentional for all players. Persistent opposite-direction greens would automate the timing decisions and conflict with single-track operation. In the special pause sheet show the shift’s gesture legend in place of the road control selector. Preserve the player’s road mode. Show “One swipe sends one dispatch” on first entry. Use only the directions listed for each shift. Preview unsupported directions with the appropriate gesture hint.
- Accept cardinal and projected swipes. Preview at 7 logical units and commit at 24 as today. Highlight the entire batch, path or runway interval that will be reserved. An unavailable gesture briefly explains the obstruction. Never queue an invisible command, select a vehicle by tapping, require holding a finger down or award points for swiping.
- Use the three-second opening countdown. The first accepted dispatch starts play early. **Replay same traffic** restores the manifest and opening view. Swipe up after a result retries with a new seed and a fresh countdown. Consume that gesture so an upward retry cannot also launch a boat, divert a train or reserve a landing. Include Return to town on results and pause.

### A common shift structure

Each seed produces a finite list of named-by-ID movements with fixed arrival ticks, size, route and any timetable constraints. Show the next arrival early enough to inform a choice. All scheduled movements must finish before the shift clock expires. A full holding area delays admission while the clock and due vehicle’s delay continue. Show the waiting count at the entrance. The clock follows active simulation ticks, including empty cycles, braking and go-arounds. Pausing or backgrounding freezes everything.

Start with these **Normal prototype budgets**. Give each shift at least one forgiving opening, one decision that rewards foresight and one recoverable mistake. Keep the final arrivals early enough for recovery.

| Shift | Manifest | Time | Last scheduled arrival by | First difficulty change |
|---|---|---:|---:|---|
| Canal Steps | 10 boats including 3 barges, split across both banks | 42 s | 26 s | Pair more barges with late launches |
| Pine Pass | 8 trains including 3 long freights | 48 s | 30 s | Put two opposing services closer together |
| Beacon Field | 5 arrivals and 5 departures | 50 s | 32 s | Pair a heavy departure with a light arrival |

Test Busy and Rush Hour only after Normal works. Keep the same manifest counts and interaction windows initially. Increase the frequency of the difficult pairings, then shorten the shift only if tests show spare time. Do not apply the road arrival multiplier blindly.

### Timing examples for the first test fixtures

These are hand-calculated schedules in seconds from the start of active play. They check that the proposed budgets have room for decisions. Sol should reproduce them in the actual model before tuning. Treat all listed dispatch times as multiples of 45 ticks. Show incoming traffic in advance.

| Shift | Feasible sequence under the proposed timings | Finish and recovery margin |
|---|---|---|
| Boats | Stage five batches of two boats. From low to high send a barge and launch, two launches downhill, a barge and launch uphill, a barge and launch downhill, then two launches uphill. Have the groups ready by 1, 5, 10, 18 and 26 s. Dispatch at 1.5, 6, 10.5, 18 and 26.25 s. | Last four-second cycle finishes at 30.25 s. There are 11.75 s left for a missed batch or empty return. |
| Trains | Offer three local/freight pairs at 0, 9 and 18 s, each with its freight braking mark three seconds later. For each pair use ↑, ←, → at offsets 0, 2.25 and 5.25 s. Then send two direct locals at 27 and 31.5 s, ready by 27 and 30 s. | Each freight finishes at offset 8.25 s. The last local exits at 35.5 s, leaving 12.5 s. |
| Planes | Put light arrival markers at 4, 12.5, 18.75, 25.5 and 32 s. Reserve them at 0, 6.75, 12.75, 19.5 and 26.25 s. Dispatch at 0.75, 7.5, 15, 21 and 27.75 s respectively. Only the second departure is heavy. Its protection ends at 12.5 s. Have the five departures ready by 0, 6, 13, 21 and 27 s. | The last arrival clears at 34 s. A missed final approach can return at 40 s and clear at 42 s. |

### Finishing a shift

**Win** when the final scheduled movement clears. Resolve clearances on the deadline tick before testing for expiration. **Loss** is “Shift ended · 2 boats left” or its equivalent. Show the most expensive observed delay and one actionable retry hint. Idle play must expire. A train waiting at a signal, a boat between gates or an aircraft going around is an ordinary recoverable event. Never call those states Gridlock or show a collision.

## 3. Canal Steps · batch boats through a working lock

**Opening lesson** · “Swipe up to lift boats. Wait a moment to fit two.”

Build a narrow canal through a terraced stone waterfront. One upper pool and one lower pool flank a three-space chamber. Put incoming boats in marked mooring pockets off the outgoing channel. Launches occupy one space, barges two. Leave a pale gauge on the wall and three physical bollard pairs along the chamber. The waterline, shadows and hulls rise together. Show small bow wakes and easing turns from the moorings. Keep cranes and tall warehouses on the far bank.

| Swipe | Effect |
|---|---|
| ↑ | Carry the ready lower queue uphill. |
| ↓ | Carry the ready upper queue downhill. |

1. At rest, preview the longest **consecutive** group that fits, starting at the front. A 2, 2, 1 queue boards just the first barge. Nobody jumps the line. Empty source or occupied lock gives immediate feedback.
2. A valid order fixes those boat IDs. If the chamber is on the wrong side, show the empty return in the preview and spend two seconds matching the entry level with the gates shut. New arrivals wait for the next batch.
3. Animate entry, close the gate after the final stern, change the water level with both gates shut, then open the matched exit. Release the chamber after the last stern clears. Start with a four-second loaded cycle, including one second for boarding, two for closing and changing level, and one for opening and exit. Author short enough travel distances to make the longest batch look natural.
4. Leave the chamber at the exit level. The reverse trip can load immediately. A greyed-out gate and rising gauge explain why a swipe during a cycle cannot take effect.

**First playable test** · At zero the lock is low, with an uphill barge and a downhill launch ready. A second uphill launch arrives at 1 s. Waiting one second, then ↑ at 1 and ↓ at 5, clears all three by 9 s. Sending the barge immediately, then ↓ at 4 and ↑ at 8, finishes at 12 s. In another fixture move the incoming launch to 7 s. Sending immediately now wins. Check both choices before adding more traffic.

**Skill bonus** · +5 per boat on a completely full loaded cycle. Show the filled gauge briefly when the gates shut. Bank only when each stern clears. Report full loads and seconds spent returning empty.

## 4. Pine Pass · set up a meet on a single track

**Opening lesson** · “Swipe up to pull the local aside. Swipe left to pass.”

Use a mountain railway with two single-track approaches and one short uphill siding connected at both ends. Beyond each approach, separate the inbound holding track from the outbound route so a waiting train cannot block a departing one. For the pilot, two-car locals enter from the west traveling right. Four-car freights enter from the east traveling left. The siding fits one complete local between the two clearance posts. Make the train cars follow the track at fixed coupler spacing. A tail lamp and moving switch blades should explain when the next route opens.

| Swipe | Effect |
|---|---|
| → | Send the local through on the main line or bring the parked local out to the east. A parked local has priority. |
| ↑ | Route the next eastbound local into the uphill siding. The highlight bends onto that branch. |
| ← | Authorize the westbound freight along the main line when the required track is clear. |

Reserve the west approach and switch, main or siding, east switch and east approach as distinct sections. Grant all required sections for the selected path together. Release each behind the tail. An approaching train without an assigned route at its braking mark starts slowing toward a safe stop. An order after braking begins still works but costs time recovering speed. Keep a route fixed once accepted. Never let a switch move under a wagon. Block a second local from entering the line while the siding is occupied in the pilot.

**First playable test** · A local is ready now. A freight reaches its braking mark at 3 s. Sending the local straight through occupies the route for 4 s, so the freight brakes. Instead, ↑ at 0 parks the local by 2 s. Swipe ← between 2 and 3 s to keep the freight rolling. Its tail clears the east switch three seconds after dispatch, freeing → to send the local out while the freight finishes on the west side. Keep that last overlap visible. An early → must briefly light the tail lamp and the occupied switch. In a second fixture the freight is eight seconds away, making the direct route faster.

**Skill bonus** · +5 per train that receives its first route before braking and completes its journey without a signal stop. A planned wait in the siding is exempt until the first safe opportunity to leave. After that, waiting counts as signal delay. Give the player one 45-tick input interval to order the exit. Test a two-second siding entry, two-second exit, six-second freight traversal and two-second recovery for a fully stopped train. Show lost time from late signals and count rolling passes. Award once per whole train.

## 5. Beacon Field · manage a runway against a moving approach

**Opening lesson** · “Swipe right to launch. Swipe up to reserve the next landing.”

Place the runway vertically along a coastal strip. Departures approach from the left on a taxiway and turn north. Arrivals come north from the bottom over water. A small side circuit returns missed approaches. Show an aircraft’s altitude through the separation between its body and ground shadow, bank it into the circuit and ease its nose up at takeoff. Keep the tower off the approach. Let threshold lights and a compact strip in the HUD show the next arrival marker and how much time the selected departure will occupy.

| Swipe | Effect |
|---|---|
| → | Release the first waiting plane across the taxi hold line onto the runway for takeoff. |
| ↑ | Reserve the next visible inbound’s landing. The plane continues descending at its scheduled speed. |

Use one runway calendar. Show the next inbound at least six seconds before its marker, with the first one already visible at the opening. Only the next outstanding approach can be reserved. Give a departure three seconds of occupancy from dispatch. A heavy departure adds two seconds of wake protection before a light follower can use the strip. Give a landing two seconds to roll clear. Use light arrivals only in the first prototype. Show wake with fading segmented marks and a countdown even after the jet lifts off.

A landing can be reserved during the preceding movement if the projected interval fits. An accepted reservation protects its future interval. A departure may still fit ahead of it. Reject a conflicting departure with “Landing reserved”. With an unreserved arrival, preview the circuit consequence before allowing a departure that would force a go-around. On the approach decision tick, a plane without a valid reservation automatically climbs away. Reinsert that same aircraft at the first free approach time at least eight seconds later, keeping at least four seconds between arrival markers. Display its return time. Keep the plane flying in the circuit until then. Never stop it in the air or spawn a duplicate.

**First playable test** · A light arrival reaches the decision marker at 4 s. At 0, a small departure can go and leave one second to spare. A heavy departure blocks that arrival until 5 s. Reserving the landing first protects it and rejects the heavy departure. Launching the heavy first sends the arrival around. A second fixture moves the arrival to 6 s, making the heavy departure fit. Use half-open intervals so an operation ending at tick 240 frees the runway for one starting at 240. Accept an inbound reservation through the last tick before its decision. The HUD should show which action still fits without mental arithmetic.

**Skill bonus** · +5 for a first-pass landing. Give a departure +5 if it fits ahead of an already reserved inbound with at most two seconds to spare after wake. Resolve that bonus when the departure clears, with the protected reservation locked. Show first-pass landings and time spent on extra circuits. A safe go-around is recoverable within the opening budget.

## 6. Points and player feedback

Use the familiar 10–25 point range. **10 for completion + up to 10 for low delay + one 5-point skill bonus.** Start with one wait point lost per full second of avoidable delay, floored at zero. The slower decay gives special vehicles time to maneuver. All due work must finish, so leaving old traffic behind cannot win a shift.

| Vehicle | Delay clock | Final scoring event |
|---|---|---|
| Boat | From mooring readiness through waiting and any empty return, ending at boarding start | Stern clears exit gate |
| Train | Time held for a signal plus measured braking and recovery delay against its free-running route. Exclude the planned siding dwell. | Last wagon clears outbound boundary |
| Plane | Ground wait until departure authorization, or actual added time from first to successful arrival slot | Departure clears runway end airborne, or landing clears runway onto exit taxiway |

Store ticks per ID. Count each lost tick once. Exclude countdown, pause and normal travel. Keep the actual total after the bonus reaches zero. Use the existing compact points pulse. The upper card shows “6 / 10 boats”, points and time left. The lower card prioritizes immediate danger, the next legal action, then teaching. Keep text off routes. Show direction, shape and time alongside color, with sound and haptics optional. Use the same weather presets with visual effects only.

On results, show completion count, points breakdown, best and one relevant comparison from the last completed identical manifest. For example, “One fewer empty lift · 2 s saved”. Compare only matching special, rules version, difficulty and seed. On losses show remaining work and the cause recorded in the run. Avoid advice about a missed action if it was never legal.

## 7. Implementation sequence and ownership

The current ferry and train are timed props in [Town](../scripts/town.gd). The road model owns lane occupancy, rear clearance, traffic lights and car-specific scoring. Main creates a typed Traffic model, StreetHUD queries road geometry directly and the scenery baker iterates the road count. Adding a special as road ID 21 would couple it to all of those assumptions. Keep the special simulations small and independent.

| Milestone | Work for Sol | Done when |
|---|---|---|
| 0 · Prove the decisions | Write three deterministic, headless fixtures for the examples above. Implement only the needed state transitions. Use simple geometry to preview the cues. | Each pair of fixtures reverses which decision is preferable. The player can explain the consequence from motion and state. |
| 1 · Boat pilot | Add a special session and lock model. Wire one picker card, command preview, clock, results, records and return to town. Build one authored waterfront. | Complete, lose, replay, abandon and resume a real road drive. Verify empty returns, group eligibility, water height and late arrivals. |
| 2 · Railway | Add sections, fixed routes, switch locks, train-length rendering, braking and recovery. | A short train parks, opposing traffic passes and the local exits before the freight leaves the full board. An early order never moves a locked switch. |
| 3 · Airport | Add the runway calendar, inbound reservation, taxi release, wake and moving circuit. | All orderings in the 4 s and 6 s examples work, repeated go-arounds preserve IDs and the plane never hovers. |
| 4 · Tune and package | Add authored challenge patterns for each difficulty, seeded variation, complete records, exports and playtest reporting. | Pass the checks below. Keep each unfinished card behind a development launch option until it passes. |

### Concrete integration points

- **Session and simulation.** Add a proposed `scripts/specials/` folder with a small shared session owning seed, tick, scheduled movements, deadline, event log and result. Give each shift a separate model with `preview(direction)`, `dispatch(direction)`, `step()` and `take_events()`. Preview must be pure. At 60 Hz process completed actions and due arrivals, then the tick’s commands in order, then missed slots and terminal checks. Freeze all events after termination. Keep road rules in [Traffic](../scripts/traffic.gd) and road spawning in [ArrivalDirector](../scripts/arrival_director.gd).
- **Input and lifecycle.** In [Main](../scripts/main.gd), route active special input and updates before road-specific calls in `_physics_process`, `_process`, `_attempt`, safe-area updates and menu handling. Reuse the touch ownership and threshold code. Source projected vectors from the active camera. Hide and suspend the road presentation, restore it on exit, and prevent a second active camera, stacked sound or stale touch. Avoid a road reset when switching scenes. Add isolated previews such as `--special=canal --seed=1725`.
- **Presentation.** Share control styling and geometry helpers from [StreetHUD](../scripts/hud.gd) and [Town](../scripts/town.gd). Give specials their own draw routines for route previews and moving parts. Pool models, batch static scenery and drive motion from simulation ticks. Extend [the scenery baker](../tools/bake_scenery.gd) with a separate special pass and confirm assets are included in [the release builder](../tools/build_release.py). Check the camera against every hull, train tail and circuit at both height extremes. Bring traffic naturally in and out through the frame.
- **Persistence.** Use stable keys `canal`, `pine_pass` and `beacon`. Add an isolated records dictionary keyed by special, difficulty and special scoring version in [DriveRecords](../scripts/drive_records.gd). Save completed bests, first clears and learned hints through the existing atomic save. Retain [LevelRoute](../scripts/level_route.gd) ordering, road scoring v2, old saves, daily data and numbered launch options. Count specials separately. Switching difficulty restarts only the special after confirmation.
- **Evidence.** Add an opt-in special log path to [PlaytestSession](../scripts/playtest_session.gd) and [the summarizer](../tools/summarize_playtests.py). The current methods require a Traffic object. Record the manifest version, seed, command tick, rejected reason, resource use, score events, result and retry choice. Keep special outcomes out of road statistics. Add per-shift test policies alongside [GapPolicy](../scripts/gap_policy.gd).

## 8. Acceptance and tuning

**Automated release checks**

1. Author a small library of solvable manifests with a known winning command sequence for each. Validate every generated variant offline. For the first build select from this verified pool by seed. Guarantee at least one second to make each required Normal decision after the relevant cue appears. Never depend on accepting a swipe on a single tick.
2. For each shift and difficulty run 20 tuning seeds and 20 held-out seeds. Compare an informed policy, immediate dispatch whenever possible, fixed rotation and idle. Give the first three the same 45-tick input cadence. Also test repeated commands every three ticks. Target ≥18/20 informed clears in each group, zero idle clears and a visible advantage for foresight in completion rate or median score. Report both measures and paired wins. If frantic repetition routinely wins, revise the schedule or decision before adding an input penalty.
3. Verify reservation boundaries and exact-once scoring with the same trace at 30, 60 and 120 rendered frames per second. Include mixed-size FIFO loads, closing gates with a stern in the gap, a switch under a trailing wagon, simultaneous route requests, a landing at wake expiry, two returning aircraft competing for a slot, a final clearance on the deadline, backgrounding during each committed action and a retry gesture over a button.
4. Load a populated 1.20 profile. Enter and leave each shift with a road queue under pressure. Compare road tick, vehicle positions, reservations, learned cues, seed, selected mode, access, classic bests and daily stamps before and after. Run the existing [road regression commands](../README.md) plus focused special tests. Build native and Web, verify browser reload and inspect 320- and 390-pixel portrait captures in daylight, night snow and fog. Test mute, reduced motion and both thumb grips.

**Human checks** · With ten first-time players, see whether eight can send a legal move within five seconds without coaching. After one replay, ask them to predict what happens if they send another boat uphill, release the local before the last wagon clears, or launch the heavy jet with an arrival four seconds away. Observe voluntary retries and whether players change their timing. Automated tests cannot establish enjoyment.

**After the pilots** · If players enjoy batch planning, try a two-chamber staircase canal where boats compete for the middle pool. If rail is strongest, try a terminal where a late express needs a long platform and a commuter can turn back. If flight timing wins, try a short island runway with an aircraft that must taxi back along the strip. Each sequel should introduce one new commitment visible on the board.

## Implementation results · 1.21

All three shifts are playable through the Specials picker. The release includes their own original procedural scenery, baked static meshes and articulated vehicle models. Time and weather presets work in each shift. Normal uses the original 42, 48 and 50 second budgets. Busy uses 39, 44 and 46 seconds, and Rush Hour uses 36, 42 and 44 seconds. Higher difficulty changes the arrival and heavy-aircraft timing. In Normal the later runway markers were widened to give players time to reserve an inbound and launch the preceding aircraft. Future reservations remain protected. Ship records are counted when the stern clears, train records when the last wagon clears and aircraft records when the runway clears.

The 1,872 deterministic checks cover 40 seeds for each shift, each difficulty and five policies, totaling 1,800 attempts. Informed play completed all 360 attempts, including all 180 held-out seeds. Every idle attempt expired. Informed play scored higher than immediate dispatch, fixed rotation and rapid repetition in every difficulty group when aggregated over the same manifests. In Rush Hour, rapid repetition failed all Pine Pass and Beacon Field attempts and failed 15 of 40 Canal Steps attempts.

The 54 integration checks complete real seeded shifts using the one-thumb input path, verify scores after loading a saved profile, preserve the original road state, check pause and weather changes, and consume an upward retry gesture. The road interaction, traffic, migration, rewards, conditions, scenery, progression and playtest fixtures also passed. Mac, unsigned iPhone, and Web exports bake and verify all 24 scenery scenes. The original road model uses traffic tuning 21 and score version 2. Special rules and scores use version 1.

Human difficulty and preference evaluation, and physical iPhone validation, remain open.

The final local WebKit runs cleared all three shifts with 206, 184 and 239 points, and Chromium cleared them with 206, 183 and 238 points. Both restored all three records after browser reload. The live package passed the same 54 integration checks. Live WebKit cleared Canal Steps, Pine Pass and Beacon Field with 208, 195 and 220 points respectively, and Chromium cleared them with 214, 184 and 239. Each browser restored all three scores on reload. [Pages deployment 51230148978](https://github.com/michael-baker-us/gridlock/actions/runs/51230148978) published revision `b677a0b`.

All three existing rendered input smokes passed. A desktop responsiveness run completed 60 synthetic input trials without errors while browser tests were active, at 50.09 ms p95 grant latency. A subsequent focus interruption invalidated part of a repetition. A controlled repeat with the active-input fixture restored before trials measured 20.13 ms p95 grant and 17.57 ms p95 retry latency, with zero input failures. These measure rendering callbacks on this Mac.
