# Gridlock · Return roads, highways and street incidents

**Level variation review and execution plan for Sol**

Gridlock 1.14.0 · tuning 18 · Godot 4.7.2 · reviewed at `e624aff`

**Status** · Seven playable prototypes implemented in 1.15.0. Open Roads or More from the neighborhood picker. Version 1.16 adds Spiral Terrace as an eighth prototype, with intersecting traffic networks at both elevations connected by a rising half-turn. Existing progression tracks retain IDs 0–10. Human evaluation of the new layouts remains pending.

| Implemented | Playable prototype |
|---|---|
| Per-stop directional routing | Terminal Loop |
| Elevated crossing and dedicated descending road | Skyway Exit |
| Visible garage departure waves | Garage Rush |
| Shared-lane merge with fair admission | Highway Merge |
| Seeded shared exit fork | Express Exit |
| Sequential timed closures | Tram Avenue |
| Police escort and tow-shortened closure | Incident Response |

The core prototypes complete the initial implementation sequence. The optional full-lap airport circuit, school crossing, street sweeper and two-garage stadium variant remain follow-up experiments. Express Exit gives both branches controlled stops so both contribute to the finite goal. Garage Rush uses a scheduled wave with a larger burst in Busy and Rush Hour. A comparison with matched steady demand and further human difficulty calibration are pending.

## Recommendation

**Let a player recognize a group they sent away and catch it on its way back.** Swipe up to send three cars past a terminal. They sweep around the apron. While they travel, a taxi queue builds on the far side. Switch to horizontal early enough and the three cars glide past the taxi stand. Switch back to vertical and the first group comes home just as the next group leaves. One thumb, three decisions, one visible payoff.

Then introduce an elevated expressway whose exit can back up onto the deck, a garage that sends cars out in waves, and a police escort that rewards clearing a path in advance. Each changes **what the player looks at before swiping**. Test each in isolation before combining two.

| Priority | Question the player learns to ask | First proof | Main risk |
|---|---|---|---|
| P0 · Return road | Where will these cars need green next? | Follow one group through a change of axis and back | A curve makes the swipe ambiguous |
| P1 · Flyover and off-ramp | Is there room for that wave to come down? | Drain the exit while traffic passes freely underneath | A bridge hides a critical bar |
| P1 · Garage | Can I make room before the doors open? | Predict a burst from a visible source | A car appears from nowhere |
| P2 · On-ramp | Which gap can I use without starving the ramp? | Merge two queues onto one shared lane | Global green gives two cars the same space |
| P2 · Police and incidents | Can I get help there sooner? | Escort, then optional tow-assisted clearance | An arbitrary interruption decides the loss |

## Review of the eleven neighborhoods

The visual identities already do useful work. In portrait, the stadium leaves the long bend easy to follow, the lodge frames the climb, and the ferry and train visibly explain why traffic stops. Keep the close camera, sparse road paint and large landmarks. The bigger opportunity lies in **where a vehicle can go after its first crossing**.

| Neighborhoods | What changes today | Opportunity |
|---|---|---|
| Market Corner | A single conflict teaches the two phases. | Keep this as the baseline for learning and readability. |
| Park Avenue and Garden Bend | Both have one northbound route serving two crossings and an eastbound street at each. The bend changes travel time and sightlines. | Make a later bend change which green a car needs. |
| Bakery District, Hilltop Circle and Crescent Circle | All three use the rotary as a final crossing. Hilltop raises traffic onto a terrace. | Give a curving journey another decision beyond the turn. Let traffic pass **under** a raised route. |
| Downtown and Coastal Loop | Identical four-road crossing order. Queues can block one another around a cycle. Individual cars travel through two junctions and leave. | Let an individual car double back into view. Keep a finite destination. |
| Harbor Drawbridge and Rail Yard | One gate or a synchronized pair. Players can anticipate interruption, hold upstream traffic and manage pressure during closure. | Vary the order, location or duration of disruption through player action. |
| Old Town | A straight, skewed three-stop boulevard crosses alternating side streets. Crescent Circle shares its route order with different geometry and final clearance. | Use the boulevard as a reference for comparing a turning three-stop trip. |

