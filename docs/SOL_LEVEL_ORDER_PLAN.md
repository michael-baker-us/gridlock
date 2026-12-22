# Gridlock level order and difficulty

**Implemented in 1.18.0 · evidence from 1.17.0**

Keep Market Corner and Park Avenue first. Move **Old Town and Garden Bend** into the opening so players can practice one green carrying cars across several stops before they have to read a rotary. Move **Downtown from fourth to the last finite slot**. Its long, connected grid makes a natural transition into Coastal Loop’s endless version of the same problem.

Use one suggested order across the picker and the swipe-up action. Preserve the independent unlocks and open routes for people who want to jump ahead. Keep traffic, goals, pressure limits, geometry and rewards unchanged for the first comparison.

## Suggested order

Rank boards by the decisions a player needs to learn, then use observed queue pressure, work per run and sensitivity to timing to place similar boards. The five groups fit the current five tabs. Each adds a new challenge and leaves room for a shorter run after a demanding one.

**Normal** shows median time with pressure-aware Continuous Flow. **Rush** shows how often four fixed swipe patterns cleared Rush Hour, out of 80 trials. Lower counts mean that blindly alternating greens worked less often. IDs are the existing zero-based save keys. Goals are Normal car counts.

| Order | Neighborhood | ID | Goal | Normal | Rush /80 | Why here |
|---:|---|---:|---:|---:|---:|---|
| | **I · Basics** | | | | | |
| 1 | Market Corner | 0 | 12 | 15 s | 80 | Select a green, watch new arrivals follow it, then switch. |
| 2 | Park Avenue | 1 | 22 | 19 s | 80 | See one swipe serve two crossings and let a convoy continue. |
| 3 | Old Town | 8 | 36 | 29 s | 76 | Extend that green through three stops on a skewed street. |
| 4 | Garden Bend | 9 | 42 | 41 s | 62 | Practice timing a long bend using the same two directions as Park Avenue. |
| | **II · Roads** | | | | | |
| 5 | Garage Rush | 13 | 36 | 44 s | 80 | Read the garage countdown and prepare room for a wave. |
| 6 | Highway Merge | 14 | 36 | 66 s | 80 | Leave space for two incoming lanes to share one exit. The merge itself is automatic. |
| 7 | Express Exit | 17 | 36 | 52 s | 78 | Reverse the problem. Read the car’s destination and clear the correct branch. |
| 8 | Skyway Exit | 12 | 36 | 42 s | 51 | Distinguish an overpass from the actual stop farther down the ramp. |
| | **III · Timing** | | | | | |
| 9 | Spiral Terrace | 18 | 50 | 43 s | 78 | Combine a climbing turn with two active decks. Up and down share a green in Flow. |
| 10 | Bakery District | 2 | 35 | 31 s | 43 | Learn the first rotary in a short run with four crossings to watch. |
| 11 | Tram Avenue | 15 | 42 | 49 s | 51 | Read staggered gate closures and keep the other streets moving. |
| 12 | Terminal Loop | 11 | 36 | 63 s | 38 | Follow one convoy as it changes direction from up to right to down. |
| | **IV · Pressure** | | | | | |
| 13 | Incident Response | 16 | 36 | 45 s | 49 | Revisit closures with a new choice. Clear the tow route to reopen sooner. |
| 14 | Rail Yard | 5 | 45 | 47 s | 35 | Prepare two approaches for the same train and release both after it passes. |
| 15 | Crescent Circle | 10 | 55 | 47 s | 1 | Time two long links into a rotary with limited storage. |
| 16 | Harbor Drawbridge | 4 | 35 | 46 s | 13 | Hold cars upstream during a seven-second closure. Stopped cars still build pressure. |
| | **V · Finals** | | | | | |
| 17 | Hilltop Circle | 6 | 50 | 48 s | 0 | Keep the short rotary approaches clear as the next convoy climbs the hill. |
| 18 | Downtown | 3 | 100 | 70 s | 35 | Sustain the entire four-street cycle and avoid a genuine network deadlock. |
| ∞ | Coastal Loop | 7 | ∞ | — | — | Continue the cyclic grid for a personal best. No clear requirement. |

## What changes the order

