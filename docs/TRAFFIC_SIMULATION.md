# Traffic simulation

Bellweather Quay has six fixed one-way routes. Each route is an ordered list of stop lines and an exit, with a stable axis and world origin. No trip changes destinations in flight. A route owns its cars in front-to-back order and an off-board arrival count.

## Time and motion

- Each tick represents 1/30 second. Positions use integer thousandths of a scene unit and cruise is 120 units per tick.
- A car moves toward cruise with bounded acceleration. Its braking limit follows the distance to a closed line or its leader. A final clamp preserves the gap.
- A car near a green may enter only when the conflict area is empty and the leading car leaves space to clear the crossing. The claimant owns the intersection until its rear clears. A route is single file, so followers cannot use the reserved receiving space.
- A switch closes admissions, waits one second and checks the occupant before opening the other axis. One car per intersection provides a simple safety model. A visible blocked signal indicates green with inadequate space beyond it.

## Tick order

1. Accept queued commands in arrival order and advance due phase transitions.
2. Add scheduled trips and spawn waiting arrivals where space exists.
3. Move cars in fixed route order and front-to-back order within each route. Claim and release crossings, record clean links and deliver trips.
4. Recount first-signal queues, update danger rings and resolve loss in fixed approach order.

Wave preview and commitment use the same planner. It finds the earliest safe common start by subtracting the travel offset from each light's availability. Scheduled windows take priority while still honoring clearance. A chain link survives brief speed changes and breaks after nine consecutive ticks below a tenth of cruise.

The Market fixture puts stopped cars beyond a green to expose spillback. Tests exercise blocked entry, clearance, recovery by serving Station first, deterministic replay, trip conservation, spacing and last-tick danger recovery.

When adding seeded arrivals, derive the demand schedule independently of player actions and test rolling demand against observed service rates. Store seed, board and rules revision with replay commands. Add shortest-path routing only when a board can offer a route choice. Screen any future template for valid routes, clear sight lines, enough storage, predictable travel time and recoverability.