Across the current layouts, a road has one logical direction and its cars follow its ordered crossing list. A bend changes the car's physical heading. Its next green still comes from that single road direction. The town also continues scored cars along scenic exit paths. Any road that can affect traffic again needs to stay in the simulation. [Traffic model](../scripts/traffic.gd) · [Town renderer](../scripts/town.gd) · [Current design](GAME_DESIGN.md)

### What a fixed rhythm can clear

I ran **330 simulations** against the packaged 1.14.0 model. The fastest fixed rhythm cleared every finite Normal trial. The same rhythm struggled on Rush Hour, especially at the rotaries. On Rush Hour, Old Town cleared 5/5 and Crescent Circle cleared 0/5 with **both** fixed rhythms. Their shared crossing order makes this a useful comparison, though geometry, arrivals and goals also differ.

| Continuous Flow strategy | Normal finite clears | Rush Hour finite clears | Coastal Loop survival, Normal / Rush |
|---|---:|---:|---:|
| Alternate up and right every 0.75 s | 50/50 | 29/50 | 0/5 · 0/5 |
| Alternate up and right every 1.5 s | 48/50 | 25/50 | 2/5 · 1/5 |
| Existing pressure-aware policy every 0.75 s | 50/50 | 50/50 | 5/5 · 5/5 |

**Reproduce** with `Traffic.new(seed, level, difficulty, true)`, levels 0–10, seeds 8201–8205, Normal and Rush Hour. Start at tick zero. Before each step, alternate NORTH then EAST every 45 or 90 ticks, or call `GapPolicy.choose` every 45 ticks and pass the return value to `swipe`. Step and drain events until clear, loss or 9,000 ticks. Count reaching the cap alive on Coastal Loop separately. These five seeds per condition measure sensitivity to timing. Player enjoyment and comprehension need observation. [Benchmark harness](../tests/policy_test.gd) · [Policy](../scripts/gap_policy.gd)

**Design implication** · Keep Normal approachable. Reward people who read the traffic with a visibly smoother trip. On Rush Hour, make the better move depend on the approaching wave. A higher spawn rate alone already punishes a fixed rhythm.

## 1 · First experiment — a return road

Use a small isolated test scene with three distinct controlled stops on one continuous road. The diagram follows a car's journey and shows the **approach at each stop**.

```mermaid
flowchart LR
    Entry[From offscreen] --> A[Up at A]
    A -->|Long turn| B[Right at B]
    B -->|Long turn| C[Down at C]
    C --> Exit[Rear clears and scores]
```

| Moment | Continuous Flow | Single release | Visible response |
|---|---|---|---|
| Group enters A | Either vertical swipe | Up | The front cars enter the sweep together. |
| Cars roll toward B | Horizontal can be selected early | Right once the group is eligible | The far curb turns green in Flow. A late switch makes brake lights and a growing queue visible. |
| Group returns at C | Vertical serves C and new arrivals at A | Down serves C, up serves A | The returning cars pass the outgoing group. Each earns 10 only after its rear clears C. |

**The choice.** Give B competing vertical traffic. Going horizontal early protects the returning group but can leave a waiting van on red. Staying vertical serves that van and sends more cars toward B. Vary the gap between groups using the existing seeded stream. Build paired traces where the best first move differs because one queue is fuller. A U-turn with only up and down stops would let one held green serve the entire trip.

**Teaching.** Use two broad turns around one low, recognizable landmark. Keep each stop on a straight tangent with one arrow before it. Maintain the same vehicle colors and spacing through the sweep. At the first bend show “Next green · left/right” in Flow or “Swipe right at the far stop” in Single release, once and only when actionable. Reuse the nonstop cue for an uninterrupted trip. Opt the prototype into the display via `Main.shows_mastery` and use isolated results. The saved record in `DriveRecords.record_clear` currently covers only Park Avenue and Bakery District. A missed catch remains recoverable through normal pressure rules.

**Sol's first change set**

