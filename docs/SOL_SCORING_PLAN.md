# Gridlock · Give every car a score

> Historical scoring version 2. The [1.33 review](SCORE_AND_DIFFICULTY_REVIEW.md) covers the current streak rules, records and play data.

**Implementation brief for Sol** · Reviewed against 1.19.0, revision `41f6033`, traffic tuning 21. Implemented in 1.20.0 with scoring version 2. The observations below describe the 1.19 baseline.

**Keep the goal in cars. Make the score measure how well the player moved them.** Give every car 10 points for finishing, up to 10 for a short wait, and 5 for driving through multiple crossings without stopping between them. That gives the player two worthwhile choices on a busy board. They can hold a green to keep a line moving or switch early to protect the points in a growing queue.

[Try the scoring preview](review/scoring-preview.html) locally to change one car’s wait or compare four scoring rules on seven neighborhoods. The [simulation data](review/scoring-1.19.csv) includes every run, including failures.

## What the review found

Today, a player can learn the timing of every green, replay the same traffic and see exactly the same score. Of 585 successful finite runs, **571 scored exactly the target times ten**. The other 14 cleared one extra car on the last tick. The game already tracks Nonstop and queue danger, but neither affects points. The finite HUD shows progress, and the result often gives a player little reason to try the same traffic again.

On Park Avenue, two drivers finished the same 22-car challenge on Normal with Continuous Flow and seed 1725.

| Driver | Total time stopped | Cleared | Short wait | Nonstop | Today | Proposed |
|---|---:|---:|---:|---:|---:|---:|
| Rotate every 3 seconds | 26.78 s | 220 pts | +171 | 7 × 5 | 220 | **426** |
| Respond to pressure | 8.23 s | 220 pts | +206 | 4 × 5 | 220 | **446** |

The second driver saved 18.55 seconds across all cars. That earned 35 more wait points and cost 15 Nonstop points. **The replay earned 20 more points** and the player can see why.

The tradeoff also works in reverse. On Bakery District with seed 1726, rotation earned eight more Nonstops. Those 40 points outweighed a 16-point disadvantage on waits, winning 784 to 760. On a single crossing like Market Corner, short waits alone distinguish runs. No level-specific multiplier is needed.

### Which rule best separates runs?

Of 227 pairs where both drivers finished, **214 cleared exactly the same number of cars**. This removes the extra-car advantage from the comparison. The gap is the absolute difference divided by the higher score in each pair.

| Rule added to 10 per car | Tied pairs out of 214 | Median gap |
|---|---:|---:|
| Current scoring | 214 | 0% |
| +5 Nonstop | 51 | 3.18% |
| Short wait only, lose 1 per half second | 1 | 6.95% |
| **Short wait plus 5 Nonstop** | **1** | **6.56%** |
| Slower decay, lose 1 per second plus 5 Nonstop | 0 | 3.93% |

The combined rule gives uninterrupted trips a visible reward while keeping queue management important. The driver with less total stopped time won 199 of 214 comparisons. When that driver also had at least as many Nonstops, they won 159 of 160 and tied once. The slower decay produced smaller typical differences. These results support trying the half-second rule first. They cannot tell us how enjoyable the tradeoff feels.

## Scoring contract

At 60 simulation ticks per second, calculate once when the rear of a civilian vehicle clears its last crossing.

```text
short_wait = max(0, 10 - floor(stopped_ticks / 30))
nonstop    = 5 if crossings_traversed >= 2 and !stopped_between else 0
trip       = 10 + short_wait + nonstop
run_score  = sum(trip for each cleared civilian vehicle)
```

| Time stopped across the trip | Short wait | Ordinary finish | Nonstop finish |
|---|---:|---:|---:|
| Under 0.5 s | +10 | 20 | 25 |
| 0.5 s | +9 | 19 | 24 |
| 2 s | +6 | 16 | 21 |
| 4.5 s | +1 | 11 | 16 |
| 5 s or more | +0 | 10 | 15 |

