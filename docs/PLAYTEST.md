# Playtest guide

Test whether first-time players understand that a green phase serves both directions on an axis, and whether managing multiple queues is enjoyable. Recruit ten players, including left-handed and casual players, and repeat on a physical iPhone when one is available.

## Launch

The default Mac export is `build/release-1.50.0/macos/Gridlock.app`. Use the ordinary app for title browsing and first-launch tests. An isolated logged session opens a drive directly. Global sessions start at Market Corner by default. Add `--level=22` for Barcelona or another [internal road number](DEVELOPMENT.md#reproduce-a-drive) for a focused test.

```sh
open -n -a "$PWD/build/release-1.50.0/macos/Gridlock.app" --args -- --playtest=global --seed=1701
open -n -a "$PWD/build/release-1.50.0/macos/Gridlock.app" --args -- --playtest=global --level=22 --seed=1701
```

Use a different starting seed for each participant. The old `single` and `linked` playtest arguments select starting levels one and two. The current game uses global swipes in either layout.

Continuous Flow is the default. Add `--single-release` for a paired classic session. On Downtown, check that players anticipate both up/down directions from a vertical swipe and both left/right directions from a horizontal swipe. On Old Town, observe whether a single up swipe carries later arrivals through the three intersections when the road is open. Observe whether players understand that their selected green phase persists, anticipate when to switch, and prefer the additional control over light timing. Logs include the control mode for each run.

## Session

1. Allow the player to start unaided. Record the time to first valid swipe and whether the player predicts all the affected groups.
2. On World Tour, ask the player to choose a different city, clear a drive and try to beat their score with the same seed. For Bonus progression, follow the six chapters and record first-attempt clears, retries and time to clear. Record whether each new decision is understood without coaching. Observe whether they deliberately release parallel roads and recognize a blocked downstream block. Observe whether players recognize bridge and train closures, clear temporary backups after reopening, and understand the long curved links and skewed straight crossings in the new-neighborhood series. Note where each swipe begins and any unintended direction or extra contact.
3. Observe whether the player notices the growing bars and rescues a queue. After an overload, ask which road waited too long and which swipe would have saved it. Observe partial spillback and how the player clears it. On gridlock, ask why all intersections stopped and which earlier release could have prevented the loss. Record voluntary retries and preference among layouts.
4. Repeat with sound and haptics disabled and with both thumb grips. Record actual grip changes and missed input.

The optional local JSONL logs contain tuning version, control mode, difficulty, level, seed, tick, direction, count of affected crossings, gesture outcome, scoring, congestion, overloads, gridlocks and completion. They contain no touch coordinates or player identity. Regular play creates no log. Playtest starts use separate preference files. Summarize local logs with `python3 tools/summarize_playtests.py "$HOME/Library/Application Support/Godot/app_userdata/Gridlock/playtests"`. Results are grouped by tuning version, difficulty and control mode. Older logs use single-release controls and logs without a difficulty use Normal.

## Current observation sheet

Use anonymous participant IDs and record only observations from actual sessions. For the Bonus comparison, start everyone in Market Corner with sound and haptics enabled, then repeat selected trials with feedback disabled. Let players reach and try the other layouts at their own pace and use isolated later-level launches for participants who do not unlock them during the allotted session. Record the preferred layout and actual voluntary retries without coaching. See the [current roadmap gates](ROADMAP.md#current-roadmap-acceptance) for the targets.

| ID | Seed | First swipe ≤5 s | Predicts affected groups | By run 3 chooses pressured direction / explains block | Explains roundabout | Identifies jam / saving move | Preferred layout | Voluntary retries | Grip changes / notes |
| --- | ---: | --- | --- | --- | --- | --- | --- | ---: | --- |
| 01 | 1725 | | | | | | | | |
| 02 | 1735 | | | | | | | | |
| 03 | 1745 | | | | | | | | |
| 04 | 1755 | | | | | | | | |
| 05 | 1765 | | | | | | | | |
| 06 | 1775 | | | | | | | | |
| 07 | 1785 | | | | | | | | |
| 08 | 1795 | | | | | | | | |
| 09 | 1805 | | | | | | | | |
| 10 | 1815 | | | | | | | | |

Score comprehension, anticipation, fairness and voluntary replay against the roadmap targets. Keep genuine human observations distinct from the automated policy and touch results. This sheet is intentionally awaiting participant data.


## Historical feedback and replay comparisons

Current sessions use schema 6 with scoring version 4. Compare results within a scoring version. The following notes describe earlier study designs.

Version 1.11.0 exposes the review's feedback, results, mastery, neighborhood and daily improvements. Use a baseline 1.10.1 build and counterbalance initial version order. Use the same seed for paired sessions. Add `--hide-mastery` to hide the nonstop prompts and results without changing traffic. A returning participant can use `--playtest=global --returning-profile=participant_01` to retain isolated settings and progress across launches. Fresh playtest launches have process-specific saves.

Version 5 logs record explicit start reasons, the prior outcome, active result-to-choice milliseconds, zero-grant green choices, daily date and nonstop totals. The summarizer reports voluntary retries and replays against observed losses and clears. Older logs lack reliable retry intent. Collect player feedback about the new goal and whether they deliberately replay. Actual voluntary return visits and retention still require participants.

Version 1.33 uses schema 6 with scoring version 3. Score events include the quick-trip flag, multiplier and extra points. Run summaries add streak points and the longest streak. Check whether a player can describe the three quick trips, spot amber and recover after switching too soon.

Version 1.20 introduced schema 6 with scoring version 2, per-trip awards, total base, wait and Nonstop points, cleared stopped ticks, capped trips and unfinished stopped ticks. The summarizer groups scores by scoring version as well as difficulty and controls. Use the same traffic to compare score comprehension, repeat attempts and whether players attend to long queues.
