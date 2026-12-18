# Traffic simulation

The fixed-step model contains directed roads, ordered junctions and per-road stop positions. Level definitions in `Traffic._build_layout` specify one to four junctions and their road directions. All world positions derive from the model. The town renderer draws matching roads, stop lines and crossing markers.

| Value | Current tuning |
| --- | --- |
| Tick | 1/60 s |
| Queue capacity | Five space units per approach or internal block |
| Space unit | 0.92 world units |
| Following gap | 0.20 world units |
| Car length and cap | 0.72 and 3.65 units/s |
| Van length and cap | 1.64 and 3.15 units/s |
| Brake acceleration | 9 units/s² |
| Car / van acceleration | 7.5 / 5 units/s² |
| Jam grace | 180 ticks |

## A global swipe

A vehicle tracks its next crossing index, front and rear bumper, speed and permission. For every crossing, collect the contiguous available prefix on the requested direction using the current state. Collect all planned grants before applying any, so a car cannot consume two stop permissions from one command. A grant takes the crossing reservation and claims capacity in the following block, if one exists. A busy crossing or insufficient capacity prevents that local release while other intersections can still move. When the last member's rear clears, the crossing becomes available. Individual vehicles advance their segment as their rear clears and score once at the final crossing.

Movement advances front to back, holding each car behind the nearest closed stop or preceding rear bumper with the required gap. Bound speed by braking distance and acceleration, then clamp movement to the available space. Each tick integrates movement, clears reservations, checks completion, processes arrivals, and updates pressure.

## Demand and failure

Each road has an independent seeded arrival schedule. The opening has visible packed traffic and waits for the first valid swipe. Arrival intervals tighten over time. Longer vans enter later layouts. Blocked boundary arrivals pause that road's schedule until the vehicle fits. Full waiting queues and blocked arrivals exceeding the available waiting capacity trigger the three-second grace timer. Moving, reserved vehicles do not consume warning time merely by being in flight. A legal release on the deadline clears the warning. Stable road and segment order resolve simultaneous failures.

## Determinism

Record each accepted gesture once with its direction and tick. Individual release events record the crossings and group sizes. The model suite covers simultaneous independent and linked releases, capacity, deadline rescue, final clearance and completion. The endurance suite validates ownership, lane gaps, closed stop lines and scoring at every tick across all four layouts. The playtest suite replays seeded commands from JSONL.