- Start with 20 possible points. Only the unearned wait bonus decays. The banked score never falls. Clearing a neglected car always pays at least 10.
- Count time the vehicle is stalled after entering play. Sum every stop, including stopped time at red lights, behind vehicles, at full exits and during bridge, train, tram or incident closures. Preserve this total through turns and transfers. Driving a long route costs nothing by itself.
- Use the existing Nonstop rule. Waiting before the first crossing is fine. Once the rear clears that crossing, a stall before finishing breaks eligibility. Award the 5 once per trip, regardless of route length. A car waiting two seconds at the first light can earn 21. The same wait between two lights leaves it at 16.
- Apply identical math in Continuous Flow and Single Release. New cars passing through an existing green earn points normally. A swipe, a release, leaving a green on, or crossing another segment earns nothing by itself. No streak timer or difficulty multiplier.
- One van earns one trip. Police and tow vehicles keep their existing effects. Exclude incoming vehicles outside the playable queue, countdown, pause, post-finish time and unfinished trips. Preserve overload, gridlock, queue pressure, access, daily stamps and car targets.

## Player experience

**During a drive** keep cars and the progress bar primary on finite levels. Fit a compact points total in the existing top card. Use a brief grouped gain next to that total, such as `+45 · 1 Nonstop` for two perfect trips, one qualifying. On narrow screens show just `+45`. Keep green direction, conditions, pause, sound and the imminent failure warning readable. Keep the road free of floating values, extra meters and text. Endless keeps points primary.

**Teach through the first result and pause screen.** Start with “Shorter waits earn more. Keep a car moving between lights for +5.” In pause help include the 10-point floor and half-second timing. A single-crossing board only needs the wait explanation. Avoid a tutorial modal or another gesture.

**After a win** give the player a score, its source and one reason to replay. For example, after the second Park Avenue drive, assuming 426 was the previous best, the card could read

> **446 pts · New best +20**<br>
> 22 of 22 cars<br>
> 220 cleared · 206 short wait · 20 Nonstop<br>
> 18.6 seconds less waiting than last time<br>
> **Replay same traffic**

Compare with the last completed attempt only when board, seed, difficulty, controls, daily context and scoring version match. Prefer one specific improvement or opportunity from wait points and Nonstops. Compare total wait only for equal car counts. Keep the existing next-level swipe, landmark and daily rewards. When two cars finish together at the target, show the real total, e.g. “23 cars · Target 22”.

**After a loss** lead with the failure cause and what to try next. Show points earned and cars short. Keep the same-traffic retry. Endless can show “12 points to beat your best” using `best - score + 1` when the record still stands.

## Execution order

### 1. Establish the score in the simulation

- [x] In [traffic.gd](../scripts/traffic.gd), add integer `stopped_ticks` to `Vehicle`. In the existing `step()` loop after `_move()` and `_clear()`, increment once when `car.stalled and car.segment >= 0 and not car.scored and car.service == 0`. Keep exact ticks after the bonus hits zero. Use the existing stall flag. Queue pressure measures spaces and danger, so it cannot substitute for an individual timer.
- [x] Replace the two hardcoded awards in `_clear()` and `_clear_compatible()` with one civilian scoring helper. Preserve the service branch and give one place responsibility for marking a civilian scored. Never score at an intermediate handoff. Use `segment_count(car.lane) + car.previous_stops - car.transferred_stops` for both eligibility and the event’s stop count. Today the ordinary path reports only the final lane’s count.
- [x] Keep the existing score event fields and populate `value` with the complete award. Add base, wait bonus, Nonstop bonus and stopped ticks. Accumulate run totals in the model for the result and logs. Process every final clearance on the winning tick before evaluating completion. Keep scoring independent of `has_nonstop()`, which currently controls presentation on a subset of boards.

