# Game design

Gridlock is a one-thumb directional traffic game. Every swipe is a single global command. All eligible groups traveling in that direction, at every intersection, advance together. Painted road arrows show travel direction and brackets surround the eligible cars. Each crossing holds an exclusive reservation until its last rear bumper clears. When the downstream block fills, released cars stop behind the queue and can physically obstruct the crossing. Amber corner markers identify these blockages.

## Levels

| Level | Layout | Clear target |
| --- | --- | --- |
| 1 · Market Corner | One intersection, north and east traffic | 12 vehicles |
| 2 · Park Avenue | Two connected intersections, two parallel eastbound roads and a shared northbound road | 22 vehicles |
| 3 · Bakery District | Three conventional intersections and a controlled roundabout, all four travel directions, linked east and south approaches | 35 vehicles |
| 4 · Downtown | Four connected intersections, one-way linked streets forming a clockwise loop | Endless |

The four neighborhoods have distinct scenery, with continuous rendered streets, a river bridge on Park Avenue and a landscaped controlled roundabout at Bakery District’s fourth junction. Later levels introduce more simultaneous queues, longer paths, vans and rotating traffic bursts. Arrival intervals gradually fall after the first 12 seconds. The first two boards introduce the controls at a forgiving pace; on the third and fourth, choosing the most pressured direction becomes more important. Swiping right on Park Avenue can send traffic through both intersections at once. Downtown has four linked streets around its central park. Each direction can advance traffic at both stops along its street. A circular dependency between backed-up crossings can create genuine network gridlock. The player decides when to release different directions to avoid congestion across the network. In Bakery District, eastbound and southbound traffic enters the roundabout on the corresponding global swipe and follows its curved path before exiting in the original direction. A group reserves the circle until its last rear bumper clears. The short internal approaches hold three units, so a single direction swipe can drain the roundabout while feeding the upstream crossing with safe bumper spacing.

## Scoring and pressure

Each car or van scores 10 points after its rear bumper clears the final stop. A car uses one space unit and a van two, with five units per regular block and three per roundabout approach. A swipe releases the entire eligible group at each free crossing. Bumper spacing keeps cars safe if the next block fills. Full waiting queues get persistent amber curb marks, and amber brackets identify releases that may overfill the next block. A stopped car occupying the intersection creates a visible amber blockage. Partial blockages can be cleared with directional swipes. Gridlock freezes the board only once every crossing is physically obstructed, all cars are stopped, and no swipe can release traffic. The result marks each blocked crossing red and explains the loss. The first three layouts have an exit path from every crossing and allow recovery from congestion. Clear a target to unlock the next level. Swipe up anywhere to restart or advance, sending the first eligible northbound groups. The final layout is an endless high-score run with increasing traffic pressure.

## Phone interaction

Every gameplay touch starts from any comfortable thumb position. Cardinal and projected diagonal swipes are accepted. The travel threshold is 24 logical units. A short drag previews all affected groups. The first available multi-crossing release receives a brief contextual swipe hint, which disappears once learned. The first available roundabout release receives a contextual directional hint as well. A single contact commits one global command. Taps, cancelled touches and additional fingers cannot release traffic. The pause menu offers unlocked levels, sound, haptics and reduced motion. Pause on focus loss and resume explicitly. The camera frames all of the playable queues in portrait.

Version 1.1.0 implements the user's simplified global-control mechanic and replaces the earlier intersection-specific Green Wave scoring. The original proposal remains available for context. Targets and arrival intervals are subject to human playtesting.
