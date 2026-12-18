# Game design

Gridlock is a one-thumb directional traffic game. Every swipe is a single global command. All eligible groups traveling in that direction, at every intersection, advance together. Painted road arrows show travel direction and brackets surround the eligible cars. The junction surface remains clear until a release or warning briefly pulses. A crossing occupied by conflicting traffic waits until its current reservation clears. A car with insufficient downstream space also waits.

## Levels

| Level | Layout | Clear target |
| --- | --- | --- |
| 1 · Market Corner | One intersection, north and east traffic | 12 vehicles |
| 2 · Park Avenue | Two connected intersections, two parallel eastbound roads and a shared northbound road | 22 vehicles |
| 3 · Bakery District | Three intersections in an L, all four travel directions, connected northbound and westbound roads | 35 vehicles |
| 4 · Downtown | Four connected intersections, two parallel northbound roads and eastbound and westbound streets | Endless |

Later levels introduce more simultaneous queues, longer paths and vans. Swiping right on Park Avenue can send traffic through both intersections at once. Downtown allows an up swipe to advance eligible cars along both northbound streets and at multiple linked stop lines. The player decides when to release different directions to avoid congestion across the network.

## Scoring and pressure

Each car or van scores 10 points after its rear bumper clears the final stop. A car uses one space unit and a van two, with five units per block. Each swipe grants a legal prefix to all eligible crossings, limited by capacity. Queues that stay full for three seconds cause a jam. Warning marks visibly drain and the loss freezes the board. Clear a target to unlock the next level. Swipe up anywhere to restart or advance, sending the first eligible northbound groups. The final layout is an endless high-score run with increasing traffic pressure.

## Phone interaction

Every gameplay touch starts from any comfortable thumb position. Cardinal and projected diagonal swipes are accepted. The travel threshold is 24 logical units. A short drag previews all affected groups. A single contact commits one global command. Taps, cancelled touches and additional fingers cannot release traffic. The pause menu offers unlocked levels, sound, haptics and reduced motion. Pause on focus loss and resume explicitly. The camera frames all of the playable queues in portrait.

Version 1.1.0 implements the user's simplified global-control mechanic and replaces the earlier intersection-specific Green Wave scoring. The original proposal remains available for context. Targets and arrival intervals are subject to human playtesting.
