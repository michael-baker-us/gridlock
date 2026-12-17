# Gridlock

Time a series of green lights, send a convoy through Bellweather Quay and keep one blocked street from backing up the town. Gridlock is a browser-based arcade traffic game. This build is the first playable slice.

## Run locally

Use a supported Node.js version listed in `package.json`.

```sh
npm ci
npm run dev
```

Open the URL Vite prints. Swipe right or up on the board to start. You can also tap a signal or select **Start shift**. Use a browser with WebGL 2.

| Action | Mouse or touch | Keyboard |
| --- | --- | --- |
| Request a signal change | Tap a light | Select a light with the arrow keys and press Enter |
| Send a Green Wave | Swipe right for Ferry or up for Orchard. Start on Market for a two-light wave. | Press Space at the first light, extend with arrow keys and press Space again |
| Pause | Pause button | Escape |
| Retry after loss | Play again | R |

The lights serve traffic automatically. A tap requests an early switch. A wave times the greens for a car traveling at cruise speed, so check that the next block has room before releasing a convoy.

## Development

```sh
npm test
npm run build
npm run preview
```

Append `?taps` to compare the opening with wave input disabled. In development, use `?jam` for the backed-up Market fixture. Try releasing Ferry immediately, then retry and tap Station first. The normal run uses one repeatable arrival schedule.

- [Game design](docs/GAME_DESIGN.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Traffic simulation](docs/TRAFFIC_SIMULATION.md)
- [Art and audio direction](docs/ART_DIRECTION.md)
- [Roadmap and playtest](docs/ROADMAP.md)
- [Original proposal](GRIDLOCK_PROPOSAL.md)