**Exit check** · A scripted replay produces identical arrivals, vehicle paths, crossing grants, pressure, outcome, finish tick, cleared count and Nonstop count. Every award matches the formula and each vehicle ID scores at most once.

### 2. Protect records and progression before enabling the new HUD

- [x] Add `score_version = 2` independently of traffic tuning and the level route save version. Store v2 bests in [drive_records.gd](../scripts/drive_records.gd) using `DriveRecords.key(level, difficulty, flow)`. Keep daily v2 scores separate by pinned date and control mode. Preserve the selected board, seed and stamps.
- [x] In [main.gd](../scripts/main.gd), audit run setup, the live best update, load, save and `_load_access()`. Preserve all six legacy arrays and old daily scores under their existing keys. Retain old values as labeled classic records in record details. Start new bests empty. Prior waits cannot be reconstructed. Run the old `GOALS × 10` access backfill on legacy values only. Keep unlocked levels, clears, settings and Nonstop records intact across repeated loads.
- [x] For finite and daily drives, save points records only on completion. A high-scoring loss must never unlock a neighborhood or replace a successful run. Endless can still update its best live. Snapshot the starting best for comparisons. Treat a first clear as a first record and ties as ties.

**Exit check** · Load a populated 1.19 save, lose near the goal, win, retry, switch difficulty and controls, play a daily, then reload twice. No record crosses categories and no progress disappears.

### 3. Connect feedback and replay

- [x] In [main.gd](../scripts/main.gd) reuse `score_gain` and `score_pulse`. Group events for 0.5 seconds from the first award. Further awards must not extend the window indefinitely. Reset on every start. The total itself updates immediately.
- [x] In [hud.gd](../scripts/hud.gd) update `_draw_scoreboard()`, pause help and `draw_result()`. Replace the fixed-ten endless estimate and prevent reward text from overwriting score details. Explain every earned Nonstop even on older boards where `has_nonstop()` hides the prompt. Keep `--hide-mastery` visual only. Respect reduced motion and mute. Reuse existing sound cues.
- [x] Store the previous matching result in memory for immediate replay. Clear the comparison on a new seed or settings change. Keep personal bests across seeds within the same record category.

**Exit check** · Capture 320- and 390-pixel portrait widths, a long neighborhood title, night snow, an urgent blocked queue, a burst of clears, six-digit endless points and a daily win. No overlap, clipped controls, camera change or warning covered by score feedback.

### 4. Verify balance and release readiness

- [x] Add boundary tests at 0, 29, 30, 120, 299, 300 and 600 stopped ticks, separate short stops summing to 30, a long initial wait followed by Nonstop, an inter-light stall, pause and service vehicles. Cover held greens with new arrivals, timed barriers, Highway Merge, Express Exit, Maple Street, Station Square transfers and simultaneous finishes.
- [x] Audit [tests](../tests) for fixed-ten assumptions, including traffic, two-lane, new routes, scenery, endurance, level route, progression, interaction, rewards and playtests. Assert exact event sums and `10 × cleared ≤ score ≤ 25 × cleared`. Retain explicit legacy migration fixtures. Run the [repository test commands](../README.md) and compare against the study below.
- [x] In [playtest_session.gd](../scripts/playtest_session.gd) advance the opt-in local log schema from 5 to 6. Include score version, breakdown, cleared wait ticks, count at the five-second cap and unfinished waiting time. Update [the summarizer](../tools/summarize_playtests.py) and its tests to read both versions and separate their score statistics.
- [x] Replay deliberately selfish strategies. Hold one axis, spam repeated swipes and serve only fresh cars near the end. Compare points, completion, peak pressure and unfinished waiting time against balanced play on identical seeds. If ignoring a queue routinely wins with higher scores, pause rollout and test a small end-of-run bonus for low remaining pressure. Keep that adjustment out of the first experiment.

## Evidence and tuning limits

