# Game design

Gridlock is a real-time arcade game about reading a miniature traffic network and choosing when to move a convoy. Bellweather Quay has five signals on two one-way avenues and four single-crossing side streets. The player sees the whole board.

## Playing a shift

Read the queues and the receiving blocks. Tap to call the other street, let the automatic lights work, or swipe anywhere on the board to schedule a Green Wave. The same pack crossing two or three greens in a row is the principal payoff. A useful recovery often starts by clearing the far light first.

The first swipe can start the run. A right swipe sends Ferry, and an upward swipe sends Orchard. A swipe beginning on Market goes through its next light only. Queue cars at both entrances so either opening swipe can form a clean three-light chain. Traffic builds through alternating packs, more overlap and longer bursts. Forecasts announce the start of each round. Play again repeats the pattern in one action. A personal best gives the retry a target. The tap-only comparison keeps its own best.

- Lights normally switch after four seconds of green if the opposing approach has demand. A tap can request an early switch after two seconds of green. Both actions respect a one-second clearance.
- The wave schedules three seconds of green per selected light, three seconds apart. The preview shows when the greens can start. The swipe selects a forward, connected stretch of two or three lights. One wave can be active. Side streets owed service are accounted for before another override.
- An exit is worth 10 points. Each link between two crossings without a sustained stop adds 2 points on delivery and sounds a rising note as it occurs.
- An entrance warns at six vehicles. At eight including off-board arrivals, its danger ring fills at one second per second. It drains twice as fast below eight. A ring that reaches 15 seconds ends the run and the results identify that entrance.

## Scope and direction

The slice uses one board, one car footprint, two gestures and one authored demand script. The target session is 3–6 minutes for a player learning the controls. Measure this with people before tuning against that target.

Keep all signals in view. Preserve a readable setup, decision and result before adding more traffic types. Seeded demand is the next replayability experiment if waves earn a second run. Geometry templates, short score attacks, special vehicles and predictable rail interruptions are later possibilities. Defer road editing, lane reversals, driver personalities, weather physics, campaign, daily competition, sandbox, accounts and desktop distribution.
