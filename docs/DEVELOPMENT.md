# Developing Gridlock

[Play and controls](PLAYING.md) · [Architecture](ARCHITECTURE.md) · [Release builds](RELEASE.md) · [Contributing](../CONTRIBUTING.md)

## Install and run

Use the standard [Godot 4.7.2 stable editor](https://godotengine.org/download/archive/4.7.2-stable/). Install matching export templates through **Editor → Manage Export Templates** for packaging. Use Python 3.11 or later for the full set of repository tools. No package manager, plug-in or secret is required for normal play or exports.

From the directory containing [project.godot](../project.godot), check that the executable reports `4.7.2.stable`, import assets and launch the game.

```sh
godot --version
godot --headless --path . --editor --import --quit
godot --path .
```

You can also open the project and press **F5**. Use the pinned editor on your PATH or pass its absolute executable path to Python tools with `--godot`. Reimport after changing assets. Keep [Godot UID files](https://godotengine.org/article/uid-changes-coming-to-godot-4-4/) and import metadata alongside their source files. Move the matching `.uid` when renaming a script. Leave the generated `.godot/` cache local.

## Reproduce a drive

Game options follow Godot's `--` separator. This example selects Barcelona at night with a fixed seed.

```sh
godot --path . --resolution 390x844 -- --level=22 --seed=1725 --continuous-flow --time-of-day=night --weather=rain
```

Level numbers are one-based internal road IDs, independent of menu order. Use `--single-release` for one directional release per swipe. Record the difficulty, Queue Overload setting, control mode, seed and swipe timings when investigating a run. Lighting and weather change presentation only. Launching with `--level` uses a separate preview profile. Ordinary launches use your regular local profile. Use [isolated playtest logging](PLAYTEST.md) or a [stress run](RELEASE.md#building-and-packaging) for measurements. Sanitize reports before sharing. See [storage and services](../SECURITY.md#privacy-and-local-data).

## Testing

Run the offline repository checks, the [release suites](../tools/check_release.py) and the Python report tests after import.

```sh
python3 tools/check_repository.py
python3 tools/check_release.py --godot godot
python3 tests/summarize_playtests_test.py
```

The damaged-save fixture deliberately triggers two ConfigFile parse errors. The runner checks the remaining output for unexpected errors. Run individual fixtures with `godot --headless --path . --script tests/traffic_test.gd`. Choose focused coverage for the change.

| Area | Additional checks under [tests/](../tests/) |
| --- | --- |
| Road rules and dispatch | `traffic_test.gd`, `two_lane_test.gd`, `special_test.gd`, `level_route_test.gd` |
| Art, layout and weather | `scenery_test.gd`, `world_tour_art_test.gd`, `ui_layout_test.gd`, `conditions_test.gd` |
| Logging and longer runs | `playtest_test.gd`, `policy_test.gd`, `endurance_test.gd` |

For a resumable policy and endurance sweep run `python3 tools/road_sweep.py --workers 4`. Results live under `build/road-sweep/`. This can take much longer than the release suites.

Check input and motion with a visible window. Test both hands, small screens, reduced motion, mute, focus loss and retry. Follow the [iPhone checklist](DEVICE_TEST.md) for real-device acceptance.

```sh
godot --path . --resolution 390x844 --script tests/playable_test.gd
godot --path . --resolution 375x667 --script tests/playable_test.gd -- --left-thumb
godot --path . --resolution 430x932 --script tests/playable_test.gd -- --projected-smoke
godot --path . --script tests/responsiveness_test.gd
```

### Reproduce the visual study

After building the Web export, run the [capture script](../tests/district_capture.gd) with the game window visible.

```sh
godot --path . --resolution 390x844 --main-pack "$PWD/build/web/game.pck" --script "$PWD/tests/district_capture.gd"
```

The script saves 32 full frames and a brightness CSV under `user://district-study/`. See the [1.47 visual review](TOUR_LIGHT.md) and [recorded measurements](review/light/highlights.csv). The [playtest guide](PLAYTEST.md) covers isolated logging and seed options.

## Optional tools

- The [audio generator](../tools/generate_audio.py) uses Python's standard library. The [map generator](../tools/build_tour_map.py) needs Pillow and the original Atlas input directory. The source snapshot is external. Preserve the shipped mask until the [data source](../THIRD_PARTY_NOTICES.md#fonts-map-and-media) has been confirmed. Both generators write project assets.
- The [browser performance harness](RELEASE.md#measuring-active-traffic) needs Node.js, Playwright and local browsers. Keep tool installations outside the game export. [Workflow dependencies](../.github/workflows/pages.yml) are pinned to commits and Dependabot checks GitHub Actions monthly.

## Troubleshooting

- **Unknown class or missing texture** — check the engine version and rerun import. Inspect the first parse or import error before downstream messages.
- **Blank web view** — serve the whole web output over HTTP with WebGL 2 enabled. Check that the browser can fetch the matching PCK and WASM. Reload without cached files after a rebuild.
- **Silent browser** — tap or swipe, then check the game's Sound setting, device volume and Silent Mode.
- **Missing progress** — check the current profile, browser origin and persistent storage permissions before deleting files.
- **Live unavailable** — the game can use local presets offline. Never add an API key to a client build.