The study ran the headless Godot simulation for **21 boards × 3 difficulties × 2 control modes × 3 seeds × 2 policies = 756 runs**. Use seeds 1725–1727. Before stepping from frame zero, request [GapPolicy.choose](../scripts/gap_policy.gd) every 45 ticks or rotate through unique authored stop directions every 180 ticks, collapsing opposite headings in Flow. Stop at a win, failure or 9,000 ticks. Track qualifying stalls by vehicle ID after each step and apply each formula to the same score events. The two drivers use different input cadences, so the study compares scoring rules on recorded traffic, without isolating the effect of decision quality.

Of 720 finite attempts, 585 finished successfully. The 36 Coastal Loop runs included 26 at the time limit and 10 overloads. Exclude endless from target comparisons. In the CSV, `wait_ticks` sums cleared trips only, `remaining_wait_ticks` covers unfinished vehicles, and `quick_points` and `slow_decay_points` contain only the respective wait bonuses.

**Watch Rush Hour and timed closures.** Among successful pressure-aware runs, 18.24% of cars in Rush Hour Single Release exhausted the bonus versus 7.28% in Rush Hour Flow. Normal was 5.41% and 1.92% respectively. Keep records separate. If players feel helpless at barriers, compare the slower decay on the same seeds while keeping stopped time and danger active during closures.

**Human validation remains open.** Ask first-time players to explain the goal and why two scores differed, then observe whether they voluntarily replay and change a green earlier or hold it longer. Check whether the bonus distracts from a dangerous queue on a phone. Use those observations to tune the reward and feedback before adding medals, combo systems or new progression gates.

## Implementation results

Version 1.20 implements the three-part score and preserves the traffic tuning version. All 756 baseline rows matched the implemented score, wait totals, clear counts, outcomes, finish ticks, commands and peak queue pressure. Per-trip event accounting and duplicate vehicle IDs were checked independently of the model ledger.

The 378 additional stress runs used seed 1725 across every board, control and difficulty, with three policies. Holding the first direction at 0.75-second intervals produced no clears. Rotating every three ticks produced 116 finite clears. Its higher scores are affected by the very high input cadence. A pressure-aware driver that switches to rewarding fresh traffic after 70% of the target completed 100 of 120 finite attempts. Among these 100 paired wins, the fresh-car policy scored higher 52 times, had a higher score with more unfinished stopped time 28 times, and had both more unfinished stopped time and greater peak pressure in 15 cases.

A follow-up repeated 252 trials (pressure-aware and fresh-car policies) and recorded final queue pressure. A completion bonus of up to two points per target car, scaled by the unused fraction of the most pressured queue at the final tick, reduced the 15 cases to five. A bonus of up to one point per target car reduced them to eleven. The larger bonus typically adds about 86 points and relies on a single final pressure snapshot. Keep the approved trip-based formula for the first player test. Completion requires safe traffic throughout the drive, and the held direction strategy consistently fails. Evaluate whether players actually abandon older queues before adding a fourth score component.

[Balance trial data](review/scoring-1.20-balance.csv). Human validation of the scoring tradeoff remains open.

Release verification passed 1,399 traffic, 29 two-lane, 66 new-route, 20,901 scenery, 1,733 conditions, 939 interaction, 286 progression, 297 save migration, 32 rewards and 1,324 playtest checks. All 1,260 endurance runs validated 3,826,745 ticks. All 126 policy comparison groups met their acceptance thresholds, with 2,386 of 2,400 informed finite attempts completing. Three rendered input smokes passed. The local renderer measured 33.52 ms p95 from a synthetic grant to a rendered frame.

Mac, unsigned iPhone and Web exports completed. GitHub Pages deployed revision `d20e9cf` via [workflow 51223724359](https://github.com/michael-baker-us/gridlock/actions/runs/51223724359). The downloaded release pack passed the 32 reward checks. Local WebKit and Chromium completed Market Corner and persisted 234 and 233 points respectively. Both browsers completed the deployed game with 232 points and confirmed the record after reloading. Screenshots and logs are in `build/release-1.20.0/`.
