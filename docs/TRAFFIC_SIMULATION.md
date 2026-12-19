# Traffic simulation

The fixed-step model contains directed roads, ordered junctions and per-road stop and clearance positions. Level definitions in `Traffic._build_layout` specify one to four junctions and their road directions. All world positions derive from the model. The town renderer draws matching roads, stop lines and crossing markers.

| Value | Current tuning |
| --- | --- |
| Tick | 1/60 s |
| Queue capacity | Five space units per regular block; three in the shorter roundabout approaches |
| Space unit | 0.92 world units |
| Following gap | 0.20 world units; expanded to 0.36 on the curved roundabout path |
| Car length and cap | 0.72 and 3.65 units/s |
| Van length and cap | 1.64 and 3.15 units/s |
| Brake acceleration | 9 units/s² |
| Car / van acceleration | 7.5 / 5 units/s² |
| Queue pressure saturation | 180 ticks |
| Confirm physical blockage / network deadlock | 6 / 12 ticks |

## A global swipe

A vehicle tracks its next crossing index, front and rear bumper, speed and permission. For every crossing, collect the available group on the requested direction using the current state. Collect all planned grants before applying any, so a car cannot consume two stop permissions from one command. A grant takes the crossing reservation. In-flight vehicles count toward the next block’s occupancy. Outside admissions respect the marked capacity, while internal releases can temporarily exceed it. Bumper constraints cause spillback from a full block into its upstream crossing. A busy crossing rejects local releases while other intersections can still move. When the last member's rear clears, the crossing becomes available. Individual vehicles advance their segment as their rear clears and score once at the final crossing.

The roundabout is a shared, exclusive final crossing of eastbound and southbound roads. Its path is baked from a curve through the same clockwise circle, with linear approach and exit continuations. The model derives entry, rear-clearance and internal capacity from the path geometry. The camera and car heading use the same modeled coordinates. The curved vehicle-body clearance and raised island clearance are checked in the endurance suite.

Movement advances front to back, holding each car behind the nearest closed stop or preceding rear bumper with the required gap. Bound speed by braking distance and acceleration, then clamp movement to the available space. Each tick integrates movement, clears reservations, checks completion, processes arrivals, and updates pressure.

## Demand and failure

Each road has an independent seeded arrival schedule. The opening has visible packed traffic and waits for the first valid swipe. In tuning version 8, the base arrival intervals are 3.5, 3.4, 3.8 and 3.4 seconds respectively. The longer Bakery District interval accommodates the new curved crossing. After 12 seconds, it decreases by 0.03 seconds per elapsed second, bounded at 1.25 seconds before pattern factors. From 12 seconds in levels three and four, a nine-second surge rotates among roads; the active road has a 0.76 interval multiplier and the remaining roads use 1.07. Longer vans enter later layouts. Blocked boundary arrivals pause that road's schedule until the vehicle fits. Full waiting queues and blocked arrivals activate a persistent amber warning. Its urgency saturates at 180 ticks for the automated pressure-aware policy. A full queue can always wait. A crossing is visibly blocked after six successive ticks with a stalled vehicle physically overlapping its reserved crossing. Every crossing must be blocked, every vehicle must have stopped, and no direction may grant a release for twelve successive ticks before a global loss is emitted. Downtown’s directed four-street cycle allows this state to emerge from actual traffic. Active motion or an open crossing resets the deadlock confirmation.

## Determinism

Record each accepted gesture once with its direction and tick. Individual release events record the crossings and group sizes. The model suite covers simultaneous independent and linked releases, capacity, recoverable spillback, a real network deadlock from ordinary swipes, final clearance and completion. The endurance suite validates ownership, lane gaps, closed stop lines, curved body and island clearance, and scoring at every tick across all four layouts. The playtest suite replays seeded commands from JSONL.
