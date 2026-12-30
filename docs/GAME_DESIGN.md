# Game design

## Traffic motion

Target 60 frames per second during a drive. The simulation still advances in deterministic 1/60-second ticks. Car rendering uses a shared clock that smooths short and long frames and stays within the two most recent bumper positions. A dropped refresh resynchronizes to the current tick. During Recovery each traffic step spans two physics ticks. The title uses the same interpolation with its own traffic model. Results playback interpolates between its existing 15 Hz snapshots.

Active browser frames follow the display refresh, including on high-refresh monitors. Native play targets 60 FPS. Set [Godot's physics jitter fix](https://docs.godotengine.org/en/stable/classes/class_engine.html#class-engine-property-physics-jitter-fix) to zero for this custom interpolation. Keep gameplay and scoring independent of [3D resolution scaling](https://docs.godotengine.org/en/stable/tutorials/3d/resolution_scaling.html).

Keep the web canvas within 1.6 million pixels and fill the available CSS area. On mobile and web, render the town at up to 1.44 million pixels. When four or more frames take at least 25 ms in a 1.5-second sample, step down to 1.10 million and then 0.81 million pixels. Raise detail one step after ten steady samples. Background gaps and pauses do not count toward a downgrade. These thresholds are provisional. Changing 3D detail leaves the camera framing, HUD and touch coordinates alone.

## Browser layout

The browser uses the space inside the device safe area. Keep the full playable approaches and final crossings visible as the window changes shape. Resizing cancels an unfinished gesture and preserves the drive, score and pause state. The iPhone app keeps its portrait orientation.

The web loading screen uses the title lettering and a taxi that tracks the download. Keep it visible while the first town is being drawn. The logo and start controls share the horizontal centerline in both orientations.

Wide windows center every menu on the screen, with the Tour landmark on the left and a road sign showing the selected stop and targets on the right. Narrow windows keep the bottom sheet. The Tour sky fills the entire window behind the map and postcards, including the margins beside the sheet. Selecting a numbered map group keeps its outer cities in view. Closely spaced pins can spread out with lines to their real locations.

Touch and mouse drags use the same gesture rules. With a mouse, the title also shows keyboard hints. Left and Right browse stops, Enter starts the selected stop, and WASD or arrow keys send the same commands as swipes. Escape pauses or dismisses the menu. Up retries or continues from results.

## Open exits · 1.50.0

Traffic tuning 32 keeps cars moving on a clear road out of the district, even if every crossing shows a backup. Amber exit stripes slow the lead car for one vehicle space. On divided roads, cars reserve room in the next block before crossing, even when the district is congested. This prevents opposing queues from locking both ends of the same street. Monte Carlo, New York, São Paulo, Kuala Lumpur, Berlin and Lima also reserve room on a connector inside a short loop. A real queue, crossing reservation or blocked receiving lane can still stop a car. Only a physical deadlock can end a drive with Queue Overload off. Score version 4, progression and controls stay the same. The new speeds are provisional pending playtesting.

## Landmark routes · 1.46.0

Traffic tuning 31 keeps score version 4, the saved stop IDs and the two control schemes. The [street review](TOUR_PASSAGES.md) covers the 100 stops. Nine fixed bridges use ordinary lane progress and reservations. San Francisco adds a junction and a westbound cross street at the end of the descent. The arrival director uses the shorter peak window on that route. The other eight spans lengthen existing links. Adjusting the incoming run on three waterfront feeders keeps spawns outside portrait view.

Pedestrians at nine additional stops use the existing Shibuya controller. Each walk waits for active reservations, closes one junction for 150–177 ticks, then reopens. Existing pressures and recovery rules continue throughout. A held green resumes when safe.

At 50 stops, the first ordinary lead vehicle in a group using the designated inbound lane boards passengers for 48–88 ticks at its first line. Emergency, school and delivery assignments retain their own rules. If all lead vehicles have special assignments, that group skips boarding. The final answering car never takes a pickup. A pickup cannot reserve the junction during its hold. Vehicles queue behind it, while other eligible lanes remain available. Single release requires a fresh swipe. The pickup awards no special points. Tick counts are experimental pending player testing.

## Local arrivals · 1.45.0

Traffic tuning 30 keeps scoring version 4. [Each destination](TOUR_STREETS.md) has a repeating sequence of three arrival groups. The first vehicle takes the lead approach, the last takes the answering approach and any middle vehicles use the lead. Both approaches can be the same. The first two pairs of lane indices differ across all 100 stops. The service clock uses the existing simulation ticks and draws no traffic randomness. Same-seed retries reproduce the new pattern. Timing from older releases can differ.

The first group is announced internally after 420–599 ticks, or at tick 180 for Addis Ababa and Adelaide. The first car attempts entry 150 ticks later. Following vehicles wait at least the local headway of 55–118 ticks from successful entry. The base period is 17–25 seconds plus 0–239 seeded ticks, shortened by 105 ticks per Survival tier. The nominal group expires after 600 ticks if traffic prevents entry. Closed approaches cannot spawn vehicles. Each successful extra arrival delays regular departures on that lane by at least its headway on Busy and Rush Hour. The ordinary queues, local closures and offscreen spawn checks apply throughout.

People at the matching curb provide a quiet cue during a burst. A nearby paved entrance can substitute when the street is elevated, steep or crowded. The visual does not affect the simulation. Tuning remains provisional pending human testing.

## World Tour · 1.44.0

[100 destinations](WORLD_TOUR_100.md) occupy stable board IDs 21–120. The first 48 retained their traffic settings at the time of the expansion. All 52 additions use the same global gestures, simulation ticks, scoring rules and cosmetic weather. A calendar entry uses a 17-stop step modulo 100. Saved entries take priority. The passport uses four stops per page within each of six regions. A profile from before this expansion keeps a region’s vehicle when it already holds every original stamp in the region.

The new divided avenues and paired boulevards give an additional 450 units of queue pressure budget and use the shorter peak-demand interval. The paired boulevards reserve downstream room on both connectors. The new waterfront merges follow the shared-merge rules, with an additional 1,200 units of pressure budget on Rush Hour Continuous Flow where three feeders compete for two through lanes. Pressure still builds during gate closures. A held green can still overload unserved red queues. The ordinary physical gridlock test decides whether a network has stalled. All new timing and medal thresholds are provisional.

## World Tour · 1.41.0

Traffic tuning 29 keeps scoring version 4. The live title runs a disposable traffic model. The first swipe uses the untouched opening model. Reduced motion suppresses the demo and score easing. The counter can ease toward a running score, but awards, saves and terminal totals always use the simulation value.

**Demand.** From tick 240, eligible Tour cities bias regular arrivals toward one axis. The busy axis changes after an initial 8–12 seconds and then every 7.5–11.5 seconds. The seed and simulation ticks determine those intervals. Weather and local time only affect presentation. Paired gates, rotaries and the bottlenecks on boards 39, 42, 50 and 53 keep their own cadence. Missions and trials retain their scripted arrival gaps.

**Queue pressure.** On Busy and Rush Hour in Continuous Flow, two or more stopped vehicle spaces on red can fill the bar faster after tick 360. The extra charge applies from 15% to 97% of the pressure limit on ordinary approaches. On shared merges, rotaries, single-gate networks, Rotterdam and Sani Pass it applies from 28% to 82%. Two short white ticks at the fill line indicate the faster rate. Selecting that axis, even as a buffered request, immediately removes the added charge. A held exit, blocked crossing, hook lane, local gate or paired gate network is exempt. Missions and trials keep their own demand rules. A timed gate continues charging ordinary waiting pressure while draining or closed.

The experimental extra load per tick at a limit of 1,800 is 6 on the commuter axis and 2 elsewhere on Busy, or 24 and 13 on Rush Hour. Scale by the actual limit. During a phase change increase the weight by half. While a vehicle still owns the crossing reduce it to two thirds. The simulation uses integer quantities before scaling. Traffic state determines the charge. Gestures have no rhythm detector.

On selected Rush Hour through streets a release that leaves at least two stopped spaces retains half the bar. Draining the queue further resets it. Critical saves at 75% and above always clear it. Full relief also applies to constrained streets, Single Release, lower settings, missions and trials. Disabling Queue Overload preserves warnings, pressure and spillback. Gridlock still requires a whole network that cannot move.

**City Survival.** Stay in the selected city without a quota. At 0, 30, 60, 120, 180 and 300 seconds the regular arrival gaps scale to 100%, 90%, 80%, 70%, 58% and 46%. Later tiers shorten the gaps between bursts, introduce more priority traffic and bring forward eligible gate cycles. Paired closures preserve their spacing. Pausing stops the simulation clock. The longest run wins, with points breaking ties. Gridlock-only runs can last indefinitely on recoverable roads and have separate records.

**Mastery.** On a city clear, keep each medal independently across visits. Earn them for a six-car streak, at least 60% quick trips and one on-time priority trip. For the best regular Tour score, store one cleared-car count per simulated second up to ten minutes. A marker compares progress against that run with the same difficulty, control mode and loss setting. The marker never creates traffic. Older records without samples remain valid.

**Arcade.** The [roadmap](WORLD_TOUR_ROADMAP.md) lists the twelve trial win conditions. Count final rear clearance once per trip. A toll feeder waits 28 ticks for a car or 48 for a long vehicle before competing for the merge. Two rotaries have independent reservations. The weekly rally carries points through five cities, with a fresh board per stop. Only completing stop five earns the weekly badge. Retry preserves the original week, route and seed. Seasonal wins grant a selectable cosmetic color. All competition stays on this device.

## Road feedback and recovery · 1.38.1

Mint arrows appear only after a command. Continuous Flow follows the actual green on both sides of the selected axis. Arrows go dark during amber and return when the new phase opens. Single release shows just the accepted heading for 45 ticks. A physically blocked intersection, closed gate or inactive lane hides its arrows. Queue warnings still work on every approach. Watch uses the recorded phase and last command.

Busy and Rush Hour add two pressure units per active tick for a delayed emergency vehicle. A held exit charges one unit per tick for its waiting queue while the receiving block lacks space. Timed gates still charge the full stopped load. A crash holds the lane for half a second. On Busy and Rush Hour the surge has three cars at the local headway for that stop. It delays the next regular departure on that lane. Endless legs add up to two more vehicles.

On Busy and Rush Hour, a real release at or above the 20% mark during spillback turns the exit stripes mint for 90 ticks. While the stripes are mint, the target speed through the stripes triples, up to the normal vehicle speed. Repeated swipes without a fresh grant do nothing. The score formula and record version stay unchanged.

On Busy and Rush Hour a Single release gets 450 extra pressure units. Rush Hour adds another 450 for Single release and 450 at cities with a rotary, gate or special traffic layout. At full load, 450 units buy 1.5 seconds. Melbourne, Auckland, Lagos, London and Springfield get 900 more for their complex approaches. Rio, Mumbai, Addis Ababa, Port Campbell, Banff and Adelaide get 1,200 for shared merges. On Rush Hour these six cities keep the receiving block clear for turns even during spillback. Turn arrivals are spaced 20% farther apart, or 10% in Banff to keep Rush Hour busier than Busy. Rio’s two-way avenue gets 600 additional units in Continuous Flow on Rush Hour. On Rotterdam, Lagos and Harderwijk, vehicles must always have room in the next block before entering the crossing. This prevents opposing traffic from trapping both ends of the same street while a parallel junction remains empty. On the Bonus Harbor Drawbridge, the Rush Hour allowance covers five stopped spaces during the gate warning.

Rotterdam counts a safe canal cycle when the bridge reopens. Monte Carlo counts all finishes within each 2,700-tick window, including those on the first and last ticks.

## Tour Arcade · 1.38

The title and pause screens open Arcade in the same sheet. Arcade temporarily parks the original road and returns to it intact. World Tour stages retain their one-thumb green phases or individual releases. A city event never bypasses an occupied junction. Weather and local time have no effect on simulation outcomes.

A delayed emergency vehicle on Busy or Rush Hour adds eight pressure units per active tick after one second stopped, until critical at 75%. A gate still charges at its ordinary rate. The first approach can be held for 1.5 seconds by a school bus or 2.25 seconds by a delivery. An ungated approach at 85% pressure can have a 1.5-second crash hold, with a district cooldown of 20 seconds. Existing reservations always drain. Bursts join the ordinary incoming lanes from off screen.

Scoring version 4 adds a City column outside the multiplier. A marked emergency vehicle or double-decker stopping for less than five seconds earns 75 points. A finish at a different exit from at least two other exits scored in the last second earns 10 points. Following a physical blockage, clearing the network for at least 45 ticks since the last blockage and bringing every bar below critical earns 50 points per peak simultaneous blockage. An individual trip still scores only on final rear clearance.

Congestion starts at 20% queue pressure. A physical blockage or a 75% bar is critical. Gridlock still requires every crossing blocked and no possible movement or release. Watch reconstructs up to five seconds from snapshots sampled every four ticks. A separate display model preserves the frozen result. Reduced motion removes the recovery slowdown and camera pullback.

Endless Tour always uses Gridlock only. Barcelona opens each shuffled circuit. Carry the score and quick streak, begin each new city with fresh traffic, raise the quota from 24 to 40 in steps of two and shorten regular arrival gaps by four percentage points per stop down to 64%. Same seed repeats the tour. New tour reshuffles it.

The [Arcade plan](TOUR_ARCADE_PLAN.md) lists missions and calendar rules. A completed city awards a passport stamp. Collect all stamps in a region to add a special livery to eligible local cars. Records are local and separated by difficulty, control scheme and loss rule. Top fives also separate routes, missions, calendar contests and Endless. Cards are only exported on request.

## World Tour · 1.24

The separate World Tour offers 48 finite boards in eight groups of six, beginning at stable board ID 21. All are immediately selectable. The existing City campaign retains its twenty finite clears and Coastal Loop. Road sides, authored routes, timed interruptions, pickup waves, staged turns, direction changes, and adjacent decks vary by destination. All road forms share the existing global swipes, score formula and independent conditions settings. Each place is a stylized adaptation of the researched feature and district. The [World Tour plan and implementation record](SOL_WORLD_TOUR_PLAN.md) identifies the specific adaptations and remaining prototype ideas.

Gridlock is a one-thumb directional traffic game. Every swipe is a single global command. Continuous Flow chooses the vertical or horizontal green phase and advances eligible groups in both of its travel directions across the board. Single release sends eligible groups in the individual swiped direction. Mint arrows show the active phase. Single Release and drag previews mark eligible groups on free curbs. Every crossing holds a reservation until its last rear bumper clears. On multi-lane streets compatible movements can share the lock, while conflicting traffic waits. When the downstream block fills, released cars stop behind the queue and can physically obstruct the crossing. Amber corner markers identify these blockages.

## Levels

The six chapters in 1.19 follow this sequence. A clear offers the next suggested neighborhood. Market Corner, Old Town and all ten newer routes are independently accessible. Within the classic City and Side tracks, clearing a board unlocks its next board in the sequence. Existing unlocks, scores and daily selections retain their stable board IDs.

| Chapter | Route |
| --- | --- |
| Basics | Market Corner → Park Avenue → Old Town → Garden Bend |
| Lanes | Maple Street → Station Square → Garage Rush |
| Roads | Highway Merge → Express Exit → Skyway Exit → Spiral Terrace |
| Timing | Bakery District → Tram Avenue → Terminal Loop |
| Pressure | Incident Response → Rail Yard → Crescent Circle → Harbor Drawbridge |
| Finals | Hilltop Circle → Downtown → Coastal Loop (endless) |

The original layout IDs remain the keys for traffic and historical records. See the [level order review](SOL_LEVEL_ORDER_PLAN.md) for the evidence and transition rules.


| Original layout number | Layout | Normal clear target |
| --- | --- | --- |
| 1 · Market Corner | One intersection, north and east traffic | 12 vehicles |
| 2 · Park Avenue | Two connected intersections, two parallel eastbound roads and a shared northbound road | 22 vehicles |
| 3 · Bakery District | Three conventional intersections and a controlled roundabout, all four travel directions, linked east and south approaches | 35 vehicles |
| 4 · Downtown | Four connected intersections, one-way linked streets forming a clockwise loop | 100 vehicles |
| 5 · Harbor Drawbridge | Linked regular crossing and timed drawbridge over a canal | 35 vehicles |
| 6 · Rail Yard | Two linked street crossings and two synchronized railway gates | 45 vehicles |
| 7 · Hilltop Circle | A curved climbing approach, raised street and controlled roundabout | 50 vehicles |
| 8 · Coastal Loop | Four-crossing cyclic layout with winding approaches | Endless |
| 9 · Old Town | Three skewed crossings on a straight angled boulevard | 36 vehicles |
| 10 · Garden Bend | Two staggered intersections connected by one long curved road | 42 vehicles |
| 11 · Crescent Circle | Three connected intersections including a rotary, with two long curves | 55 vehicles |

The neighborhoods have distinct scenery including a farm village, suburbs, skyscraper skyline, harbor cargo crane, weathered rail district, beach, alpine lodge, historic square, football stadium and botanical conservatory. Streets continue offscreen, and the visual landmarks preserve the original driving geometry and all timed and rotary mechanics. Later levels introduce more simultaneous queues, longer paths, vans and rotating traffic bursts. Arrival intervals gradually fall after the first 12 seconds. Market Corner and Park Avenue introduce the controls at a forgiving pace. Bakery District and Downtown require more attention to multiple queues. Swiping right on Park Avenue can send traffic through both intersections at once. Downtown has four linked streets around its central park. Each direction can advance traffic at both stops along its street. A circular dependency between backed-up crossings can create genuine network gridlock. The player decides when to release different directions to avoid congestion across the network. Traffic enters each rotary on the corresponding global swipe, joins the same counterclockwise lane and exits in its original travel direction. This applies to Bakery District, Hilltop Circle and Crescent Circle. A group reserves the circle until its last rear bumper clears. The short internal approaches hold three units, so a single direction swipe can drain the roundabout while feeding the upstream crossing with safe bumper spacing.

## Two-lane streets

Maple Street has two opposing lanes on each street, separated by yellow paint. In Continuous Flow both directions of the selected axis pass simultaneously. Single release serves the named approach.

Station Square adds a one-way approach with fixed turn signs beside the curbs. One vertical green sends both turns into the two-way main street. A right-turning car joins the eastbound through queue at the next light. A full receiving block holds that turn behind its stop while the left lane keeps moving. An amber stop bar identifies the held exit. Both turn lanes share the entrance's traffic budget using seeded half-rate arrival schedules. The same global gesture controls every signal.

## Timed crossings and terrain

The drawbridge announces an upcoming closure, then stops accepting new reservations while committed cars drain. Its two leaves raise for a ferry to pass and lower after seven seconds. Rail Yard uses the same safety rule at both railway crossings. After they clear, barriers lower and a train passes during a six-second closure. Both passages reopen automatically and other streets continue to accept global swipes. The changing status and reopening time appear in the HUD. Pausing freezes the closure cycle with the traffic.

Hilltop Circle adds a road that bends and rises one world unit to a raised terrace. Its modeled arc length and tangent determine car positions, spacing and heading. Coastal Loop uses four winding approaches to a cyclic street grid. Old Town has entirely straight, skewed streets. Garden Bend has a single curved internal link of roughly 10.1 world units between its two crossings. Crescent Circle has two curved internal links of about 8.4 and 7.4 units leading toward its rotary. The curves begin just beyond the reserved intersection areas and the side streets remain straight. All releases still use the four global travel directions.

Downtown has a 100-car target and concludes the finite route. Older scores and unlocks retain their indices, and a previous Downtown best of 1,000 points qualifies for Harbor Drawbridge.

## Scoring and pressure

Continuous Flow is the default control mode. Each up or down swipe selects the vertical green phase, releasing eligible traffic traveling in both directions. Either left or right swipe selects the horizontal phase. A phase can be selected even if the board has only one of its travel directions. New arrivals and cars from an earlier crossing follow the same green through every open intersection on their route. A car can join a moving line in its own lane before the previous car clears. Cross traffic, a backup or a closing gate can make it wait. If the light stays green, it proceeds automatically when the road clears. A swipe can change the light even while the previous group is crossing. Existing permissions finish safely. Green roadside markers and the scoreboard identify both directions of the active phase. Single release remains available in Settings. New profiles start in Continuous Flow and saved mode preferences persist. Changing control mode restarts the board while paused. Best scores are independent for each combination of control mode and difficulty, and unlocks are shared.

In World Tour Continuous Flow the first green is immediate. Normal switches immediately. An axis change on Busy takes 15 ticks (0.25s) and Rush Hour takes 33 ticks (0.55s). During amber, reservations finish and new signal grants wait. Repeating the last request, including the opposite heading, leaves both the deadline and traffic untouched. A reversal during amber or the protected green queues one change. Reselecting the committed axis cancels it. After amber, Busy holds green for at least 12 ticks and Rush Hour for 18. The simulation clock drives both timers. Neither direction needs a second swipe when the light goes green. A short waiting convoy can take the shared tunnel together if it fits the receiving block. Opposing traffic waits for rear clearance.

The last third of every World Tour car target shortens newly scheduled ordinary arrival intervals to 84% of their previous value. Gate clocks and dedicated wave intervals stay fixed. Tuning 23 allows more recovery between arrivals in seven Rush Hour bottlenecks. See the [balance review](SCORE_AND_DIFFICULTY_REVIEW.md).

On the 21 Bonus roads, traffic difficulty is selected in Settings. Normal retains the original arrival timing and clearance targets. Busy schedules incoming traffic at 1.5 times the Normal rate with one extra car in each opening queue; Rush Hour doubles the rate with two extra opening cars. Each opening is limited by the physical road capacity. Finite goals scale by the same rate, rounded to whole vehicles. Coastal Loop stays endless in all three modes. Changing the difficulty restarts the current neighborhood while paused. The selected mode and separate per-level best scores persist locally, and completing any mode unlocks the next neighborhood in its existing progression track. Existing records belong to Normal.

Play and an upward swipe both issue one upward command from the title. A fresh road that has not received a valid command has a three-second countdown. A successful swipe starts traffic immediately. Every stop has a pressure bar that grows with the number of stopped spaces while the crossing is free. At standard Bonus stops, five waiting spaces fill an empty bar in five seconds on Normal, four on Busy or three on Rush Hour. A lone car has five times as long. Stopped cars continue building pressure while a train or raised bridge prevents passage, including during the draining phase. Gate approaches have a larger fixed pressure budget throughout the cycle. Single-release mode pauses pressure during ordinary occupied crossings. Continuous Flow charges red queues on the perpendicular phase while green traffic moves through the crossing. Changing the light or encountering physical spillback pauses that charge until traffic can follow the new signal.

### Gridlock only · 1.37

Queue overload defaults to on. Settings stages the switch with traffic difficulty and controls. **Restart with changes** saves the selection and starts a fresh drive. Closing the sheet discards unapplied changes. World Tour and Bonus roads in both control modes use this rule. Daily drives inherit it at launch and hold it fixed until the player returns. Special dispatch missions keep their own loss rules.

With Queue overload off, an urgent queue can stay at 100% until a real release resets its bar. Warnings, stopped time, gate pressure, spillback, scoring and goals work as usual. Only genuine gridlock can cause a loss. Idle traffic can wait indefinitely and simple roads such as Market Corner cannot gridlock. Since 1.38 the options share city unlocks and passport stamps. Each has its own competitive records and daily clear history. Same-seed comparisons require the same loss rule, and playtest logs capture it.

### World Tour congestion · 1.36

On ordinary Tour approaches, five stopped spaces fill an empty bar in 7.5 / 6.5 / 6 seconds in Continuous Flow or 8.5 / 8 / 7.5 in Single Release, ordered Normal / Busy / Rush Hour. Milford Road, Guanajuato and Springfield get another 1.5 seconds at full load. Gate approaches add their fixed closure allowance. After six seconds, regular arrival intervals shorten by 8% on Busy and 14% on Rush Hour. Opening queues, timed waves, signal timings and the final rush remain intact.

The first warning comes at 15% on Tour roads and 50% on Bonus roads. A real release resets the served queue. The curb turns red at 75%. With **Queue overload** enabled, a full bar ends the run even during a timed closure. While a junction is physically blocked, ordinary pressure there pauses. Timed gate queues keep charging.

The short tick on a Tour curb is at 20%. If stopped queues at two distinct junctions reach that point, surrounding blocks become congested. The paired amber stripes mark the end of a slower stretch one space beyond an ordinary final crossing. Vehicles accelerate again past the stripes. Undivided through lanes can commit into a crowded block during congestion where the road layout permits it. Transfers, staged turns, the tunnel, reversals and crossovers keep their storage checks. Bumper spacing and conflicting reservations always apply.

**Rotary exits · 1.43.1.** When a Tour district backs up, each rotary exit has space for two cars or one van. Each approach checks its own exit before admitting a group or extending a green. A car already in the ring keeps its reservation until its rear bumper clears. Continuous Flow tries again automatically when space opens. The one-space southbound link in Twin Circles takes short vehicles only. Ordinary Swindon retains its original traffic mix.

Serving the queues until fewer than two junctions are above the mark restores free exits. With congestion active, a clear exit stays open at a target of one space per second on an ordinary street or two at a rotary. **Gridlock** still requires a stalled vehicle inside every junction, all playable vehicles stopped, no possible release and 12 consecutive confirmation ticks. Incoming vehicles outside the first queue cannot free a junction. No pressure threshold by itself can declare gridlock.

Each car or van banks 10 points after its rear bumper clears the final stop, plus up to 10 short-wait points and 5 for a Nonstop trip. One wait point decays every 30 stalled simulation ticks (0.5 seconds) to zero. The timer includes timed gates and spillback while the vehicle is in the playable queue. Since scoring version 3 a quick trip accumulates fewer than 120 stopped ticks across the whole trip. Every three consecutive quick finishes raise the next quick trip’s multiplier by one up to 4×. Multiply the entire trip including wait and Nonstop bonuses. A late finish pays 1× and resets the streak. All finishes on one tick use the incoming multiplier and any late finish on that tick resets the next tick. Only a civilian final clearance can advance or break a streak. Time between trips does nothing. Bonus roads and daily drives use the same rule. Special shifts keep separate scoring. Previous versions retain their records separately from the current personal bests.

A car uses one space unit and a van two, with five units per regular block and three per roundabout approach. A swipe releases the eligible group at each free crossing. Bumper spacing keeps cars safe if the next block fills. Full waiting queues get persistent amber curb marks, and amber preview underlines on free curbs identify releases that may overfill the next block. A stopped car occupying the intersection creates a visible amber blockage. Partial blockages can be cleared with directional swipes. Gridlock freezes the board only once every crossing is physically obstructed, all cars are stopped, and no swipe can release traffic. The result marks each blocked crossing red and explains the loss. Market Corner, Park Avenue, Bakery District, Harbor Drawbridge, Rail Yard and Hilltop Circle allow recovery from congestion. Downtown and Coastal Loop can develop cyclic deadlocks. Clear a target to unlock the next level. Swipe up anywhere to restart or advance, sending the first eligible northbound groups. Coastal Loop remains the endless high-score run. Old Town, Garden Bend and Crescent Circle retain their independent unlock track within the six chapters.

## Phone interaction

Every gameplay touch starts from any comfortable thumb position. Cardinal and projected diagonal swipes are accepted. The travel threshold is 24 logical units. A short drag previews all affected groups. The opening swipe instruction can suggest a shared release before traffic starts. A single contact commits one global command. Taps, cancelled touches and additional fingers cannot release traffic. The root pause sheet includes a Sound action that toggles and saves immediately. Pause responds to a confirmed tap and a drag beginning at the icon can still send traffic. The pause menu offers Continuous Flow, traffic difficulty, unlocked levels, sound, haptics and reduced motion. Pause on focus loss and resume explicitly. The camera frames all of the playable queues in portrait.

Version 1.1.0 implements the user's simplified global-control mechanic and replaces the earlier intersection-specific Green Wave scoring. The original proposal remains available for context. Targets and arrival intervals are subject to human playtesting.


## Player feedback, replay and return visits · 1.11

**Street feedback · 1.42.0.** The road HUD shows car progress, score, streak multiplier and selected axis. Three ticks show progress toward the next tier. A white mark shows when the Tour’s final rush begins. Before play, the header holds the swipe direction and countdown. During a phase change the axis icon carries a small amber arc. The road arrows are the only phase signal in the street. Barriers and moving obstacles show closures.

The queue line follows the projected curb and widens at warning. Three diagonal hatches mark the critical final quarter. A short stripe alongside a waiting priority vehicle shrinks with its remaining bonus time. On release the car icon can brighten while the queue line clears. Points accumulate in the header, with a brief underline for a new record. Arcade objectives attach to the header. In Specials, the opening legend clears when play starts. Dragging reveals route details and the dispatch status. A rejected dispatch or go-around temporarily uses the count field. See [Quiet streets](QUIET_STREETS.md). Traffic tuning 29, scoring version 4 and the save format are unchanged.

A nonstop trip counts a vehicle that clears at least two intersections without stopping after its rear clears the first one. Waiting before its first crossing is allowed. Count every qualifying final clearance once on all boards, difficulties and controls. Award five extra points per Nonstop trip. The HUD shows points alongside car targets. Results show the score breakdown and compare consecutive same-seed attempts, including failures. Completed-run nonstop records are kept independently by board, mode and difficulty. They give a second goal after a first clear, without requiring a high score for progression.

Results show progress toward the goal, the failed road or network blockage, a record comparison, and the named next district. Swipe up retries with a fresh seed or advances. Same seed is a tap that restores the finished seed with its opening countdown. Identical decisions at the same ticks reproduce the run. The result keeps the frozen gameplay camera. View scene collapses the results sheet so the player can inspect the traffic and the failure cause.

The title holds the selected board until a swipe or Play tap. Pause opens one bottom sheet with Run, Tour, Bonus and Settings tabs. Pull down or tap outside to dismiss it. A dismissed result reveals the frozen scene. Upward swipes on results retry or advance. The failed approach stays visible for 0.48 seconds before the sheet opens unless Reduced Motion is on. Sound, haptics and reduced motion apply immediately. Confirm a new difficulty or control mode to restart, or cancel to preserve all active traffic. Score version 3 preserves earlier records separately.

Tour → Cards shows the selected landmark, Visit on first clear, Local on meeting the stop’s target during a clear, Gold from the record for this control and difficulty, and Rush for any Rush Hour clear. All remain local. A wave trip uses the road the car entered on, even after a turn. A safe closure has no critical queue on any affected approach when the barrier finishes draining. The Tour daily rotates the original 48 cities with a 17-day-index step and schedule version 1. Each Normal daily uses its own dated record. The last seven calendar days show clears with either control. No missed-day penalty applies.

Today's drive unlocks after Market Corner, picks an unlocked Park Avenue or Bakery District from the local calendar date and stores the date's seed and layout. Traffic stays at Normal density, with the selected control mode. A daily clear earns a dated stamp. Records for the two controls are independent. A run keeps its date through midnight or suspension. Both daily types and Specials detach the ordinary town and retain its live model in memory. Return restores the title, frozen road or results, including a queued switch, replay history and weather clock. This hold ends when the app is closed. All progression data is local.


## Atmosphere choices · 1.12

Pause → Time & weather selects Morning, Day, Sunset or Night and Clear, Overcast, Rain, Snow or Fog independently. Auto varies the presentation with each new traffic seed. A manual change updates the current town immediately while time is paused and is remembered locally. Both selections can be applied to any neighborhood and any difficulty or control mode. Weather is a visual variation at this stage, so acceleration, safety, gate timing, pressure limits, difficulty and point records remain consistent.


### Live World Tour conditions · 1.35

The city switch is opt-in, persists locally and covers all 48 destinations and their Tour dailies. The selection is independent of the daily schedule. A city preview waits 450 ms before requesting conditions, so a fast sequence of swipes can skip intermediate requests. Starting immediately bypasses that delay. The road can start before the network responds. A response only updates the matching scene. During driving the game holds that reading. The next start, resume or visit to Time & weather checks freshness and recalculates daylight. The clock in the open sheet updates each minute.

The service requests the course’s latitude and longitude, automatic time zone, current weather code and daylight flag, and local sunrise and sunset as Unix timestamps. It computes the destination clock from the UTC instant plus the returned offset, including fractional hours. The first two hours after sunrise use Morning, the last hour before sunset uses Sunset and the remaining daylight uses Day. Night applies outside sunrise to sunset. Without solar events the service uses the daylight flag.

| WMO codes from [Open-Meteo](https://open-meteo.com/en/docs) | Game preset |
| --- | --- |
| 0, 1 | Clear |
| 2, 3 | Overcast |
| 45, 48 | Fog |
| 51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82, 95, 96, 99 | Rain |
| 71, 73, 75, 77, 85, 86 | Snow |

A city’s sample is usable for 15 minutes from the provider timestamp, within its local calendar day. Requests time out after six seconds. Invalid or unavailable readings use the saved manual or Auto settings. The service waits at least 45 seconds before retrying a failed city. It holds responses in memory only. Switching off Live restores the player’s settings. Selecting any manual or Auto preset also leaves Live. Fictional locations never request weather. Traffic, score, replay and queue clocks remain independent of lighting and weather.

## Experimental routes · 1.15

Version 1.15 introduced seven independently selectable finite routes, with Spiral Terrace added in 1.16. All eight appear in the five-chapter picker in 1.18. Their records use appended level IDs and remain separate from the City route and Side streets. Clear and retry use the existing swipe and same-seed controls.

| Route | Normal goal | New decision |
| --- | ---: | --- |
| Terminal Loop | 36 | The same car needs up, right and down greens as its route bends around a terminal. |
| Skyway Exit | 36 | Drain a raised approach into a surface stop while traffic passes below it. |
| Highway Merge | 36 | Meter the curved ramp and leave storage on the common receiving lane. |
| Express Exit | 36 | Read exit-bound car tags and clear the selected branch before the head car blocks the shared road. |
| Garage Rush | 36 | Prepare for waves of three, five or seven departures from the garage. |
| Tram Avenue | 42 | A single tram closes and reopens two crossings in sequence. |
| Incident Response | 36 | Anticipate a lane closure and clear a route for a police escort or tow truck. |
| Spiral Terrace | 50 | Follow a convoy through two ground-level intersections, a climbing half-turn ramp and two upper-level intersections. |

A road may assign a distinct logical swipe direction at each stop. Automatic transfers at the highway merge and fork reserve a full vehicle interval and carry its identity and motion into the receiving lane. A fork destination is seeded when a vehicle is created. Service vehicles do not contribute to the ordinary clear target. A timely tow can shorten the six-second closure to two seconds after arrival, bounded by the original deadline. New Rush Hour routes charge ordinary stopped spaces against a 720-tick budget and certain arrival streams have stronger waves. Automatic transfer and timed obstacle approaches have larger fixed budgets. The same queue pressure and safe reservation rules apply throughout the interruption. All timing remains deterministic.

Spiral Terrace in 1.16 adds four independently reserved crossings across two elevations. The same convoy changes its nominal direction from northbound to southbound as the ramp bends and climbs 3.2 world units. Continuous Flow serves both vertical stops on the selected phase. Single release uses the actual approach direction at each stop. Upper and lower streets can move simultaneously even where their projected paths overlap.

## Special dispatches · 1.21

Specials opens three optional shifts from the title or Levels. Each has a distinct finite manifest and an active-time deadline. Every swipe authorizes a single dispatch. The player's road control preference carries back into the suspended road drive when they return to town.

| Shift | Swipes | Mechanics |
| --- | --- | --- |
| Canal Steps | Up lifts boats; down lowers boats | Three usable chamber spaces; barges use two. Group ready boats in FIFO order. The lock holds its water level between cycles, and repeated trips in the same direction need an empty return. Gates close before the change of level. |
| Pine Pass | Up parks a local; left releases a freight; right sends or retrieves the local | Two-car locals fit the passing siding; four-car freight uses the main line. Section reservations stay locked until the tail clears. Early signals avoid braking and recovery delay. |
| Beacon Field | Right releases a departure; up reserves an arrival | Aircraft follow a moving approach and a runway calendar. Heavy departures preserve an additional wake interval. Missed approaches fly a new circuit, retaining the same aircraft identity. |

All special vehicles earn ten points for completing, up to ten for limited avoidable delay, and five for a shift-specific achievement. Each full second of avoidable delay costs one wait point. A completed shift records its score for that difficulty. Specials use fixed seeded manifests, independent score records, and the same pause, weather and input systems. Time expires only after processing final clearances on that tick. See the [special dispatch implementation and tuning](SOL_SPECIAL_DISPATCH_PLAN.md).