- **The current third and fourth levels combine two jumps.** Park Avenue has two stops on its main road. Bakery District immediately adds a four-crossing board, a rotary and four travel directions. Downtown then takes a median 69.5 seconds and 56 green selections on Normal, up from 30.7 seconds and 22 selections in Bakery. In Single Release the successful swipe count goes from 41 to 93. Old Town and Garden Bend introduce distance and timing first.
- **Long roads can be forgiving.** Highway Merge takes almost as long as Downtown, yet it cleared all 80 fixed Rush trials. Put it beside Express Exit so the player learns how two lanes join, then how one lane splits. Follow Skyway Exit with Spiral Terrace while the distinction between a bridge and a stop is fresh. The spiral adds visual complexity while the vertical green serves both halves of the climb.
- **Teach the railway before the drawbridge.** With the same three-second switching pattern on Busy, Rail Yard cleared 36/40 and Harbor Drawbridge 17/40. On Rush Hour, the informed Flow policy reached a median peak of 90% pressure at Harbor. Separate those two closures with Crescent Circle so the player changes tasks between them.
- **Hilltop is the timing test. Downtown is the endurance test.** Hilltop raised a queue alert in 11/20 informed Flow runs on Normal despite having just two crossings. On Rush Hour it cleared 0/80 fixed runs and 20/20 informed Flow runs. Downtown produced 16 actual gridlocks across the 80 fixed runs. Finishing there lets the player take the same cyclic network straight into endless play.

**A limit of reordering** — On Normal, switching greens every four seconds cleared **719 of 720** finite trials. The informed policy cleared all 720 finite trials across both controls on Normal, all 720 on Busy and 708 on Rush Hour. A better order should help players learn. If experienced players still coast through Normal, investigate wave timing in a separate experiment after testing this sequence.

## How Sol can change the order safely

**Use one suggested route and keep shortcuts.** Before 1.18, City ran from Market Corner through Coastal Loop. Side streets started independently at Old Town. The eight boards under Roads and More were open immediately and swipe up replayed them. Simply moving the picker rows would leave players following the old order after every clear.

1. **Separate board identity from route position.** Add one ordered list of stable IDs with a short preview of the next lesson. Derive picker pages of four, row slots, next destination, result copy and scenery prefetch from it. Keep the same order for both controls and all traffic settings so players can find a familiar board. Leave the level-indexed arrays in [Traffic](../scripts/traffic.gd), [ArrivalDirector](../scripts/arrival_director.gd), scenery filenames, preview arguments and replay IDs intact. Moving those arrays would change actual traffic and attach records to the wrong place.
2. **Preserve independent access.** Filter the route down to the original City boards for City unlocks, and to the three Side boards for Side unlocks. Market Corner and Old Town remain entry points. The eight open routes remain selectable. City unlocks follow IDs `0 → 1 → 2 → 5 → 4 → 6 → 3 → 7` and Side unlocks follow `8 → 9 → 10`. Only an ordinary clear unlocks the next board in its own track, in any mode. Show the actual prerequisite on locked rows. For example, clearing Park Avenue unlocks Bakery District for direct play and offers Old Town as the next suggested stop. A player following the entire route must never encounter a locked handoff.
3. **Preserve every existing save.** In [main.gd](../scripts/main.gd), first apply the current legacy score backfill, including Downtown’s 1,000 points. Expand each old unlock counter in its original order into a set of available IDs. Combine those IDs with entry points, open routes, recorded clears and successors earned under the new track order. Preserve the selected board, all six score arrays, nonstop records, settings and learned hints. Version this conversion and test a second load. Never turn availability into a clear stamp. In [drive_records.gd](../scripts/drive_records.gd), base daily eligibility on Park Avenue and Bakery District access by ID. Preserve the day’s stored board, seed and records.
4. **Make one thumb sufficient.** In [main.gd](../scripts/main.gd) and [hud.gd](../scripts/hud.gd), replace numeric advancement, the hard-coded result subtitles, tab membership and modulo row positions together. On a clear, offer the following suggested stop. If a shortcut left it locked, offer the nearest available prerequisite in that track. Name the destination before the swipe. Swipe up should open that board and send its first vertical command once. Preserve loss retry, same-traffic replay and daily return. Open Neighborhoods on the current page. Mark Coastal Loop as Endless with no required clear or successor.

