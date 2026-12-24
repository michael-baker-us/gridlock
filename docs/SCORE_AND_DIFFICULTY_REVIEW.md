# Gridlock 1.33 · Scoring and difficulty review

**On Rush Hour, switching every half second cleared all 48 cities in 1.32.** The same strategy earned 19.7 median points per car, slightly ahead of the queue-aware controller’s 19.1. The old rules made fast, repetitive swipes an excellent choice. The small score gain at the top of the screen gave players little information about which crossing made the difference.

![Tokyo showing a 4× streak and grouped scores, an amber change during a walk phase, and the Barcelona results breakdown](review/ui/score.png)

## What to play for

Finish the required number of trips to clear a city. On a replay, try to beat your best score with the same traffic. Look one crossing ahead for cars about to stop, keep the current axis green through the last useful group, and switch early enough to protect the next queue.

- A car earns 10 points when its rear clears its last crossing. Add 10 for a short wait, losing one for every full half-second stopped. A multi-crossing trip that keeps rolling after its first clearance earns 5 extra.
- Every three consecutive trips with **under two seconds stopped per car** raise the next quick trip’s multiplier. Trips 1–3 pay 1×, 4–6 pay 2×, 7–9 pay 3×, then 4×. A rolling trip with no wait can earn 100. A car stopped for exactly two seconds earns 16 before any Nonstop bonus and resets the streak. Previously earned points stay banked.
- Simultaneous finishes use the multiplier at the start of that tick. A late trip pays 1× and breaks the streak for the next tick. Time without a finish does nothing. Waiting behind a gate still counts.
- The three marks under the multiplier show progress. Gold gains include multiplied points. The double slashes flag a Nonstop trip. Nearby finishes at one exit can share a total. The HUD shows up to three labels and prioritizes warnings. Results separate car, short-wait, Nonstop and streak points.
- Earlier records stay archived. Each city, difficulty and control mode gets a fresh local best. Daily stamps, clears, unlocks and Nonstop history carry forward. The three special transport shifts keep their own rules.

## Where the difficulty comes from

The first green is immediate. During a World Tour axis change, amber lets already admitted traffic finish. New traffic follows the chosen green automatically. Swiping the other way on that same axis preserves the countdown. Switching axes again restarts it. The arc, split roadside marks and wait prompt explain why a rapid reversal delays the next release.

| World Tour setting | Continuous Flow change | Full queue, Continuous Flow | Full queue, Single Release |
| --- | ---: | ---: | ---: |
| Normal | Immediate | 4.50 s | 5.00 s |
| Busy | 0.25 s | 3.60 s | 4.60 s |
| Rush Hour | 0.55 s | 3.33 s | 4.33 s |

Times assume five stopped spaces charging continuously at a standard approach. In 1.32 the equivalent Rush Hour limit was six seconds. Single Release has no amber delay. Both controls face a final rush when the car counter reaches two thirds. Newly scheduled ordinary intervals shrink 16%. Timed closures and dedicated wave clocks stay fixed.

The first pass made Single Release too demanding, with 31 of 48 Rush Hour stops cleared. Single Release now has more time to serve one heading at a time. Timed approaches get extra capacity for waiting, including during closures. Seven bottlenecks get extra arrival spacing on Rush Hour. Milford Road can now send a short waiting convoy through its shared tunnel when there is room beyond it. Only one end holds the reservation.

## What changed in simulation

[Download 1,872 runs](review/gridlock-1.33-balance.csv). Each cell counts cities cleared out of 48 on seed 1725. The arrow goes from 1.32 to 1.33. Fixed strategies alternate horizontal and vertical regardless of traffic. The queue-aware strategy uses the existing GapPolicy every 45 ticks (0.75s). These controllers have no human reaction delay.

| Strategy | Normal | Busy | Rush Hour |
| --- | ---: | ---: | ---: |
| Switch every 0.5s | 48 → 47 | 48 → 47 | 48 → 0 |
| Switch every 2s | 48 → 48 | 48 → 44 | 45 → 27 |
| Switch every 4s | 48 → 48 | 47 → 46 | 44 → 6 |
| Queue-aware Flow | 48 → 48 | 48 → 48 | 48 → 42 |
| Queue-aware Single Release | 48 → 48 | 48 → 48 | 48 → 42 |

The half-second strategy repeatedly interrupts the 0.55s change. Its zero clears are a direct timing consequence. The two-second strategy is a more useful comparison. It earned 17.3 median points per car on Rush Hour against 24.4 for queue-aware Flow. Queue-aware Flow encountered an alert in 43 cities, up from 18. Its median peak queue rose from 37% to 68% of the limit. The score scale changed, so compare strategies within a version.

On seed 1725, the six Flow misses cleared on a second pass at 37 ticks per decision, except Tokyo which cleared at 48. All six Single Release misses cleared at 37. These retries are separate from the table. On seed 1726, queue-aware play cleared 37 cities in each mode and fixed two-second switching cleared 29 on Rush Hour. This second seed accounts for the other 432 runs, all on 1.33.

Reproduce a row with Godot 4.7.2. Use smart, single or the fixed interval in ticks. The optional final argument changes the decision interval for the queue-aware strategies. The baseline used the same probe against the 1.32 pack from revision 3af803f.

```sh
godot --headless --path . --script tests/balance_probe.gd -- /tmp/flow.csv smart 1725
godot --headless --path . --script tests/balance_probe.gd -- /tmp/retry.csv smart 1725 37
godot --headless --path . --script tests/balance_probe.gd -- /tmp/fixed.csv 120 1725
```

## Design references and remaining questions

[SHMUP Creator’s scoring guide](https://www.shmupcreator.com/doc/?docs=shmupcreator/making-a-game/scoring-systems) describes arcade chains and multipliers. Gridlock uses trip quality to keep the chain alive because players cannot control the gap between arrival waves. [Apple’s motion guidance](https://developer.apple.com/design/human-interface-guidelines/motion) informed the short, local response and stationary Reduced Motion treatment. [Xbox Accessibility Guideline 108](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/108) informed separate adjustments to timing, demand and recovery across settings. The numerical thresholds come from the game experiments.

Human testing should check whether a new player can explain a streak loss, notices amber in time and chooses to retry the same traffic. Fast alternating still scores well on Normal and Busy. Watch whether players keep doing it after learning to read the board. On a physical iPhone, check crowded exits in rain and at night, and whether the multiplier is readable with one thumb in motion. Enjoyment and retention still need human testing.
