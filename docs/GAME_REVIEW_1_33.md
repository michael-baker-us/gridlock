# Gridlock World Tour · Game and repository review

Reviewed version 1.33.0 at `d423876` on December 23, 2026. This review describes that build. [Implementation and validation in 1.34](TOUR_1_34.md) cover the next release.

**Make holding a green feel trustworthy, protect an interrupted run and show the player exactly what to try next.** Those changes would improve every session. I would keep the one-thumb controls, immediate access to all 48 cities, short road sessions, local records and compact HUD. I would pause expansion of the city list for one release.

## Release priorities

| Order | Change | Why it comes first | Expected scope |
|---|---|---|---|
| 1 | Fix the lost road session when returning from a daily | A detour can erase an active run | Medium |
| 2 | Make a repeated green harmless and smooth the amber transition | Tiny differences in input timing can decide a whole round | Medium to large |
| 3 | Repair the failing results test and run core tests before deployment | Changes to the most visible screen currently ship without a test gate | Small |
| 4 | Explain the first turn, a broken streak and an overload in place | A player needs a usable correction before retrying | Medium |
| 5 | Build a daily city and meaningful Tour souvenirs | The current daily is hidden in Bonus, and the Tour has little left to earn after a clear | Medium |
| 6 | Give the most similar cities distinct traffic decisions | Existing artwork deserves more distinct play | Medium per group |

## 1. Reproduced problems

### Returning from Today’s Drive discards the paused run

On a profile with the daily available, I played Barcelona on Rush Hour until tick 570, with 12 cars and 750 points. From Pause I entered Bonus, launched Today’s Drive and chose Return to road. The game rebuilt Barcelona with the same seed at tick zero, zero cars and zero points. Traffic resumed immediately. Trying a special shift from the same position returned the original model, still paused, with all 750 points.