1. Add a per-stop direction lookup in [traffic.gd](../scripts/traffic.gd), defaulting to `Road.direction` for every current route. Keep physical yaw and pitch derived from `world` and `heading_at`. Commit the next segment when the rear clears its current reservation. Swiping mid-bend changes the selected phase globally. Cars steer themselves.
2. Resolve each stop to its lane, segment and authored direction. Audit `road_at`, `candidates`, phase availability, grant events, automatic followers, `spill_risk`, `relief_direction`, pressure and policy selection. A release at A can no longer assume the same swipe drains B. Keep one snapshot per command. For this experiment reject repeated crossing IDs on a route and ambiguous same-direction inputs at one crossing. Current `crossings.find` and first-match lookup cannot distinguish them.
3. In [main.gd](../scripts/main.gd), [hud.gd](../scripts/hud.gd) and [town.gd](../scripts/town.gd), align previews, rejected swipes, curb greens, painted arrows, urgent hints and loss advice with the stop lookup. Keep cardinal and projected gestures global. Preserve the current 24-unit thumb threshold. Avoid arrows inside the junction.
4. Extend `Road.shape` with explicit turn controls and ordered arc-length offsets. Sample the path through each stub in travel order. A nearby return leg can fool a global closest-point search. Derive storage from usable bumper clearance and the larger curved following gap. Check the longest van through each bend and against the opposite leg.

**Pass before adding another mechanic.** A held vertical green sends the group through A and stops it at B. Selecting horizontal before arrival lets it roll through B if clear. Clearing C can also release A in Flow. Single release requires up, right, down in order. A blocked B can spill back to A and recover. A car earns one final score and at most one nonstop credit. A replay reproduces the same grants, braking points and result. Compare both traces with the existing straight three-stop route.

**Later option — one full lap.** After the shared merge and fork work, try an airport pickup circuit. Cars with a suitcase roof mark pass the terminal once, circle the block and take the exit on their second visit. The mark disappears at pickup. The player must leave space for returning cars to merge with new arrivals. Track route position separately from physical crossing ID so each visit consumes the correct reservation. Both visits share the same physical queue and lane order. Limit each trip to one lap and score only on exit. If players struggle to tell first and final visits apart, keep the simpler return road.

## 2 · Highway traffic in three increments

### Flyover and dedicated exit

Start with two active roads at different heights. One stream crosses the upper deck, descends a single sweeping ramp and reaches a **surface signal**. The lower road has its own real stop away from the bridge. The overlap carries no stop, reservation, pressure bar or blocked-intersection count. For the first experiment, give the exit its own feeder lane with fixed destinations. Through traffic can use an independent parallel lane.

Show a compact stripe at the ramp's last safe storage position. A wave about to cross that stripe is the invitation to drain the ramp. The reward is watching vehicles peel down the exit while a second stream passes underneath. If the player neglects the exit, the backed-up ramp occupies its own feeder. A physically separate through lane should still move.

Use sampled 3D centerlines, short piers outside the swept lower lane, a visible deck edge and a contact shadow. Place the crossing over a stretch of travel, clear of playable stop lines and pressure tracks. Frame both paths with `Town.fit_board`. Validate underside clearance against the van mesh, including pitch, suspension and a margin. The current endurance projection checks overlap in X/Z. Add a vertical separation test before the existing planar test and include same-height negative controls. Verify the renderer and baked scene agree on road height, shadows, headlights and pillar positions.

### Metered on-ramp

Try a free-running mainline with visible gaps and an upstream, swipe-controlled ramp meter. A green lets an eligible group approach the merge. The physical merge admits one vehicle at a time when its full length and following gap fit. A selected green can wait for a safe gap. Show “Waiting for a gap” at the yield line. The player times releases from the feeder and manages the surface street during the wait.

This step needs a **shared downstream lane**. Independent overlapping paths would let two vehicles occupy one space. Give each car a stable ID and ordered route. Reserve the receiving interval atomically, keep the tail protected until rear clearance and transfer the vehicle exactly once. Carry its motion, spacing, stop history and score state across the handoff. Resolve equal claims in stable order. After two consecutive mainline admissions with a waiting eligible ramp car, reserve the next safe opportunity for the ramp by holding the next uncommitted mainline car upstream. Treat that ratio as a starting experiment.

Charge stopped vehicles at the actual waiting point. Keep a ramp meter grant and a merge admission separate. Repeated swipes cannot reset a queue still waiting for a gap. A blocked exit must propagate upstream. Test a van, a late light change, a full receiver, sustained demand on both feeds and recovery from spillback. Measure the longest wait per stream.

