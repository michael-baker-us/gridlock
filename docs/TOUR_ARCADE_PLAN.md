# World Tour arcade plan

Keep swiping as the only driving control. Ship in the existing offline game and static Pages build. Preserve individual stages and separate competition by rule set.

| Track | Acceptance checks | Status |
| --- | --- | --- |
| P0 Traffic | Seeded surges, priority ambulances and fire engines, school stops, deliveries and congestion incidents influence real arrivals or departures. Timed holds cannot manufacture gridlock. | Implemented |
| P0 Feedback | Flowing, Congested, Critical and Gridlock reflect the network. Show timed greens, linked clears, convoy, rescues, priority points, release slowdown and a gridlock pullback. | Implemented |
| P0 Replay | Optional final seconds show the backup, phase and triggering crossing without changing results. | Implemented |
| P1 Endless | Increasing traffic, varied city order and events, smooth transitions, preserved score and streak, deterministic restart. | Implemented |
| P1 Missions | Distinct goals for scrambles, bridges, uninterrupted flow, racing, buses, emergency response, canals and circulation. Use existing cities. | Implemented |
| P2 Living streets | Sidewalk and doorway activity, harbor boats, station trains, cranes, birds, crowds, restaurant hours, sunset lights, rain reflections and settling snow. Events connect scenery to demand. | Implemented |
| P2 Passport | Illustrated city stamps, regional rewards and vehicles, weekly and seasonal runs, personal records for convoy, recovery and throughput. | Implemented |
| P2 Competition | Local leaderboards and shareable result cards. Separate Queue Overload and Gridlock Only records. No account or automatic posting. | Implemented |
| Verification | Focused fixtures, regression suites, phone layout and interaction checks, export checks. Track human validation separately. | Automated checks passed |

## How to play

Open **Arcade** from the title or pause menu. Select City Survival, Endless Tour, City missions, Network trials, the weekly rally or the seasonal challenge. Each run parks the previous road. Return to road restores it. Tap Watch after a Tour loss to inspect the buildup, or Share to save a PNG without posting anything.

| Mission | Clear condition |
| --- | --- |
| Barcelona | Sustain a minute of flow with no gap longer than six seconds between finishes. |
| Tokyo | Complete five pedestrian scrambles with at least one finish per cycle. |
| Chicago | Move traffic across four bridge cycles. Empty cycles do not count. |
| Paris | Clear the rotary twelve times with less than three seconds stopped on each approach. |
| Rotterdam | Complete three safe canal openings. The count uses the worst affected queue when the barrier closes. |
| Monte Carlo | Clear 28 cars within one 45-second race window. Missed windows reset the count. |
| New York | Escort three ambulances or fire engines with less than five seconds stopped each. |
| London | Prioritize three double-deckers with less than five seconds stopped each. |

The Dutch canal mission uses Rotterdam, the existing Dutch bridge stage. No new city was added. The five-city weekly rally changes on Monday. Continue a started rally or retry the same seed to keep its original route. Three-month seasonal challenges rotate on the local calendar in December, March, June and September. They require a city clear and at least 15 trips under two seconds stopped. The date and seed stay fixed on retry.

Stamps depict each destination's road network. Collect a full region to unlock its vehicle in local traffic. Previous clears count. Competitive results stay on this device. The top five use the active route, difficulty, controls and loss rule. The three personal records track the longest quick convoy, largest simultaneous blockage recovered and most cars moved in one run.

## Build 55

[World Tour roadmap](WORLD_TOUR_ROADMAP.md) tracks the new modes, medals, title and traffic changes. The calendar follows the device date at launch. Seasonal finishes unlock Frost, Blossom, Citrus or Copper. Cycle unlocked colors and the original palette in Passport.

## Verification for build 53

[Road sweep](review/gridlock-1.38.1-sweep.csv) covers all 69 roads in both controls and all three difficulties. The pressure-aware driver met the existing 18/20 target on all 408 finite combinations. The [roadmap](ROADMAP.md) records the results and remaining player checks. The [release notes](RELEASE.md) show directional paint in the exported game.

Rotterdam now waits for each safe bridge reopening before counting it. Monte Carlo retains vehicles finishing exactly at the start of a race window. Both cases have automated fixtures.

## Verification for build 52

[Simulation data](review/gridlock-1.38-balance.csv) covers 288 Continuous Flow drives on seed 1725, with Queue overload on. The fixed driver switches axis every 120 ticks. The traffic-aware driver uses the existing GapPolicy. Points per car are the median among clears in each row.

| Difficulty | Driver | Cleared | Overload | Gridlock | Points per car |
| --- | --- | ---: | ---: | ---: | ---: |
| Normal | Fixed | 48 | 0 | 0 | 25.4 |
| Normal | Traffic-aware | 48 | 0 | 0 | 47.7 |
| Busy | Fixed | 44 | 4 | 0 | 22.2 |
| Busy | Traffic-aware | 47 | 1 | 0 | 31.5 |
| Rush Hour | Fixed | 31 | 13 | 4 | 20.7 |
| Rush Hour | Traffic-aware | 37 | 6 | 5 | 25.5 |

All drives resolved. A fixed timer can still clear every Normal stop on this seed. Queue overload remains the more common loss on Rush Hour, particularly for the fixed timer. The emergency pressure boost stops at critical to leave a recovery window. A broader sample and player sessions are needed before changing that threshold again.

- [x] All 13 release suites passed from source and the exported Web pack, including [207 Arcade checks](../tests/tour_arcade_test.gd). The Chicago regression now compares a one-second green with a 200-tick green on the same seed.
- [x] A targeted endurance sample validated 61,432 simulation steps over ten Busy routes in each control mode. The sample included the eight mission cities, Addis Ababa and Adelaide.
- [x] The Web pack passed the five-size layout checks and the 48-city art checks. WebKit and Chromium exercised the title, passport, mission, loss, replay, PNG download and Endless pause menu at 390×844.
- [x] macOS signature and archive checks passed. Xcode built the unsigned iPhone release.
- [ ] Validate on a physical iPhone and with human players. See [device acceptance](DEVICE_TEST.md). Enjoyment, retention and sustained phone performance remain unmeasured.
