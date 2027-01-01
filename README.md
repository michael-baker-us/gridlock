# Gridlock World Tour

**[Play in your browser](https://michael-baker-us.github.io/gridlock/)** · [Watch a preview](docs/review/life/streets.mp4) · [How to play](docs/PLAYING.md) · [Explore all 100 stops](docs/WORLD_TOUR_100.md)

One thumb controls a whole city. Hold a green long enough to clear the avenue, then switch before traffic backs up across town. Gridlock is a portrait arcade game built with Godot for iPhone, the web and macOS.

<p align="center">
  <img src="docs/review/scoreboard/run.png" width="31%" alt="Barcelona in play with the trip counter and green arrows">
  <img src="docs/review/scoreboard/night.png" width="31%" alt="Tokyo at night with a four-digit score">
  <img src="docs/review/tour100/fuji.png" width="31%" alt="A railway crossing below Mount Fuji">
</p>

## Your first drive

1. Swipe sideways to pick a city, then swipe up to start. On desktop, use the arrow keys and Enter.
2. Swipe up or down to give both vertical directions green. Swipe left or right for horizontal traffic. The mint arrows show the active phase.
3. Watch the curb lines. Switch before a queue fills, and time your green around pedestrians, trains and lifting bridges. Every car that clears its last crossing counts.

Chase faster trips and longer streaks, play the daily city or try City Survival. **Bonus** holds 21 original roads and three dispatch shifts for boats, trains and planes. Progress stays local. Live weather is optional and uses the destination's coordinates. [Privacy and data](SECURITY.md#privacy-and-local-data)

## Run from source

Install the standard [Godot 4.7.2 stable editor](https://godotengine.org/download/archive/4.7.2-stable/). Import `project.godot` and press **F5**, or run these commands from the repository root with that editor on your PATH.

```sh
godot --headless --path . --editor --import --quit
godot --path .
```

Playing from source requires no package installation or API key. For exports, install the matching templates and see the [release guide](docs/RELEASE.md#building-and-packaging).

## Explore the project

[Development and tests](docs/DEVELOPMENT.md) · [Architecture](docs/ARCHITECTURE.md) · [Game design](docs/GAME_DESIGN.md) · [Traffic rules](docs/TRAFFIC_SIMULATION.md) · [Art direction](docs/ART_DIRECTION.md)

[Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Changelog](CHANGELOG.md) · [Roadmap and verification](docs/ROADMAP.md)

## License

Original project work is available under the [MIT License](LICENSE). See [third-party notices](THIRD_PARTY_NOTICES.md) for Godot, Nunito, map data and the optional [Open-Meteo service terms](https://open-meteo.com/en/terms).