### Shared highway exit

Only after the merge works, let through and exiting cars share a feeder before a fork. Pick destinations at spawn from a separate seeded stream. Give exit-bound cars a small matching stripe and sign before the fork. Follow lane order to the split. A waiting exit-bound head car can now delay through traffic behind it. Players can see why clearing the exit early protects the whole highway. Preserve one vehicle identity from offscreen entry to the final scored stop. Keep unrestricted bypass traffic outside the clear target so a held light cannot win by waiting.

## 3 · Garage waves and moving barriers

**Garage first.** Use a parking structure as a visible traffic source after a concert. A marquee counts down, rooftop spaces start emptying and a short convoy drives out. Players can empty the frontage road before the wave meets commuters. Start with three cars over four seconds after a three-second warning. Move three scheduled cars into the wave so the steady and burst experiments have equal total demand.

Stage vehicles on a hidden approach behind the garage door. They enter view at full size in motion. A blocked mouth holds the next scheduled car and preserves its order. Show the pending count at the door. Begin pressure at the visible queue, with the ordinary entrance capacity rule. In `tests/scenery_test.gd`, explicitly test garage entrances for full occlusion at spawn and visible motion at the door. Keep the offscreen-entry check for every other source. A later destination garage can accept vehicles behind a ticket arm and score on final rear clearance. Departures from storage get fresh trip IDs. Keep interior inventory separate from active traffic and cap it explicitly.

| Follow-up idea | What the player sees and does | Rule to prototype |
|---|---|---|
| Streetcar | The tram passes the first street and approaches the second. Reopen the first green while preparing the next. | Stagger two independent closure windows. Hold the tram short of any crossing still draining. |
| School crossing | Children gather by the curb. Clear the approach before the crossing guard steps out. | One protected walk interval after a visible countdown and safe drain. Give a guaranteed open interval between groups. |
| Street sweeper | A slow striped vehicle leads a moving queue. Let it clear the short block before feeding another group. | Use a seeded slower vehicle with ordinary bumper rules. Let it turn off after one block. |
| Stadium traffic | A scoreboard reaches full time. Two garage exits empty in sequence. | Offset two garage waves. Telegraph the second before the first reaches the shared signal. |

Prioritize the **streetcar** after the garage. It creates a reopening sequence the synchronized railway cannot teach. Save the school crossing for a gentler introduction and the sweeper for roads with adequate storage.

## 4 · Police, crashes and recovery

**Start with a police escort.** A patrol car with a checkered roof and a steady beacon drives in behind ordinary cars. A small route mark identifies its next stop. The player clears the vehicles ahead with normal swipes. The patrol car waits behind bumpers, red phases and committed traffic. Its trip can earn “Escort nonstop” using the existing result space. A late escort finishes normally. Keep the cue readable with sound off and reduced motion enabled.

**Then test a reported crash with a tow response.** Show a pre-existing fender bender in a protected work area beside the affected stop, with cones and a police cruiser. Announce the lane closure, drain reservations and deploy the barrier only when clear. Avoid random collisions between simulated cars. The player can speed recovery by clearing a signed route for the tow truck on a separate, reachable approach.

Provisional timing for the experiment · Warn for three seconds. Once closed, reopen after six seconds or two seconds after the tow arrives, whichever comes first. Give the truck a route that bypasses the closed stop. Show the current reopen deadline on the street. An early tow visibly shortens the countdown. A delayed truck can never extend it. Score ordinary cars normally and exclude service trips from targets and nonstop records. Test early, late and unreachable assistance, including a tow arrival on the reopening tick.

## 5 · Shared rules and delivery checks

**Events.** The current model has one `gate_state` and one list of linked crossings. Keep that implementation for the first isolated closure. Before staggered events, represent each independent closure with its affected stops, warning, drain state, start tick and deadline. Keep Rail Yard synchronized. Drive event scheduling and rendering from simulation ticks. Pause freezes all timers. Weather stays cosmetic. Show one actionable lower hint, plus a local countdown wherever a gate blocks the recommended swipe.

