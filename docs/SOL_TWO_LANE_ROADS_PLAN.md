# Two-lane streets for Gridlock

**Implemented in 1.19.0 · original proposal against 1.18.0, tuning 20, commit b1ad16f**

The implementation uses right-hand lanes spaced 1.44 units apart, a 9.2-unit link at Station Square, and two seeded half-rate arrivals for the southern entrance. The six-chapter route and both original control modes are integrated. See the [release verification](RELEASE.md) for results.

Build two new neighborhoods. Start with an ordinary two-way street where oncoming cars pass each other on the same green. Then give players two lanes approaching together, each committed to a different turn. Keep the existing one-thumb control. **Swipe the way the cars are approaching. The lane tells you where they will go.**

The interesting decision comes when one exit fills. The other lane keeps moving, so the player can hold that green a little longer or switch to empty the downstream block. Teach this through the road layout. Leave the existing 19 boards intact.

![Three diagrams showing oncoming traffic, paired turns, and a full right exit](review/two-lane-movements.svg)

*Top-down design study. Mint paths explain movement here. In play, keep the isometric camera and the center of each intersection clear.*

## 1. What to borrow from real streets

| Research | How to apply it in Gridlock |
|---|---|
| The [California Driver Handbook on markings and turns](https://www.dmv.ca.gov/portal/handbook/california-driver-handbook/navigating-the-roads/) distinguishes opposing traffic with yellow lines and same-direction lanes with white. It shows how lane position guides a turn. | Use right-hand traffic throughout. Put one warm yellow divider on a two-way street and a white divider between parallel turn lanes. Put a small painted arrow in each dedicated lane before the stop. |
| The [FHWA guide to signal phasing](https://www.fhwa.dot.gov/publications/research/safety/04091/04.cfm) explains why opposing through movements can run together and how protected turns avoid conflicts. | Pair straight paths on opposite sides. Introduce paired turns at a T with no oncoming arm. Stop cross traffic for both turns. Avoid asking players to judge gaps. |
| [Eclipse SUMO’s network model](https://sumo.dlr.de/docs/Networks/SUMO_Road_Networks.html#requests) represents lane connections and identifies which movements conflict inside a junction. | Give each allowed path an entrance, an exit and a list of paths safe to run beside it. Let the renderer, simulator and swipe preview share those definitions. |

These are simplified game rules. Keep the scope to fixed lanes, protected movements and two signal axes. Defer changing lanes, turning on red, choosing a car’s destination and left turns through an oncoming stream. No extra buttons or intersection selection.

## 2. What the current game actually does

I ran a headless Godot 4.7.2 audit over all **19 boards, 57 junctions and 101 road visits to junctions**. At each junction I compared the logical input headings returned by `direction_at()`. None had two visits with the same heading or a pair of opposite headings. The existing highway and fork handle special transfers, and Spiral Terrace shares a green across different stops. The new behavior needs to work at one shared stop.

A dispatch-only probe on fresh Market Corner instances used seed 1725, Normal, with three cars in the first lane and one in the second. I changed only the second stop’s input heading in memory before swiping. This tested selection before any motion. It did not test turning geometry or playability.

| Queue headings | Input | Observed in 1.18 | Required on the new layouts |
|---|---|---|---|
| North, north | Flow up | First lane only | Both eligible lanes |
| North empty, north occupied | Flow up | No grant | Second lane |
| North, south | Flow up / down | Only the named direction | Both directions on either swipe |
| North, south | Single up / down | Only the named direction | Preserve that behavior |
| North, north | Single up | First lane only | Both waiting groups, once |

In [Traffic](../scripts/traffic.gd), `road_at()` returns the first match. `swipe_candidates()` tries the opposite direction only when the first group is empty. `_grant_groups()` creates one reservation per crossing, and `_clear()` assumes everyone in it shares a lane and clearance point. Combining all cars into one list would retire vehicles against the wrong stop. Fix the reservation model before adding art.

## 3. Two playable pilots

### A · Maple Street · stable ID 19 · preview `--level=20`

One four-way intersection where two ordinary two-way streets cross. All traffic goes straight. In world coordinates north is −Z and east is +X. Northbound cars run on the east half, southbound on the west half, eastbound on the south half and westbound on the north half. Give each of the four entrances its own queue and its own stop line. The junction counts once.

- Start with cars visible in both vertical lanes, then build a horizontal wave. First lesson in Flow reads **“One green moves both ways.”** In Single Release use **“Swipe the direction cars are facing.”**
- Put a corner grocer and houses behind the sidewalks. Keep the near corners low so the player can see both stop lines past a van. Continue divided pavement off every edge.
- Try a Normal goal of 24 cars. This is a short introduction to reading an axis. All trips have one stop, so hide the Nonstop target here.

### B · Station Square · stable ID 20 · preview `--level=21`

A one-way two-lane street comes up from the south to a two-way east–west main street. At **A**, the left lane bends west into the farther lane. The right lane bends east into the nearer lane. No street continues north at A. A station forecourt closes that edge and makes the T legible. Leave space for a second signal **B** to the east where a single northbound street crosses the main street.

| Signal | On a vertical green | On a horizontal green |
|---|---|---|
| A · T | North-left → west and north-right → east together, subject to independent exit space | Eastbound through → B and westbound through → west exit |
| B · crossing | Northbound through only | Eastbound through → east exit and westbound through → A |

First prove the two turns with empty exits in a test fixture. Add B to the playable board so the right turn has consequences. Try 8–9 world units between centers, then derive usable storage from actual clearance and stop positions. Target three to five queued units on the eastbound link, with enough space for a van. Try 36 cars on Normal.

**Teaching sequence**

1. Open with a car in each turn lane. “Swipe up to send both turns.” Both cars finish their turns under the same grant. The eastbound car reaches the stop at B.
2. The next wave fills the eastbound block if the vertical green stays on. Keep the left lane running. Show a short amber bracket on the right exit and highlight the eastbound queue at B. Use “Clear the right exit →” the first time.
3. Swipe right. B drains and A admits eastbound through traffic only as room opens. Swipe up when there is space. The right lane moves again. In Flow, left also selects the horizontal axis and down selects the vertical axis.
4. Reward anticipation using existing Nonstop scoring. A player who switches to horizontal just after committing the turns can carry the right-turning car through B without braking to a stop. Keep the original point value.

**Later variation** — Reuse the same machinery for a one-way approach whose left lane goes straight and whose right lane turns. A through car can continue on the vertical green while the turning car encounters a horizontal stop. Build this only after both pilots pass.

## 4. Input and feedback contract

| Situation | Continuous Flow, default | Single Release |
|---|---|---|
| Up or down on Maple Street | Keep both north and south green for current and future arrivals | Up releases north once. Down releases south once. |
| Up or down at Station Square | Both northbound turn lanes and northbound traffic at B are eligible on either swipe | Up sends eligible groups from both lanes and B. Down has no northbound effect. |
| Left or right | Both horizontal directions at every signal | Only the named heading at every signal |
| One exit lacks room | Admit the other lane. Recheck the held lane every tick while its axis stays green. | Admit the other lane. A held group needs a fresh matching swipe once space opens. |
| A car is already turning | Finish the turn. Apply the selected axis at its next actual stop using the new heading. | Finish the turn. Require the corresponding swipe at the next actual stop. |

A change of green stops new admissions on the old axis immediately. Committed cars finish safely. In Flow remember the latest requested axis while cars drain. In Single Release preserve the existing busy-crossing behavior for conflicting swipes. Another free crossing can still respond to the same swipe.

Keep drag preview, available highlights, assist and the eventual grant in agreement. Preview each eligible lane at its stop bar. If two lanes go at one junction, use one sound, one pulse and **“2 lanes”**. If more than one junction responds, retain **“2 crossings”** or the actual count. Do not double-count a crossing for a combo, haptic or replay command.

## 5. Build order and acceptance criteria

### M1 · Represent the street, its lanes and its paths

- In [Traffic](../scripts/traffic.gd) keep each queue ordered by vehicle progress. Add opt-in definitions for a street surface, its lane centerlines and the junction footprint. A movement connects one incoming `(lane, segment)` through the footprint to one outgoing lane. Store its ID, incoming heading, outgoing heading, path, stop and rear-clearance distances, receiver and compatible movement IDs.
- Use stable IDs and ordered arrays. Build a lookup from crossing and incoming heading to **all** matching movements. Keep `road_at()` only for unambiguous legacy calls. Validate unique sources, legal exits, matching tangents, symmetric compatibility and finite geometry when loading a board.
- For each new crossing allow exactly the pairs in §3. Reject all other pairs by default, including paths that share an exit. Axis membership alone never proves safety. Keep merge, fork, rotary, overpass and timed-gate rules on their existing paths.
- Give each turn an arc-length path with tangents aligned to the actual entrance and exit. `_add_turning_road()` changes headings between stops. Here the bend lies **inside** a stop’s protected area. Use the same path for position, yaw, braking, clearance and the van’s longer body.
- Supply explicit corners for the new footprints. `crossing_corners()` currently divides by the cross product of the first two normals. Opposite or parallel lanes make that denominator zero. Draw the T without a phantom northern arm.

**Pass when** both fixtures load in any lane declaration order, all paths connect without a visible jump, and a swept car and van stay on asphalt and out of every compatible neighbor’s path. Include a stationary vehicle waiting at each red stop in the clearance tests.

### M2 · Dispatch compatible groups in one tick

1. Add a read-only planner that returns per-lane grants and reasons for holds from one snapshot. Use it for `available()`, previews, `swipe()`, automatic green follow-up and [GapPolicy](../scripts/gap_policy.gd). Preserve the old single-lane result for existing boards.
2. Enumerate eligible incoming headings, then every matching lane. Skip empty lanes independently. Check gates, existing commitments, compatibility, distance to the stop and receiver space. In Flow apply the existing close-follower rule to each lane, including a partner arriving after the first lane started.
3. Keep one active phase per physical crossing with a list of independent lane reservations. Each holds its own lane, segment, ordered cars and clearance. Migrate all `owners` readers and test fixtures together or provide an adapter for the original single reservation. Never mix car lists from different lanes.
4. Commit the snapshot in stable crossing and movement order. Grant a car at most once per tick. Return distinct junction count from `swipe()`. Emit one release event per admitted lane, including its actual heading, count and pressure rescue. Preserve one player command.
5. In `_clear()`, retire each lane’s cleared prefix independently. A short right turn can finish before a long left turn. Wait for the last committed rear bumper before admitting a conflicting stream. Allow compatible late arrivals while their green holds.

**Pass when** all dispatch cases in §2 work in real geometry. Repeat with reversed lane order, one empty lane, one van, a late arrival, a switch halfway through a turn and rapid alternating swipes. Verify no axis starvation after switching.

### M3 · Give shared exits real storage

- A right turn at A and an eastbound through car at A enter the **same physical queue** at B. Use a single ordered receiver for that link. Both the left turn and westbound through movement also share the west exit, including the visible stretch after scoring. Two independent arrays drawn on top of each other would let cars overlap.
- Extend `_receiver_has_space()`, `_reserve_transfer()`, `occupancy()`, `_move()` and `_clear()`. For the new shared links, admit the longest front-to-back prefix that fits. Book capacity for cars already traveling into the link. A car uses one unit and a van uses two. Check actual tail position, braking room and the curved following gap as well as unit count. Never skip a van to fill a one-unit hole.
- Count reserved space once. Release it on transfer into actual occupancy. Until handoff, the leading car on the receiver constrains the following car across the seam. Do not assume a downstream grant frees its full queue instantly. Keep the existing spillback behavior elsewhere.
- Preserve vehicle ID, tint, speed, route history and interpolated positions across the handoff. Transform both `front` and `previous` into receiver coordinates. Update `previous_stops` and `stopped_between`. No spawn, duplicate stop or score at an intermediate handoff. Score once when the rear clears the final real junction, then maintain spacing to the offscreen despawn.

**Pass when** a full right exit leaves the left turn moving, B can drain the link, and the held lane resumes under the proper control rule. Test a one-unit gap with a van waiting, alternate through and turning feeders, and replay a switch with a van straddling the handoff. Account for every vehicle and every reserved unit on every tick.

### M4 · Preserve fair pressure and explain a hold

- Keep a pressure meter per waiting lane and stop. Reset only the lane that actually gets a grant. A full exit that prevents service still charges for stopped cars even if its partner is moving. Never charge a car in two queues. Preserve the existing pause for a requested green waiting on prior commitments, and Single Release’s pause while a conflicting reservation clears. Timed closures still charge.
- Update `pressure_active()`, `spill_risk()`, `relief_direction()` and `_check_gridlock()` to inspect each reservation. A full exit holding cars behind a stop line is a queue. A physical backup requires a stalled body inside the box. Count a junction once, even with two stalled lanes. A moving partner, legal swipe or pending automatic recovery rules out gridlock. Keep the existing confirmation windows and separate overload loss.
- For a blocked right turn, route hints and [GapPolicy](../scripts/gap_policy.gd) to the receiver at B. Rank the useful relief swipe above repeatedly selecting the blocked approach. In [Main](../scripts/main.gd) and [HUD](../scripts/hud.gd) update `_swipe_status()`, `_attempt()`, `_draw_pressure()`, `_draw_available_groups()` and `_multi_hint()`. Remove assumptions that an occupied junction has no other legal movement.
- Log the movement, receiver, hold reason and wait duration through [PlaytestSession](../scripts/playtest_session.gd) on change of state. Keep records comparable across both controls.

**Pass when** five stopped units under normal charging still overload in 5, 4 or 3 seconds on Normal, Busy or Rush Hour. A stalled right lane can overload even if left keeps flowing. A single blocked lane never causes a false gridlock. Replay the existing Downtown deadlock and gate tests.

### M5 · Make the street readable on a phone

- [Town](../scripts/town.gd) currently paints 1.56 units of asphalt plus sidewalk per route. Draw one continuous surface with curbs only on its outer edges. Start with lane centers at ±0.64 units and a 2.56-unit asphalt width. Allow extra width and corner radius for swept vans. Clip dividers at the junction and place stop bars only on incoming lanes.
- Keep the white divider solid near the turns. Use one left arrow and one right arrow painted upstream, plus a small matching curb sign visible when both lanes are full. Give opposite lanes simple forward cues. Use stop-bar shape and brightness for the selected green and a striped amber edge for a held exit. Keep pressure bars beside the outer curbs, clear of cars and each other. No arrow cluster in the intersection.
- Update `fit_board()`, [Streetscape](../scripts/streetscapes/streetscape.gd) and [NeighborhoodArt](../scripts/streetscapes/neighborhood_art.gd) for the wider pavement and turn envelopes. Bake both scenes with [the scenery tool](../tools/bake_scenery.gd). Preserve close framing. Spawn full-size traffic beyond the viewport and keep pavement continuous through all screen edges.

**Pass when** both turn destinations and the blocked lane remain identifiable with full queues, in both thumb layouts at 375×667, 390×844 and 430×932. Check each time of day and weather, especially night rain and snow. Capture the same seed empty, full, turning and draining. Review the GitHub Pages build locally, then reserve a real iPhone legibility check for a human playtest.

### M6 · Tune, integrate and ship together

1. Start the pilots as isolated fixtures. Before making them selectable, append the IDs, level names, goals, entry lengths, crossing counts, layouts and arrival intervals. Audit every level-indexed table. Never insert into an array keyed by existing board IDs.
2. In [ArrivalDirector](../scripts/arrival_director.gd), budget arrivals by street entrance. Start Maple Street with four staggered sources. Give the southern entrance at Station Square one seeded stream split roughly 50/50 before cars appear. Put one car in each opening lane. Rotate surges over actual external sources only. Receiver lanes cannot generate new traffic. Keep old seeds unchanged.
3. Keep both pilots open under [LevelRoute](../scripts/level_route.gd)’s existing access rules. The five current pages hold only 20 boards. For 21, use explicit chapter lists with at most four rows and a chapter title flanked by previous/next buttons with 48-point targets. Derive order, page, row, preview and next destination from those lists. Replace the HUD’s modulo row calculation. Proposed order preserves every old board’s relative position.

   | Chapter | Stable IDs in order |
   |---|---|
   | Basics | 0, 1, 8, 9 |
   | Lanes | **19**, **20**, 13 |
   | Roads | 14, 17, 12, 18 |
   | Timing | 2, 15, 11 |
   | Pressure | 16, 5, 10, 4 |
   | Finals | 6, 3, 7 |

4. Keep save keys, previous unlocks, old daily schedule, replay seeds and endless mode intact. Share a Nonstop eligibility check between Main and [DriveRecords](../scripts/drive_records.gd) so Maple Street never advertises an impossible record. Update route, reward, preview, save-loading and progression tests, including a 1.18 save with partial progress. Confirm 20 finite boards plus one endless.
5. Treat names, geometry, targets and placement as starting hypotheses. If Station Square proves harder than the existing merge and fork, move it after Express Exit before release. Compare matched runs first.

## 6. Verification checklist for Sol

- [ ] **Before changing Traffic**, capture baseline traces for all 19 boards × 3 difficulties × 2 controls with seed 1725 and a fixed command tape. Afterward compare the same 114 runs for vehicle order, grants, pressure, outcomes, scoring and Nonstop. Ignore only additive telemetry. Keep the pre-change tape fixed.
- [ ] Add `tests/two_lane_test.gd` for §§2–5. Exercise every pair of movements, including two unrelated paths with the same exit, held turns, late arrivals, opposite swipes, simultaneous grants at A and B, deterministic replay and offscreen cleanup.
- [ ] Extend [endurance tests](../tests/endurance_test.gd) to compare oriented bodies across all pilot lanes every tick, including stopped neighbors, merged tails and cars already scored. Check for nonfinite transforms, clipping, stale reservations, cap overruns, lost IDs and duplicate points. Require zero failures.
- [ ] Run [policy tests](../tests/policy_test.gd) on both boards, both controls and all difficulties with 20 seeds per combination, one decision opportunity every 45 ticks. Proposed initial target is at least 18/20 informed clears per combination. Run idle, one-axis-only and fixed alternation separately. Idle and one-axis play should lose to visible overload. On Station Square, compare blocked time and Nonstop counts for anticipatory versus late switching. Confirm tuned results on fresh seeds.
- [ ] Run the full [repository test sequence](../README.md), including both progression modes, chapter navigation, touch layouts, conditions, scenery, scoring and web smoke tests. Save the comparison CSV and screenshots with the release review.
- [ ] Human check before broad rollout. Without explaining controls, watch whether players predict both directions, send both turns with one swipe and recover the blocked right exit. Record the first mistaken swipe. If players swipe toward the destination, adjust the approach markings and teaching line first.

**Decision to ship** — Both pilots must be readable with one thumb, preserve previous runs and clear all safety and accounting checks. The audit above describes the current game. The new layouts, difficulty targets and player comprehension remain untested until implementation.