### Checks before release

- Walk all 18 clears into endless from a clean profile in both controls. Check tab transitions, named results, actual destinations and the first input. Test every shortcut, including a direct jump into the last open route with no City progress.
- Reload each old City and Side unlock boundary, a legacy Downtown score, a current daily drive and a fully unlocked save. Require zero lost access or records. Recheck [progression](../tests/progression_test.gd), [interaction](../tests/interaction_test.gd), [rewards](../tests/rewards_test.gd) and [replay logs](../tests/playtest_test.gd). Compare matched commands by board ID across all 114 board, control and traffic combinations. The reorder should produce identical traffic, scores and loss ticks.
- Use the [playtest guide](PLAYTEST.md) for ten first-time players. Split the opening comparison between the current and proposed routes. Record first-attempt clears, time to clear, retries and voluntary exits. Use matched, isolated launches for late boards. Ask players to predict a convoy’s next green, identify a closing approach and explain the loss. Revisit a placement if fewer than eight of ten understand its key decision or if a board causes a sharp retry spike. Test the order before adjusting traffic.

## Implementation verification

- Both 131-check campaign runs cleared all 18 finite levels without retries and reached Coastal Loop, using ordinary touch input in Continuous Flow and Single Release. Both packaged Mac runs passed the same checks.
- The 292-check route fixture covers each old City/Side unlock boundary, all six score arrays, a legacy Downtown record, saved date/seed/stamps, chapter membership, out-of-order play and a second load. It also passed against the Web package.
- All 114 matched traffic traces agree with 1.17 by stable board ID, including vehicle positions, grants, reservations, pressure, score and terminal conditions.
- The existing interaction, replay, rewards, traffic, scenery, route and conditions suites passed. The native screenshots show the reordered chapters and Park Avenue's named link to Old Town.
- The deployed Web pack passed the migration fixture. Live WebKit and Chromium at 390×844 selected the open routes and advanced through real clears of Market Corner and Park Avenue into Old Town. Chromium audio output was disabled.
- Human learning, difficulty and physical iPhone checks remain pending.

## Evidence and limits

[Download the results by board and strategy](review/level-order-1.17.csv) · [View all current layouts in ID order](review/streetscapes-1.17.png)

The study uses Godot 4.7.2, Gridlock 1.17.0 at `14c685c`, tuning 20. It covers **5,320 simulations** across 19 boards × 20 seeds (1725–1744) × 14 runs per seed and board. These are the benchmark seeds in [policy_test.gd](../tests/policy_test.gd). Each strategy sees the same starting seed. The paired runs are repeated measurements. The 80 fixed Rush trials per board use four patterns on the same 20 seeds, including three that start on vertical. A result can depend on the opening green. For example, at two seconds Tram Avenue cleared 18/20 starting vertically and 0/20 starting horizontally.

- **Six informed runs** use [GapPolicy.choose](../scripts/gap_policy.gd) every 45 ticks in each control and difficulty. This policy reads model state directly. It sees exact queue loads and reservation states that a player must estimate on a phone screen.
- **Six fixed runs** alternate vertical and horizontal greens in Continuous Flow, starting once on each axis. Switch every 4 seconds on Normal, 3 on Busy and 2 on Rush Hour. Compare boards within a setting because the cadence also changes.
- **Two additional Rush Hour runs** alternate up then right every 0.75 or 1.5 seconds, matching the earlier [variation review](SOL_LEVEL_VARIATION_PLAN.md). These check whether changing the rhythm changes the apparent difficulty.

For reproduction, create a fresh `Traffic` per trial. Starting at tick zero, issue the scheduled valid direction before stepping, drain events after each step, and stop at clear, loss or 9,000 steps. Coastal Loop alone uses survival to 150 seconds. The CSV reports medians across each group of 20 including losses. Flow actions count the first green and changes of axis. Single actions count successful releases. Sample the maximum normalized pressure every 15 steps starting after step one and at termination. Count runs with a `queue_alert` event or a physically blocked crossing on any tick. A transient blockage can clear without a loss.

These simulations measure how the rules respond to specific inputs. They cannot measure legibility, how quickly someone learns a bend, or whether a longer level feels satisfying. The proposed order is a playtest hypothesis.