**Pressure and loss.** Continue charging stopped, ungranted spaces through draining and closure. Give each timed approach one fixed budget for the entire cycle. Derive it from the maximum scheduled interruption, including the full unaided tow duration. Never change the denominator mid-event. For example, four stopped spaces for six seconds add 1,440 pressure units before any drain time. Test both a prepared queue that survives and a neglected one that overloads. An empty gate, a grade-separated overlap and a moving service vehicle cannot constitute physical gridlock. Check for legal or scheduled recovery before declaring a network loss.

**Prototype order.** Each row is an independently reviewable change. Stop after the first row for a phone-sized comprehension check. Garage work can proceed independently of shared-lane engineering.

| Order | Deliverable for Sol | Evidence to attach |
|---|---|---|
| 1 | Per-stop direction lookup, return-road fixture and one teaching cue | Same-seed early and late switches, one successful return in each mode, legacy trace comparison |
| 2 | Elevated crossing and dedicated off-ramp | Both heights occupied at once, queue near the deck, readable compact portrait capture |
| 3 | Garage release and one police escort, tested separately | Equal-demand steady versus burst runs and escort with sound off |
| 4 | Shared merge, then shared fork | Per-stream wait distribution, vehicle conservation and spillback recovery |
| 5 | Independent closures, streetcar, then optional tow incident | Staggered reopenings, unchanged Rail Yard trace, assisted and unaided clearance |
| 6 | Select mechanics for production after evaluation | One sentence per candidate explaining which earlier swipe changes the outcome |

**Regression and balance**

- Capture baseline command traces before refactoring. Compare all eleven existing neighborhoods in both controls and all three difficulties. Replay the same commands and compare grants, reservations, pressure, score, nonstop count and terminal tick. Record any deliberate tuning change separately. Keep new randomness independent of arrivals. Extend opt-in [playtest logging](../scripts/playtest_session.gd) with stop, route, merge wait and event ticks as needed.
- Add targeted cases to [traffic](../tests/traffic_test.gd), [endurance](../tests/endurance_test.gd), [input](../tests/interaction_test.gd) and [replay](../tests/playtest_test.gd). Check that every spawned ID is waiting, traveling or retired exactly once, including during transfers. Confirm pause, same-seed retry, overload and true deadlock. Give new features focused test selectors alongside the gate checks.
- Run the existing 20-seed, 45-tick [policy comparison](../tests/policy_test.gd) for every new finite candidate in both modes and all difficulties. Keep the 18/20 informed-clear floor per group. In Flow, also run the two fixed rhythms above. On Rush Hour target a gap of at least four clears in 20 over the stronger fixed rhythm. On Normal compare nonstop trips and peak pressure even when both strategies clear. Recheck with fresh seeds. Investigate any seed where all strategies fail for forced overload.
- Check 375×667, 390×844 and 430×932 in [scenery tests](../tests/scenery_test.gd). Keep the current zoom benchmark for comparable boards. Verify all atmosphere combinations, especially Night/Rain and Snow. Capture a full queue and a van under the deck. Include procedural and [baked geometry](../tools/bake_scenery.gd), packaged WebKit and Chrome, and the existing [performance and physical iPhone checks](ROADMAP.md#current-roadmap-acceptance).
- Observe ten first-time players with one thumb. Ask them to point out the next green for a returning car, identify whether the two decks conflict, and explain an incident loss. Aim for eight correct predictions in ten per mechanic. If players repeatedly swipe along a bend, move the stop onto a clearer tangent and retest. If a fixed rhythm performs as well as reading a wave, change the arrival spacing before tightening pressure.

**Production integration.** Keep prototypes out of normal progression until selected. Preserve IDs 0–10, both unlock tracks, local bests and existing daily selections. The current picker has three pages of four slots. A twelfth entry fits, but the current result subtitle list ends before Crescent Circle can advance. Derive page count, next-board text and terminal behavior from the same metadata before expanding. Audit level-indexed goals, crossings, entry lengths, arrival rates, landmark art, record eligibility, asset baking and progression tests. [Main](../scripts/main.gd) · [HUD](../scripts/hud.gd) · [Arrival director](../scripts/arrival_director.gd) · [Records](../scripts/drive_records.gd)

**The first review should show one convoy twice.** Watch the same traffic with an early switch and a late one. If a player can point to where it will come back, choose its next green and see the difference in the result, the mechanic is ready for a neighborhood.
