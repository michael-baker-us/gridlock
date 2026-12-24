# Gridlock World Tour · 1.41 roadmap

The goal is a first minute worth replaying. Let players see patterns forming in the city, anticipate the next signal and measure improvement on a familiar route. Keep one-thumb input, silent visual cues, the original roads, offline saves and the uncluttered playfield.

| Priority | Milestone | Acceptance |
| --- | --- | --- |
| P0 | Traffic | Rotate commute direction by seed and simulation time. Distinguish station, school, port, stadium, crossing and rescue demand. Compare pressure-aware and clock-driven play. |
| P0 | Score | Animate points into the counter, show combo, timing, recovery and record feedback, honor reduced motion and preserve exact totals. |
| P0 | Performance | Reduce per-frame allocations, cap decorative work and profile the packaged game. Track actual phone checks separately. |
| P1 | City Survival | Stay in any one of 48 cities, escalate at 30, 60, 120, 180 and 300 seconds, pause, retry and compare times locally. |
| P1 | Living cities | Extend existing walkers, cranes, station, boats, flocks, window lights and rain with activity tied to the scene and event clock. |
| P1 | Title | Show real moving traffic and personal bests. Browsing, idling and starting must preserve the actual opening state. |
| P2 | Networks | Offer twelve objectives that depend on the road layout. Include a second working rotary and metered toll approaches. |
| P2 | Mastery | Earn individual city medals, inspect the regional collection and compare against a saved best drive during play. |
| P3 | Events | Drive a seeded five-city weekly rally, race local records and unlock seasonal cosmetics. Preserve Sunday retries across midnight. |

## Release checks

Exercise both control modes, both loss preferences, saves, pauses and retries. Run the source and exported Web suites, inspect compact portrait captures and test touch flows in browsers. Record measurements in [the release log](ROADMAP.md). Confirm heat, smoothness, thumb comfort and cue recognition on physical iPhones with players before claiming device or enjoyment targets.

## Build 56 delivery

[Streets in motion](WORLD_TOUR_141.md) tracks the visual research, all four follow-up workstreams and their checks. Watch for twin ticks on a queue bar in Busy or Rush Hour. They mean that crossing has a group waiting on red and the bar is filling faster. Select its axis to stop the extra pressure. Stay green long enough to get the group through.

## Build 55 delivery

All nine tracks have playable implementations. The [release log](ROADMAP.md) separates simulation, rendering and browser evidence from outstanding iPhone and player checks.

| Arcade | City Survival in Tokyo | Twin Circles | Coastal Ring |
| --- | --- | --- | --- |
| ![Arcade menu](review/ui/tour-arcade.png) | ![Tokyo at 11 seconds](review/ui/tokyo-survival.png) | ![Both rotaries in Swindon](review/ui/twin-circles.png) | ![Island flyover](review/ui/coastal-ring.png) |

### Start a drive

Swipe left or right on the title to pick a city. Watch a demonstration or swipe up to drive the untouched opening. In regular Tour play, the mint ring beneath the car count follows the pace of your highest-scoring clear. Look for the bouncing points counter, moving point trails and record flash. Reduced motion keeps the opening still and shows points immediately.

**Arcade → City Survival** uses the selected city. The timer displays the current tier out of six. Watch for larger bursts, shorter gaps and new priorities at 30 seconds, 1 minute, 2 minutes, 3 minutes and 5 minutes. The same-seed retry repeats the opening. Queue overload and Gridlock only have separate records.

A busy approach can change during a drive. Watch the cars arriving behind the queue. A train or stadium crowd may signal a rush, and a school bus may hold the curb. Some cities already have short approaches or back-to-back closures, so they keep their existing arrival rhythm. Crowd movement, aircraft, changing windows, rain reflections and passing cloud shadows remain cosmetic. Weather and time never choose the difficult axis.

### Network trials

Open **Arcade → Network trials** and use the page control to see all twelve. Each has fixed traffic for repeat attempts. Five trials use existing networks with route-specific objectives. Swindon, Highway Merge and Coastal Loop have trial-only changes. Their regular versions remain available. Page three has four new networks with their own geometry.

| Trial | Road | What earns progress |
| --- | --- | --- |
| Spiral climb | Spiral Terrace | Take six cars along the ramp from the lower to the upper deck. |
| Diamond | Springfield | Finish six trips from each of the two crossover approaches. |
| Twin circles | Swindon | Finish eight trips at each independently reserved rotary. |
| Tunnel relay | Milford Road | Clear six vehicles each way through the tunnel. |
| Garage rush | Garage Rush | Release ten cars from the garage. Through traffic earns points only. |
| Toll plaza | Highway Merge | Finish six from each feeder. Cars wait at the booths and need a gap to merge. |
| Tidal lane | Auckland | Complete six trips using the lane in its reversed direction. |
| Coastal ring | Coastal Loop | Take six cars around three bends and across the elevated exit. Two routes cut through the island. |
| Market hairpin | Market halls | Bring seven cars around both turns. The shortcuts meet in the courtyard. |
| Sky braid | Elevated crossing | Clear six trips over and six under. The ramps meet traffic at four different lights. |
| Orchard bypass | Country rotary | Send six vehicles through the circle and six around the bypass. |
| Nested bends | Lakeside | Complete five trips on each loop. Watch the different return times along the four-stop spine. |

### Come back and improve

- **Passport** keeps three medals per city. Earn a streak of six, finish with 60% quick trips or help one priority vehicle arrive on time. You can collect the three medals on different clears. Complete a region for its vehicle.
- **Weekly rally** carries score through five cities. Monday brings a new route. An active run and its retries keep their original week.
- **Seasonal challenge** requires a city clear and 15 trips with less than two seconds stopped. Win Frost, Blossom, Citrus or Copper and switch themes in Passport. Original colors remain available.
- **Records** are local. Difficulty, controls and loss settings have separate rankings. Save a result card to share manually.

### Reproduce the checks

Use Godot 4.7.2. The release suite includes [the roadmap fixture](../tests/world_roadmap_test.gd). The second command checks 20 Rush Hour seeds per city. The third runs every trial under all control and difficulty combinations with per-tick geometry checks. The final two commands compare pressure-aware choices against switching every two seconds in Rush Hour.

```sh
python3 tools/check_release.py --godot "$GODOT"
python3 tools/road_sweep.py --godot "$GODOT" --tour-rush
"$GODOT" --headless --path . --script tests/endurance_test.gd -- --trials-only
"$GODOT" --headless --path . --script tests/tour_balance.gd -- smart 2 1725 "$PWD/smart.csv"
"$GODOT" --headless --path . --script tests/tour_balance.gd -- 120 2 1725 "$PWD/fixed.csv"
```