[Daily start and return](../scripts/main.gd#L797) store the level, difficulty and seed. [Reset](../scripts/main.gd#L244) constructs a new simulation. [Special return](../scripts/main.gd#L1365) demonstrates how to preserve a road.

**Fix** — Retain the suspended road model, replay context, presentation clock, title or results state and current control settings in memory. Restore the correct screen paused. Keep earned daily records. Share the return behavior with Specials. Avoid retaining two live 3D cities if phone memory is tight. If abandoning a run is intentional, label the action explicitly before leaving.

**Verify** — Enter from the title, a running city, an active closure and Results. Return with the same seed, tick, car positions, gate cycle, queued signal, score, streak, replay comparison and camera. No extra swipe or clock advance. [The current navigation check](../tests/ui_navigation_test.gd#L175) only verifies the daily flag and board on return.

### Repeating the current green changes traffic and points

Continuous Flow teaches that either direction on an axis keeps traffic moving. A deliberate swipe calls [the manual grant path](../scripts/traffic.gd#L1439), even on the current axis. The [automatic grant](../scripts/traffic.gd#L1972) applies a [distance check](../scripts/traffic.gd#L1324) that can admit a different group. A repeat can reserve a crossing earlier.

I replayed 96 paired cases, removing only redundant same-axis commands. Every actual axis switch stayed on its original tick. **In 50 pairs, the two runs cleared the same number of cars in the same time and earned different scores.** On Barcelona, both Rush Hour runs cleared 64 cars in 2,374 ticks. Sending 16 extra same-axis commands produced 3,914 points against 3,503. On Normal, 32 cars in 2,241 ticks produced 2,614 against 1,862. The effect varies by city. In Hong Kong the filtered replay overloaded at 35 cars while the original cleared 80.

**Fix** — Treat a repeat as acknowledgement of the existing choice. Use one eligibility rule for Continuous Flow grants, including the first green, amber completion and later arrivals. Preserve the separate Single Release batch rules, turn priority, tunnel exclusivity and rear clearance. Keep tap feedback subtle so holding the light feels intentional.

**Verify** — Replay recorded traces with extra same-axis inputs every few ticks, including the opposite heading on that axis. Vehicle state, grant events, queues, points and finish tick should match. Input logs may differ. Recheck demand and new records after the behavior change.

### Rush Hour has a one-tick timing cliff

I tested all 48 stops on two traffic seeds, starting vertical and alternating the chosen axis. These are deliberately synthetic strategies. They expose a boundary in the controller.

| Decision interval | Seed 1725 clears | Seed 1726 clears |
|---|---:|---:|
| 32 ticks, about 533 ms | 0/48 | 0/48 |
| 33 ticks, 550 ms | 42/48 | 42/48 |
| 34 ticks, about 567 ms | 41/48 | Untested |
| Variable 25–41 ticks, centered on 550 ms | 8/48 | 6/48 |

At 32 ticks, 44 cities per seed ended before the first point. Median survival was about 4.2 seconds. At 33 ticks, the first automatic grant lands exactly before the next switch. On seed 1725, the regular 33-tick pattern matched the queue-aware controller’s 42 clears, though the controller earned 24.4 median points per car against 19.0.

**Revision to the previous review** — The earlier half-second result showed how quickly amber can be interrupted. It overstated the evidence that blind alternation had stopped working. [The change timer](../scripts/traffic.gd#L1439) restarts on every reversal. Raising traffic again would leave this problem in place.

**Prototype** — Once amber begins, let the chosen transition finish. Keep at most one buffered request for the next axis. Guarantee a short usable green before considering another change. A repeat of the pending choice cancels a queued reversal. Show the committed direction and when it will be usable. Compare this with a simpler option that ignores reversals during amber and clearly acknowledges them. Test both for responsiveness on a phone. Existing reservations and gate safety always win.

**Verify** — Sweep 25–60 ticks with irregular input, across held-out seeds. Flag adjacent timings that differ by more than ten city clears for investigation. Check that the queue-aware controller still has a measurable score and clearance advantage. Preserve an accessible Normal and immediate first green.

### The results screen loses the most useful replay comparison

[The previous result](../scripts/main.gd#L529) is saved on completion. I overloaded in Tokyo at 59/72 and 2,089 points. Same traffic restarted the correct seed with an empty comparison. After a previous win, a later failed attempt can also leave that earlier win as the comparison. [Results](../scripts/ui/menus.gd#L399) show total wait deltas even when the car counts differ.

**Fix** — Store the last attempt separately from the personal best. For two losses, show progress such as “12 cars farther · 6 left.” Compare waiting at equal progress or show stopped seconds per completed car. For two clears, show the points delta and the biggest contributor. Highlight the failed approach and give one actionable suggestion. Keep the existing Same traffic button.

[Arrival scheduling](../scripts/traffic.gd#L1772) depends on successful spawns and when the final third starts. Matching commands and seed are deterministic. Changed play can alter later arrival times. Use “Same seed” or “Replay this route” if exact arrival timing is important to the player.

### The UI test suite has a real failure

[UI navigation, line 199](../tests/ui_navigation_test.gd#L199) failed on source and the Web pack. It searches for lowercase “short wait” in an item name. The current [score breakdown](../scripts/ui/menus.gd#L398) is an array of four statistics. The values are present in the rendered screen.

**Fix** — Assert the four categories, their numeric amounts and their sum against a real scored run. Include a nonzero streak and a loss. Keep an independent phone-size check for clipping. The [Pages workflow](../.github/workflows/pages.yml#L61) exports and deploys without running gameplay tests. Add a small mandatory suite before upload and use the broader balance and endurance sweeps separately.

## 2. Make the next decision obvious

![Existing score display, amber and walk phase, and results](review/ui/score.png)

The compact top bar, moving cars and city artwork are worth keeping. On the 390 × 844 captures the score and target are readable. The tiny phase symbol competes with the multiplier, especially when both are yellow. The lower message sometimes gives a direction without showing which cars are about to arrive. The following are design recommendations for testing.

| Moment | Change | How to evaluate it |
|---|---|---|
| Start | Tapping Play currently opens a three-second countdown with no green. Swiping up immediately sends vertical traffic. Give both the same opening. Teach the persistent green once while the first cars roll. | A first-time player can explain which two directions move and when to switch. |
| First visit to a city | Adapt the existing city lesson to one short instruction, such as “Tokyo · Clear the crossing before WALK.” Put it in the existing lower hint space. Repeat it in Pause. | A player recognizes the first unusual hazard before a loss. |
| Before a wave | Briefly mark the actual incoming edge with a small queue of two or three car silhouettes. Match the physical road direction. Hide it when urgent warnings need the space. | A player can point to the next busy approach before the wave arrives. |
| On green | Use a steady shape at active stop lines, a split shape while switching and a distinct blocked marker. Keep the active phase legible away from the top-left cluster. | In grayscale and Reduced Motion a player can distinguish amber, green and a physically blocked green. |
| Streak loss | When a multiplied run breaks, briefly show “2.3s stopped” at the exit that broke it. Keep pressure and pedestrian warnings above score effects. | A player knows which trip reset the multiplier and that banked points are safe. |
| Overload | Briefly freeze the losing approach with its full meter visible before presenting the sheet. Preserve immediate retry. Name the cause, such as “Too many changes during amber” when the trace supports it. | A player can identify the failed road and suggest a different move. |

There are three inexpensive implementation opportunities.

- All 48 [Tour entries](../scripts/world_tour.gd#L10) have distinct lesson strings. I found no runtime reader for that field. The [title action](../scripts/main.gd#L936) and [up gesture](../scripts/main.gd#L1079) currently start differently. Decide on a common start deliberately.
- [Positive feedback](../scripts/hud.gd#L568) returns a message while its timer is active, then [drawing suppresses it](../scripts/hud.gd#L650) during the same interval. A test that checks the chosen text alone cannot establish visibility. Keep routine releases quiet. Give a saved queue or a personal best a short visible acknowledgement, with no permanent extra bar.
- [Learning and batch counters](../scripts/main.gd#L1186) run on immediate grants. A Busy or Rush Hour switch initially returns zero, then grants later. In my two-axis Barcelona trace, horizontal was green while only the vertical pair was marked learned. Attribute actual grants back to the switch and count each affected crossing once. Use the existing prioritized audio and optional haptics sparingly on a successful save or first 4×. Keep every cue understandable with sound off.

## 3. Reward mastery across the Tour

**Keep the car target and 4× system for the next test.** The same controller reached 4× in 44/48 Normal cities and 30/48 on Rush Hour. The median share of points from the streak bonus was 57% and 27% respectively. Rush Hour had a median of five multiplier resets per run. Explaining those resets is a better immediate investment than adding another currency.

**Give each city a collectible postcard.** The current “Landmark earned” message feeds a clear flag and a pin. The [map already renders a landmark miniature](../scripts/ui/tour_postcard.gd#L49). Use the same preview in the existing Tour panel to show three permanent marks.

1. **Visit** for the first clear on any setting.
2. **Local skill** for one city-specific task. Pilot examples include clearing two Tokyo walk cycles with no red approach at closure, or keeping the Chicago riverfront moving across both bridge lifts.
3. **Personal challenge** for a score benchmark calibrated by city, difficulty and controls. Show the exact gap after a run. Preserve a separate Rush Hour clear marker.

Keep all cities open. Avoid a new store or collection tab. On the map let a player jump to an unvisited stop or the nearest unfinished challenge. A single global points target would be unfair. On the comparison seed the controller earned 61.2 points per car in Barcelona and 15.1 in Rotterdam on successful Rush Hour runs. Calibrate against distributions from several seeds and real players before publishing thresholds.

**Make Today’s Drive part of World Tour.** Today it requires a Bonus unlock and [selects only Park Avenue or Bakery District](../scripts/drive_records.gd#L74). A player can finish the entire Tour without unlocking it. Keep the existing Bonus daily and stamps for returning players. Feature one seeded city each day inside the Tour panel, accessible on the first visit. Show a seven-day strip of earned postcards, the best local result and one attainable objective. Missed days should cost nothing. Record a schedule version and keep retries local. The first experiment should measure a second voluntary attempt and a later return using opt-in playtests.

## 4. Give cities different play patterns

The catalogue contains 48 lessons, 44 distinct coordinate arrays and 40 distinct road arrays by exact comparison. A shared array can still play differently through traffic handedness, timing, waves and special rules. Five cities share junction coordinates. Within that group, only Adelaide and Port Campbell share the entire road array. This corrects an earlier comparison that truncated nested turn data. Give each a recognizably different decision before commissioning more scenery.

| City | Proposed signature decision |
|---|---|
| Rio de Janeiro | Keep the simple beach avenue as the place to learn how a turn joins through traffic. |
| Mumbai | Alternate demand at the two ends so the player has to leave room at the receiving end. |
| Addis Ababa | Use a visible station arrival to forecast a concentrated pickup wave and reward draining the middle block early. |
| Port Campbell | Introduce a scenic turnout feeding one end of the route with a slow coach that needs two spaces. |
| Adelaide | Split stadium departures into distinct waves with a quiet interval for clearing cross traffic. |

Start with Rio and Adelaide. Use the current reservation rules and test whether someone can tell the cities apart by the decisions alone. For the rest of the Tour, review early spikes before changing order. On the main seed, the queue-aware controller lost Chicago at 13/88 after 14.3 seconds. Melbourne cleared with zero streak bonus. I would test clearer teaching in both cities before reordering them.

**Queue Overload is the practical loss condition.** All 208 losses in the new 576-run sample were overloads. Preserve the strict all-intersections rule for Gridlock. Teach the full pressure meter early and make a last-second rescue memorable. Test a bonus scenario focused on rescuing a visibly blocked network if players enjoy that decision.

**Specials already offer useful variety.** Across the existing 40 manifests per setting, informed play cleared all three shifts on Rush Hour. Blind four-direction rotation cleared 40/40 canal shifts and 0/40 rail and air shifts on Rush Hour. Canal Steps is the first place I would test an optional efficiency target, such as finishing within a limited number of lock cycles. Keep its relaxed introductory mode.

## 5. Repository and release work

The fixed 60 Hz model, stable board IDs, isolated playtest data, reproducible seeds and split between simulation and rendering are strong foundations. Preserve those boundaries while making these changes.

| Priority | Work and acceptance check |
|---|---|
| Before the next deploy | Fix the results assertion. On pull requests and main, run scoring, Tour, interaction, navigation, reward, special integration and save-migration checks. Fail on script errors as well as failed assertions. Verify the exported pack. Keep the time-consuming sweeps on a separate schedule. |
| With the signal change | Extract a small signal controller with a pending direction, deadline, actual green and grant events. Have the UI and playtest logger consume the same state. Add tests for one tick before, on and after the deadline, repeated input, a closure and a newly arriving car. |
| With the daily change | Give [the main controller](../scripts/main.gd) one road-session restore path. Cover app backgrounding, overlapping menus, special shifts and daily entry. [The save writer](../scripts/main.gd#L387) uses a temporary file and rename. Add a last-known-good recovery test for damaged saves and avoid silent overwrite after a parse error. |
| Before adding cities | Consolidate names, goals, rates and crossing counts from [Traffic](../scripts/traffic.gd#L60), [ArrivalDirector](../scripts/arrival_director.gd#L5) and [WorldTour](../scripts/world_tour.gd#L10). Start with parity tests. Keep existing numerical IDs stable for saves. Put display order and per-city tuning alongside named city data. |
| Before a mobile release | Update [the device checklist](DEVICE_TEST.md) which still opens a 1.16 build. Measure cold and warm starts, first swipe, title browsing through ten cities, memory after map visits, background and resume, silent mode and saved progress on an actual iPhone. Local WebAssembly and game pack files total 70.1 MB before transport compression. Measure real transfer and first playable time before choosing a loading strategy. |

For the next milestone, ship the session and signal fixes together with tests. Then pilot the teaching and retry changes in Barcelona, Tokyo and Chicago. Use the existing optional local logs to compare interrupted changes, repeated commands, time from amber to a grant, voluntary retries and the next attempt’s progress. Observe a small mix of new and returning players using either thumb. Ask them to explain a loss and a streak break without coaching. Let those observations guide the postcard and city experiments.

## Evidence and limits

- [576 simulated Tour runs](review/1.33-signals.csv) with Godot 4.7.2 and the local 1.33 Web pack. Each strategy, setting and seed combination covers all 48 cities. Difficulty 0/1/2 means Normal/Busy/Rush Hour. Numeric strategies alternate North and East every N ticks. Jitter uses a Godot random generator seeded with traffic seed plus board ID and draws an interval from 25–41 ticks inclusive. Smart consults [GapPolicy](../scripts/gap_policy.gd) every 45 ticks. Hold consults it independently and skips repeats. Amber counts the pre-step signal state. Urgent time is sampled every 15 ticks. Each run stops on a clear, a loss or 9,600 ticks.
- [96 controlled replay pairs](review/1.33-repeat-swipes.csv) on seed 1725. The reference uses GapPolicy every 45 ticks. Its partner receives the identical changed-axis commands and omits all same-axis repeats. Both are observed until the reference ends. A filtered run still moving at that cutoff is unfinished. Compare matching terminal states for scores. The 50 equal-time, equal-count pairs cited above all completed on both sides. These pairs are a separate experiment.
- [Previous balance review](SCORE_AND_DIFFICULTY_REVIEW.md) and [existing phone captures](review/ui/score.png). I also inspected version 1.33 launch, Settings, Barcelona and Tokyo captures at 390 × 844. This review did not include a physical phone or human sessions.
- Fresh checks passed for Tour home, map, rewards, scoring and timing, World Tour, special shifts and special integration. The special suite ran 1,800 simulations across three shifts, three settings, five policies and 40 manifests. UI navigation failed one of 84 assertions in both source and the Web pack. The full endurance and 20-seed policy suites were outside this review.
- The analysis deliberately stresses timing boundaries. Its overall loss rate does not estimate player difficulty. All proposed tuning limits, visual changes and retention ideas need validation.
