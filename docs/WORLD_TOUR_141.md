# World Tour 1.41 · Streets in motion

## Build plan

| Order | Work | Check |
| --- | --- | --- |
| 1 | Give the miniature cities depth. Test cast shadows, cooler shade, warmer sun, illuminated shopfronts and moving water against identical cameras. | Compare the same seed in daylight and wet night scenes. Check road paint, warning bars, car colors, reduced motion and both renderers. |
| 2 | Make Rush Hour respond to how well the player serves actual demand. Preserve the opening, the two loss options and the safety of crossings. | Compare six fixed rhythms with queue-aware play across all 48 cities. Check 20 seeds per city for solvability. |
| 3 | Add original networks to Arcade. Use the same sightline, reservation and bumper checks as the Tour. | Drive every trial with both controls and all difficulties. Check flyovers, switches and distinct objectives. |
| 4 | Give districts specific activity and materials. Keep added movement inside relevant sites and bound rendering work. | Inspect a portrait gallery and count the busiest scenes. |
| 5 | Reduce expensive frame work and profile a packaged build for 15 minutes. | Report median, p95, p99, worst interval and the fraction below 18 ms. Keep phone testing open. |

## Design references and decisions

- [Apple’s game interface guidance](https://developer.apple.com/design/human-interface-guidelines/designing-for-games) and [smaller screen guidance](https://developer.apple.com/documentation/metal/adapting-your-game-interface-for-smaller-screens) inform the hierarchy. Keep the strongest moving contrast at the queue. Make the street itself carry urgency. Preserve one-thumb play and avoid adding floating event messages.
- [Townscaper’s approach to contextual construction](https://www.gamedeveloper.com/game-platforms/how-townscaper-works-a-story-four-games-in-the-making) suggests composing details around connected structures. Use existing lots and local coordinates to place architectural accents. The visual goal is a miniature district with readable silhouettes.
- [Barcelona Tourism](https://www.barcelonaturisme.cat/wv3/en/page/19/eixample.html) describes the Eixample chamfers. Extend the garden courtyards and roof terraces. [MAM Rio](https://mam.rio/lugar-de-estar/avenida-atlantica-ev/) documents the stone wave promenade. Keep the wave visible behind a moving beachfront. [GO TOKYO](https://www.gotokyo.org/en/spot/78/index.html) places the crowds at the Shibuya scramble. Frame the crossing with lit buildings and preserve the actual pedestrian phase.
- [FHWA signal timing](https://ops.fhwa.dot.gov/Publications/signal_timing/04.htm) discusses timing a green around arriving vehicles and gaps. Use visible waiting groups to create decisions. Never detect or penalize a rhythmic gesture directly. [Crossover intersections](https://highways.fhwa.dot.gov/safety/intersection-safety/intersection-types/crossover-intersections) illustrate how relocating conflicts changes which traffic can proceed. Use actual paths with distinct conflict points.
- [Godot’s 3D optimization guide](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html), [directional lighting](https://docs.godotengine.org/en/stable/classes/class_directionallight3d.html) and [pipeline compilation guidance](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html) favor a constrained shadow pass, shared geometry and reuse. [Apple’s performance guidance](https://developer.apple.com/documentation/Metal/improving-your-games-graphics-performance-and-settings) motivates recording frame intervals as well as average fps. Test with the same renderer and device before drawing conclusions.

## What changed

### Reading traffic

Try **Busy** first in Continuous Flow. Wait through the opening until a group forms on red. Twin white ticks at the moving end of the bar mean the group is adding pressure faster. Call its green to stop that increase. On **Rush Hour**, hold the light long enough to drain the group. Letting one driver through can leave half the wait on the bar when two stopped spaces remain.

A critical save always resets the meter. Single Release, Normal, timed obstacles and narrow networks have separate recovery rules. Paired gates retain their original pressure timing. The [design notes](GAME_DESIGN.md) cover exceptions, timing and weights. A timed closure still counts against the queue. Queue Overload can still be switched off.

### Four new routes

Open **Arcade → Network trials** and tap the page control twice. All four routes have fixed traffic for repeat attempts. Their regular Bonus boards keep their original layouts.

| Market hairpin | Sky braid |
| --- | --- |
| ![Market district hairpin and two shortcuts](review/ui/141-market.png) | ![Flyover crossing the lower carriageway](review/ui/141-braid.png) |
| Guide seven cars around the market. Change phases for the northbound leg, then catch them on the way back. | Send six over and six under. The two streams can pass each other in the middle. Watch the lights at the ends of the ramps. |

| Orchard bypass | Nested bends |
| --- | --- |
| ![Orchard lanes and rotary](review/ui/141-orchard.png) | ![Short and long loops on a four-stop street](review/ui/141-bends.png) |
| Get six exits from the rotary and six along the bypass. Give cars on the outside a gap to rejoin. | Clear five trips on each return route. The inner loop delivers its traffic back to the spine first. |

### City lighting and movement

The pairs below use the same 390 × 844 view, Normal traffic, seed 1725 and 399 simulation steps on the Mobile renderer. Open an image to see it at full size.

| 1.40 | 1.41 |
| --- | --- |
| ![Barcelona before](review/ui/140-barcelona.png) | ![Barcelona with shaded courtyards, planted blocks and spire details](review/ui/141-barcelona.png) |
| ![Tokyo before](review/ui/140-tokyo.png) | ![Tokyo in the rain with lit tower lattice and shop displays](review/ui/141-tokyo.png) |
| ![Rio before](review/ui/140-rio.png) | ![Rio with wave glints, board riders and moving gondolas](review/ui/141-rio.png) |

Seattle’s wheel turns with the cabins hanging upright. Cable cars move in opposite directions over Rio and La Paz. Visitors climb New York’s red steps. Passengers move on platforms, people carry umbrellas in rain and birds circle the mountain and wildlife sites. Decorative motion shares one instance batch. Reduced Motion holds its animation clock at zero. The actual pedestrian crossing in Tokyo still runs on the traffic clock.

### Performance work

The game now loads baked scenery for six alternate layouts. Vehicle paint variants reuse indexed material slots. Headlights and contact shadows share one pass over moving vehicles. The soft shadow texture is generated once. A single directional shadow map covers the miniature neighborhood. The visual cost of that new pass is included in the packaged benchmark.

## Results

Every World Tour city cleared at least 18 of 20 Rush Hour seeds with the queue-aware driver. Across seeds 1725 through 1744, that was **934 clears, 15 overloads and 11 gridlocks**. The driver chose a direction every 45 simulation ticks. All runs used Continuous Flow with Queue Overload enabled. [Results by city](review/gridlock-1.41.0-rush.csv)

| Driver on seed 1725 | Clears in 1.40 | Clears in 1.41 |
| --- | ---: | ---: |
| Read queues every 0.75 seconds | 48 | 47 |
| Alternate every 0.75 seconds | 48 | 42 |
| Alternate every 1 second | 41 | 27 |
| Alternate every 1.25 seconds | 44 | 38 |
| Alternate every 1.5 seconds | 45 | 35 |
| Alternate every 2 seconds | 43 | 36 |
| Alternate every 2.5 seconds | 41 | 25 |

Fixed rhythms finished **203 of 288** matched attempts, down from **262**. Four more timings at 20, 30, 40 and 51 ticks cleared 35, 30, 39 and 33 cities respectively. None of the ten fixed timings cleared all cities. Some remain strong. The 75-tick rhythm scored more total points than the queue-aware driver despite losing ten cities. This is a single-seed strategy comparison. More player sessions are needed to assess difficulty and scoring incentives. [Strategy results and points](review/gridlock-1.41.0-cadence.csv)

On a second seed, 2547, the [weekly timing check](review/gridlock-1.41.0-timing.csv) covered every interval from 25 through 60 ticks, randomly varying intervals of 25–41 ticks and queue-aware play. These 1,824 runs produced 47 queue-aware clears, 28 for varying intervals and at most 42 for a fixed interval. Median points per vehicle on cities cleared by both the queue-aware and varying drivers were 27.19 and 23.29 respectively. The largest change between adjacent timings was ten cities, right at the limit used by [the regression check](../tools/check_timing.py).

The twelve trials cleared in all 72 combinations of controls and difficulty. The geometry, reservation, capacity and scoring checks covered 158,552 simulation ticks. The all-city scenery test found 48 primary landmarks, 48 companion scenes, 48 distinct fleets and no footprint errors. Its seasonal sample used at most 105 of the 288 moving instances. [Release verification and open phone tests](ROADMAP.md)
