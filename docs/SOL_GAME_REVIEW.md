# Gridlock · Make a good swipe worth repeating

**Design review and implementation plan for Sol** · 21 December 2026

Reviewed v1.10.0 · `bb525bc` · traffic tuning 15 · Godot 4.7.2

**Status** — Implemented in version 1.11.0 for the next player comparison. Retention, mastery preferences and physical iPhone usability await observed players. The [current rules](GAME_DESIGN.md) and [release gates](ROADMAP.md#current-roadmap-acceptance) still apply.

## Start with Park Avenue

Gridlock's best moment is already in the game. Swipe right on Park Avenue and two queues peel away at once. A few seconds later, spot a car coming up the connecting street and open the next crossing just before it has to brake. The first move demonstrates power. The second takes timing. Make both moves easy to see, then give the player a reason to try the second one again.

**Start with feedback and results on the existing boards.** In a sample of 279 successful finite runs, **278 ended at exactly the target score**. On Bakery District, two runs can each earn 350 points while one keeps 16 cars moving through their linked crossings and another keeps only two moving. The score tells players they finished. It gives them little evidence that they got better.

![Proposed Park Avenue layouts showing a simultaneous release, a nonstop trip and a result with replay or advance](review/park-avenue.svg)

*Proposed UI hierarchy, with simplified roads and illustrative values. Keep the live isometric town, camera, Nunito type, cream text and dark green panels. The middle picture is a later move on the connecting street. The two parallel streets in the first picture each have only one crossing.*

| When | What the player should notice | What brings them back |
|---|---|---|
| First 5 seconds | “Up moved those three cars.” | Try the other direction. |
| Every decision | “Right opened both roads. That next car could make it through.” | Time the next release. |
| After a close call | “I switched in time. That bar is empty again.” | Recover elsewhere before the next surge. |
| At the result | “Four cars went straight through. Last time I got three.” | Replay the same traffic or see the next neighborhood. |
| On another day | “I can beat my run here. What's today's road?” | A remembered neighborhood, personal record and optional short challenge. |

### Scope and order

| Order | Work item | Ship condition |
|---|---|---|
| 1 · P0 | [Measure real retries](#01-count-deliberate-retries) and [clarify the swipe](#02-make-the-swipe-readable) | First independent change. Preserve all commands, timing, scoring and saves. |
| 2 · P0 | [Results and replay](#03-give-each-ending-a-next-move) | Works without the proposed new statistic. |
| 3 · P1 | [Nonstop prototype](#04-prototype-nonstop-trips) | Start in playtest builds on levels 2 and 3. Expand only if players understand and pursue it. |
| 4 · P1 | [Neighborhoods and pause](#05-let-players-recognize-their-city) | Independent of the prototype. Use existing unlocks. |
| 5 · P2 | [Daily return experiment](#06-test-a-reason-to-return) | Only after repeat play is demonstrated. No additional boards needed. |

Keep global swipes anywhere, cardinal and projected directions, the current 24-unit threshold, the three-second automatic start and both control modes. Retain single release as the default until paired player sessions give a reason to switch. Preserve final-bumper scoring, bridge and train safety, the two distinct loss rules, both progression tracks and offline saves. Skip currencies, streak penalties, login rewards, extra gestures and further difficulty tiers.

## 01 Count deliberate retries

[The summarizer](../tools/summarize_playtests.py) currently reports every run start after the first in a group as a retry. A perfect playthrough can look like repeated failures followed by voluntary retries. [The session logger](../scripts/playtest_session.gd) closes a run on the terminal tick, before the next choice is known. The existing playtest launch also clears learned hints and records, which prevents a genuine return-session comparison.

In [main.gd](../scripts/main.gd), pass an explicit cause into `_reset` and then `PlaytestSession.begin_run`. Write `start_reason`, `previous_run` and, where applicable, active time from result to choice on the next `run_start`. Use `launch`, `advance`, `retry_loss`, `replay_clear`, `same_seed`, `level_select`, `difficulty_change` and `flow_change`. Exclude background and paused time. Log the previous terminal outcome for same-seed runs. Bump the log schema. Show older sessions as “retry intent unknown.”

Report same-level voluntary starts after losses divided by observed losses, and voluntary replays after clears divided by clears. Count an explicit same-seed choice in the correct numerator once. Split by level, difficulty and controls. Keep advances, setting changes, quit and incomplete sessions visible separately. Distinguish choosing a green with zero grants from moving a group. Keep logs local and opt-in. Use an isolated returning-player profile for the follow-up study, with records and learned flags preserved, separate from fresh participant and production saves.

**Done when** a fixture with launch → clear → advance → loss → retry → change difficulty → quit reports one retry from one loss, zero replays from one clear and one advance. Include a same-seed replay, an interrupted final line, a legacy log and a run with automatic releases. Ordinary launches still write no playtest log.

## 02 Make the swipe readable

In [hud.gd](../scripts/hud.gd), the Continuous Flow branch of `_draw_direction_hint` returns before shared-release and roundabout feedback. The header and lower card repeat the green direction. In [main.gd](../scripts/main.gd), an unavailable swipe falls through to `_cue("reject")`. With sound off there is little explanation. Amber currently represents capacity, spill risk, pressure and a physically blocked junction.

**Build the following states in order.**

1. **Lead with the objective.** On finite boards, make “6 / 22 cars” the big number, with the progress line directly below. Move score and best points to pause and results. On Coastal Loop keep score prominent, compare with the best at run start and celebrate passing it once. Keep mute and pause stationary, including on loss. Preserve the existing camera's reserved space in the first pass.
2. **Connect the thumb to the street.** On first launch, show “Swipe up to send these cars” with the existing countdown and a matching outline on the eligible up group. Accept right immediately too. For Flow, use “Swipe up to keep this way green.” On Park Avenue, when both eastbound groups are actually available, frame both and say “Right moves both streets.” Advancing with up already sends northbound traffic, so wait for the next legal opportunity. On a first visit to Bakery District, use “Swipe right through the circle” or the equivalent for down, based on the eligible entry. Mark the lesson learned only when that crossing is granted. Never force a tutorial pause.
3. **Keep one lower message.** Leave a compact persistent “Green →” with text direction in the header. Select the lower message in the order result, actionable urgent queue, recoverable blockage, gate, immediate gesture outcome, unlearned lesson, silence. Preserve WAIT/CLOSED and reopening time beside a gate if a higher priority message wins. Compute the message in a testable helper before drawing. Expire suppressed praise so it never appears seconds late.
4. **Give road markings distinct jobs.** Keep capacity ticks. Give spill-risk brackets a broken edge, a physical blockage thick corners and a critical pressure bar a high-contrast end cap with a small exclamation mark. Highlight the road named in the urgent instruction. Do not add a cluster of direction arrows inside intersections.

| Event | On the street | Message and sound |
|---|---|---|
| One gesture grants two or more crossings | Pulse each granted crossing together | “2 crossings” for about 0.6 s, one existing catch cue and at most one haptic. |
| Flow selects a valid direction with no immediate grant | Change the curb and header immediately | “Green right · waiting” or “Green right · road clear” as appropriate. Keep automatic grants quieter and separate from swipe counts. |
| A critical queue receives a grant | Brief check at the cleared bar | “Queue saved” once per grant batch. Read pressure **before** `_grant_groups` resets it. Never say a blocked crossing is clear until it clears. |
| A direction is unavailable | Brief static mark by the relevant stop, if present | “Crossing busy”, “Bridge closed” or “No road that way.” Suppress repeats for 0.7 s. Do not issue a command, cue or text for a short or cancelled touch. |

When a manual release also saves a queue, let the check mark convey the save and use the shared release message. Do not play two cues. Use [game_audio.gd](../scripts/game_audio.gd)'s existing voice priorities. Warnings and losses interrupt celebration. No new per-car horn, screen shake or camera zoom. In reduced motion use fixed outlines. The street and text must tell the full story when muted.

**Done when** one right swipe from a fresh Park Avenue opening produces two matching pulses and one acknowledgment in either control mode. A valid waiting green never looks rejected. An automatic grant never teaches a manual double release. Urgent pressure wins over praise without hiding the selected green. Check a curved road, a draining bridge, a train closure and an already occupied rotary.

## 03 Give each ending a next move

The frozen failure board is useful. The loss card replaces goal progress, so a player misses how close they came. A win repeats the score and offers a generic “next level.” `_reset` increments the seed, so a normal retry changes the arrivals.

| Outcome | Proposed copy and behavior |
|---|---|
| Queue Overload | “19 / 22 cars · 3 short” and “Right queue filled. Swipe right earlier.” Put a single high-contrast end marker at the failed lane **and segment**. For Flow say “Switch to right sooner.” |
| Gridlock | “4 of 4 blocked · Nothing can move.” Keep every blocked junction outlined. Offer “Clear the exit before sending more in.” Avoid claiming a particular earlier swipe would have prevented the loss without a replay proving it. |
| Finite clear | “Park Avenue clear · 22 cars.” Use one accomplishment, initially a genuine multi-crossing move if available. Then “Swipe up for Bakery District” and “Your first roundabout.” Use “First clear” only when known. |
| Endless loss | Lead with the actual failure and show points versus the pre-run record. At 930 against 1,000, “8 more cars to beat 1,000” accounts for a tie. Hide goal and cars-short copy. |
| Final clear | On Crescent Circle, “Neighborhoods complete” for that track and “Swipe up to replay.” On Hilltop Circle name Coastal Loop as endless. Never imply level 8 clears into 9. |

Keep swipe up anywhere as the primary immediate action, including its current opening northbound command. Keep “Swipe up to retry” distinct from the earlier saving move. Add a secondary **Replay same traffic** tap on the result, above the swipe prompt. Use `model.seed_value`, the same board, controls and difficulty. Start at the normal countdown with free choice of first direction. Pass a one-run seed override without consuming the next normal seed. This recreates the arrival schedule given the same decisions. Different moves can change admission timing.

Resolve the secondary tap on release. A swipe starting on that button must still retry or advance exactly once. Cancel on focus loss, multitouch or a drag. Reserve space so the button never covers the failed queue. Show the next neighborhood's name from `Traffic.LEVEL_NAMES` and a short authored line describing its mechanic. Keep the town visible and never delay input for celebration. On narrow phones, move the secondary action into the result panel if the road needs the space.

**Done when** equal seed and equal tick-stamped commands reproduce the same results, normal retry still gets fresh traffic, and swipe up from the secondary target cannot trigger both actions. Verify the 7→8, 9→10 and 11→11 transitions, ties, a first record, and both loss types. A zero-score loss never says “New best.”

## 04 Prototype nonstop trips

**“Once a car clears its first crossing, keep it moving all the way out.”** On Park Avenue, the two rightbound streets demonstrate simultaneous release. The connecting up road is where a player can earn a nonstop trip. A single gesture can open two crossings for different groups. A nonstop trip follows **one vehicle** across at least two crossings, possibly over several swipes.

The existing score rewards throughput. This adds a personal challenge about timing without creating a multiplier that encourages players to neglect a red queue. Let players ignore it and still finish every level. Start with Park Avenue and Bakery District. Market Corner has no eligible route.

**Implementation contract**

- In [traffic.gd](../scripts/traffic.gd), use one per-vehicle flag. After movement and segment advancement on each simulation tick, mark a vehicle if `segment >= 1`, it has yet to score and `stalled` is true. At final rear clearance, award a nonstop trip if the route spans at least two crossings and the flag was never set. Count a van once. Keep the existing single 10-point score event, enriching it with the vehicle ID, crossing, route length and outcome. No per-frame vehicle history.
- Count manual and automatic trips equally. Initial waits at the first light do not disqualify a car. Waiting behind another car after crossing one does. The pilot excludes timed gates. Before expanding, test whether closures make the objective frustrating. Keep it off those levels if they do. A car already counted on the winning tick stays counted, including simultaneous final clears.
- On the first success, show two short mint marks at the exit and “Nonstop through 2” using the actual crossing count. During play group successes within 0.6 s and favor warnings. Let the result supply the total. No floating text on every car. If players cannot connect the result to the car, teach it once on the approach to the second stop.
- At clear, compare against the prior **completed** run record for this level, difficulty and control mode. Examples include “4 nonstop · was 3”, “Matched your best of 4” or “One more to match 5.” Offer a tip for zero. Keep the traditional score and all six existing best arrays intact. Do not save mastery for incomplete runs. Save the new records with an explicit version and distinguish no history from zero. A playtest-only flag can hide the feature without changing a single arrival or command.

**Done when** the same commands with feedback on and off produce identical traffic, score, pressure, loss and completion ticks. Test a one-stop route, initial wait, mid-route stop, three-stop route, van, held green, same-tick finishes, zero, tie, migrated saves and replay. If players spam swipes or abandon other streets to raise this number, keep the visual flourish and drop the record.

## 05 Let players recognize their city

The barn, rotary fountain, skyline, drawbridge, stadium and conservatory give Gridlock personality. The current pause screen reduces them to eleven numbers or dashes, alongside three difficulty choices and four switches. Level 9 is already available to a new player. Its separate path is easy to miss.

- **Pause** opens a small sheet with the current neighborhood, mode, best, Resume, Neighborhoods and Settings. Keep Resume nearest the thumb in the same place on every visit. Keep the in-game speaker button. Escape backs out one layer. Returning from the background always requires explicit resume.
- **Neighborhoods** shows two labeled paths, “City route · 1–8” and “Side streets · 9–11.” Use a compact named list with a small landmark illustration, completion stamp, current selection, “Endless” for Coastal Loop, and a real unlock condition for locked entries. Show Old Town on first visit. Page long lists inside the paused sheet. Never intercept a live play swipe. Use existing palette and landmarks without loading multiple towns. A record detail belongs on the selected row. Track clears separately from access. Where history is ambiguous, leave a stamp empty and preserve access.
- **Settings** groups Single release and Continuous Flow as two named choices with a one-line explanation. Show how traffic rate and target change together. Stage mode and difficulty edits behind “Restart with changes” and allow cancel. Sound, haptics and reduced motion stay immediate. Prevent a tap on the current neighborhood from silently resetting progress.
- **Character** comes from small, earned details. For example, show a barn stamp after Market Corner and a little fountain after Bakery District. Let the landmark appear on the result and persist on the neighborhood list. Limit the first pass to these two. Keep decoration off roads and outside pressure markings.

**Done when** a first-time player can find Old Town and the active controls without sacrificing a run. Both progression tracks survive save migration. A cancelled difficulty edit leaves the same tick, seed, reservations and queues. Test scaled hit areas at compact size. A 42-unit row scaled by 667/844 occupies only about 33 screen units. Aim for at least 44 screen points on the phone and check the actual input rectangles.

## 06 Test a reason to return

Offer “Today's drive” in Neighborhoods and on the result after Park Avenue is unlocked. Start with a short Normal run on Park Avenue or Bakery District, choosing only unlocked pilot boards. Preserve the player's control mode. Show a named board, one goal and today's personal best. Completion earns a dated landmark stamp. Same-day retries reuse the seed. A missed day costs nothing.

Choose the board and seed once from the local calendar date, an explicit schedule version and the eligible list. Persist that choice so unlocking another district cannot change it midway through the day. Freeze it for a run across midnight or suspension. Use a separate daily best per control mode. Restore the ordinary level, seed sequence and difficulty on leaving. Keep ordinary saves, unlocks and scores independent. No account, remote clock, notifications or new home-screen gate.

**Done when** two offline launches on the same date reproduce the same traffic for the same inputs, a later date rotates the challenge, and a clock change cannot remove prior rewards. First test whether players willingly return to improve a record. If they cannot explain why they would, improve the core session before building a calendar.

## Evidence and limits

The review covered input, traffic, HUD, audio, saves, release screenshots and the existing automated reports. For local visual comparisons use captures 01, 05, 13–15 and 17–20 under `build/release-1.10.0/screenshots/`. These are generated files. The rendered 375 × 667 left-thumb smoke run passed across all eleven boards. It exercises synthetic touches, pause and retry. No human sessions or physical iPhone tests were conducted for this review.

[Run data](review/gridlock-1.10-runs.csv) contains 320 Normal runs with [GapPolicy](../scripts/gap_policy.gd), seeds 1725–1734, both controls, levels 1–6, 8 and 11. Offer a command before the first step and every 45 or 90 ticks thereafter, even if the policy chooses the same heading. Stop at completion, loss or 9,000 steps. The slower interval is a sensitivity check. Neither cadence represents a measured player. The seeds overlap the existing policy suite.

| Observation | Every 0.75 s | Every 1.50 s | Design implication |
|---|---:|---:|---|
| Bakery District, single release, runs reaching half pressure | 0/10 | 9/10 | Teach the bar on the first alert, even if it first appears here. |
| Downtown, single release, runs reaching half pressure | 0/10 | 10/10 | A small timing change already creates pressure here. |
| Coastal Loop, Flow, survived 150 s | 10/10 | 2/10 | Test slower thumbs before increasing demand. |
| Bakery District, single release, median nonstop cars | 12 | 2.5 | All 20 runs cleared 35 cars. Timing can distinguish equal scores. |
| Park Avenue, single release, median nonstop cars | 4 | 5 | Waiting can help a group. Avoid rewarding sheer swipe rate. |

Of 280 finite attempts, 279 cleared. The one above-target clear finished Bakery District with 36 cars. The model checks the goal after processing all crossings. A proposed “no red bars and no physical backups” badge would have gone to 261 of the 279 clears under this policy. Use it as occasional praise at most. Results from [the existing 20-seed comparison](../tests/policy_test.gd) also warrant testing the transition to Bakery District. On Normal, fixed rotation cleared 1/20 there in single release and 20/20 in Flow. Pressure-aware play cleared 20/20 in each. **Do not raise traffic globally on this evidence.**

In the CSV, `flow` is 0 for single release and 1 for Flow, `level` is one-based, `interval` is in ticks, and `won` means finite completion. `alert_count` counts half-pressure events, `peak_pressure` is the highest fraction sampled after a step, `manual_multi` counts swipes granting multiple crossings and `auto_grants` counts individual automatic reservations. `backup_count` counts newly confirmed physical blockages. A second pass on levels 2–6 and 11 matched all 240 corresponding car totals and outcomes. It counted unique scored vehicles on multi-stop roads in `through` and those meeting the proposed no-stall rule in `rolling`. Blank means unsampled. The nonstop observations were computed outside the game.

## Verification and decisions

**For each change**, add focused fixtures and run the applicable [pinned checks](../AGENTS.md#verification). Start with `tests/interaction_test.gd`, `playtest_test.gd`, `progression_test.gd` and `playable_test.gd`. Add `traffic_test.gd`, paired policy and endurance runs for model changes. Extend `tests/capture_previews.gd` with a true clear, rejected gesture, waiting green, conflicting warnings and replay. Compare 375 × 667, 390 × 844 and 430 × 932, both hands and projected axes, muted and reduced motion. Check WebKit reload, offline native persistence, focus loss and the existing responsiveness budget. Keep these proposals separate from approved design docs until implementation.

**Human pilot.** Use [the observation sheet](PLAYTEST.md) with ten first-time players. Give an uncoached first run. Then alternate which version players see first on paired traffic seeds. Test the feedback changes and the optional record separately. Give everyone a real chance to stop. Record observations by control mode and distinguish prompted trials from voluntary play.

| Question | Proposed pilot decision |
|---|---|
| Is the first move clear? | At least 8/10 swipe within five seconds unaided and predict the affected groups. Check both directions on Park Avenue. |
| Do losses feel explainable? | At least 9/10 identify the cause and 8/10 can suggest an earlier action. They should distinguish a temporary blockage from terminal gridlock. |
| Does the new goal change decisions? | At least 7/10 explain a nonstop trip and 6/10 deliberately try for another. Ask what they watched before showing the result again. |
| Is there an urge to replay? | Look for 6/10 choosing at least two voluntary retries or replays during free play. Record exits and advances separately. Compare with the baseline and check for more accidental resets. |
| Does it last beyond one sitting? | Offer an optional 48-hour follow-up without a reminder to play. Ask who reopened the game unprompted and what goal they remembered. Report counts and reasons, including nonresponses. |

These are small-pilot decision thresholds. They cannot establish retention rates. **Compare work items 01–03 against the current build first.** The most useful next result is a player pointing to a street, explaining what they would change, and swiping again of their own accord.
