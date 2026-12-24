# Gridlock World Tour 1.34

[Review of 1.33](GAME_REVIEW_1_33.md) · [Device checklist](DEVICE_TEST.md)

Open **Tour map → Cards** to see the selected city, start the daily city or jump to a nearby unfinished challenge. The map, list and postcards share one sheet. All 48 destinations stay open.

| Barcelona postcard | Tokyo during WALK | Completed stop |
| --- | --- | --- |
| ![Tour marks, nearby tasks and daily city](review/ui/1.34-cards.png) | ![Pedestrian crossing and blocked stop lines](review/ui/1.34-23walk.png) | ![Barcelona breakdown and earned marks](review/ui/1.34-21finish.png) |

## What's different on the road

- Tap Play or swipe up on the title to issue one vertical command. In Continuous Flow the opposite heading repeats the same request. Repeating it leaves the simulation alone. The direction stays green until another axis is requested.
- Busy and Rush Hour finish the current amber interval. They then hold green for 12 and 18 ticks respectively. An early reversal occupies one slot. Reconfirming the committed axis cancels that reversal. A closed crossing or an existing reservation still takes precedence. Single Release keeps its independent batches.
- The curb shows a steady line for green, a split line during amber and an X for a held exit or closed gate. The lower hint teaches a city's opening, previews approaching waves and yields to urgent queues. Queue rescues and the first 4× use the existing bonus cue. An exit can show the stopped time that broke a streak.
- Queue overload briefly holds the failed meter on screen. Reduced Motion skips the delay and an upward swipe can retry immediately. **Same seed** compares with the last attempt, including losses. Different progress shows cars gained or lost and cars remaining. Two clears show the largest points change. Later arrival times can vary with driving.
- Rio teaches the beach turn. Mumbai alternates the two ends. Addis Ababa concentrates pickups at the station. Port Campbell adds two-space coaches. Adelaide staggers two bursts and leaves a gap after them. The layouts keep their existing lane and turn connections.

## What earns a mark

**Visit** follows a city clear. **Local** requires finishing with the named objective. A quick trip has less than two seconds of total stopped time. Wave-road trips count their original approach even after a turn. For a safe closure, the affected queues must all stay below the critical threshold at the moment the gate closes. **Gold** uses the best completed score for the selected control and difficulty. **Rush** records a Rush Hour clear with either control. Existing version 3 records count. No new currency or unlock gates were added.

The daily city has its own dated stamp, Local objective and separate control records. It uses Normal traffic and a versioned local calendar with a 48-day rotation. Missed days carry no penalty. Bonus keeps its previous daily schedule and stamps. Leaving a daily or Special restores the parked model and camera in the current app session. Closing the process ends that session. The save writer keeps a last-known-good backup and copies damaged data aside before replacing it.

The optional Expert goals are five total lock cycles including empty returns, two rolling passes on the railway, and a complete shift with no aircraft go-arounds. The goals are independent of the ordinary clear.

## Automated evidence

All runs used Godot 4.7.2. One tick lasts 1/60 second. These synthetic controls test input timing and feasibility. They cannot measure enjoyment or retention.

- [96 paired replays](review/1.34-repeat-swipes.csv) used seed 1725 on Normal and Rush Hour. Filtering 118 redundant requests preserved all 96 scores, car counts, outcomes and finish ticks. A separate fixture inserts opposite headings every three ticks and checks events, vehicle positions and pressure during play.
- [2,304 Rush Hour runs](review/1.34-timing.csv) include every interval from 25 to 60 on seed 2547. The largest adjacent change was eight clears. On seed 1725 the 32, 33 and 34 tick counts changed from 0, 42 and 41 to 25, 31 and 29. The corresponding counts on seed 4217 were 24, 27 and 23.
- On seed 2547, queue-aware play cleared 47 cities and irregular 25–41 tick alternation cleared 32. Across each strategy's own clears, median points per car were 22.26 and 22.88. On the 32 cities both finished, the respective medians were 25.77 and 22.88. The queue-aware policy earned more points on just 13 of those 32 individual cities. The clear advantage is more consistent than the score advantage. Monitor both metrics.
- [1,440 calibration runs](review/1.34-calibration.csv) cover five seeds, both controls and all three difficulties. Gold starts at 96% of the median successful score rounded down to tens. Paris Rush Hour in Continuous Flow had no successful queue-aware sample. Its provisional 1,920 points sits below the two successful timing runs of 2,006 and 2,056. Normal Continuous Flow cleared 240/240 in this sample. The thresholds are provisional until tested with players.
- [295 Normal challenge runs](review/1.34-objectives.csv) reached every Local goal on a successful run in each control mode. Seven Single Release goals needed follow-up runs with 16-tick decisions. Check these with human players first.
- Source and exported Web pack passed the ten release suites. Five portrait sizes passed 634,746 layout checks. The rendered Tokyo scramble passed 36,944 checks. All 48 miniatures, landmark scenes and fleets passed their fixtures. Desktop WebKit and Chromium exercised Cards, today’s city, returning to the title, Tokyo WALK and Rush Hour at 390 × 844.
- The Mac export passed signature verification. Xcode built the unsigned generic iPhone target. Synthetic Mac p95 response was 32.2 ms to first rendered feedback, 18.9 ms from grant to frame and 19.0 ms from retry to movement. These timings exclude device input and display latency.

## Reproduce and follow up

Run the source import in AGENTS.md, then use the commands below with the pinned Godot executable available as godot.

```sh
python3 tools/check_release.py
python3 tools/build_release.py --web-only
python3 tools/check_release.py --pack build/web/game.pck
godot --headless --path . --script tests/tour_balance.gd -- smart 2 2547 /tmp/cities.csv
```

The weekly Pages workflow checks adjacent intervals, matched-city medians, layout and Special manifests separately from deployment. The corruption fixture intentionally produces two ConfigFile parse diagnostics. Unexpected errors, failed assertions and incomplete suites block upload.

Use opt-in playtest events to compare requests, actual phases, buffered reversals and ticks until release. Count voluntary second attempts separately from automatic progression. The [device checklist](DEVICE_TEST.md) covers either thumb, real transfer and startup, memory while parking a city, silent mode, saved progress and return visits. Human playtests, on-device verification and the full legacy endurance and 20-seed policy matrices remain separate work.
