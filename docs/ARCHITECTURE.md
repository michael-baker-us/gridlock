# Architecture

## Engine decision

Godot 4.7.2 with typed GDScript and the Mobile renderer is the approved starting stack. Pin matching export templates. The original proposal records the Unity, Swift/SpriteKit, RealityKit and Three.js/Capacitor trade-offs. The choice remains subject to physical iPhone profiling.

## Runtime

- `Traffic` in scripts/traffic.gd owns run state, reservations, bumper-based motion, scoring, queue pressure and network deadlock and deterministic timed gate phases. `ArrivalDirector` supplies seeded per-lane arrival patterns. It is a RefCounted model with no scene or platform dependencies.
- `main.gd` connects the fixed 60 Hz engine tick, normal touch input, desktop test controls, model events, reset, lifecycle and user settings. Model commands are logged with tick and seed.
- `Town` in scripts/town.gd constructs chamfered 3D geometry, merges opaque stationary scenery by vertex color and batches reusable vehicle details. Pooled vehicle visuals interpolate previous and current model positions. Each car and van has one combined solid mesh selected from shared palette and brake-state variants. A MultiMesh instance renders all vehicle contact shadows together. Newly admitted cars have a short visual entrance offset. Scored cars that leave the model follow baked scenic exit paths until they are off camera, after final intersection clearance. These render exit paths do not reserve gameplay crossings or change scores. Each rotary has a curved simulation path and independent stop and rear-clearance positions, and the renderer derives the vehicle heading directly from that model. Moving gates, bridge leaves, ferries and trains are built dynamically from the same model phase after static scenery loads. Curved, angled and elevated road ribbons follow the modeled centerline, including long links between staggered junctions. The new-neighborhood unlock is stored separately from the original series. Town geometry extends beyond the controlled street segments and applies distinct per-level landscape palettes. Authored landmark lots exclude random smaller decorations and keep the active routes clear. The skyline, stadium, coastal surfaces and other landmarks are baked with the same static mesh batching as the neighborhoods. Gradient shadows use a separate lightweight batch.
- `StreetHUD` projects model stops, brackets, capacity cues and physical blockage markers through the orthographic camera, with travel arrows painted on the roads. Cardinal and projected swipe directions map to the same global command. `Traffic.swipe` snapshots all legal crossing groups, reserves them simultaneously and reports the number of releases. Camera framing uses the actual board extents and safe area.
- Audio is bundled PCM synthesized by tools/generate_audio.py. A bounded three-voice player prioritizes important cues. Godot handheld vibration uses event-specific duration and amplitude on mobile, with practical haptic feel subject to device validation.

```mermaid
flowchart LR
    Input[Touch and desktop input] --> Main[Run controller]
    Main --> Traffic[Traffic model]
    Traffic --> Main
    Main --> Town[3D board]
    Main --> HUD[Road cues and score]
    Main --> Audio[Sound and haptics]
    Main --> Local[Local preferences and best]
```

## State and recovery

Store per-level best scores, available board IDs, selected board and settings in `user://gridlock.cfg`. Scoring v2 records are keyed by board, difficulty and control in DriveRecords, with separate date-pinned daily entries. Preserve legacy score arrays and daily fields for classic record display and unlock migration. LevelRoute defines chapter order and derives track neighbors from the stable IDs. On load, versionless legacy unlock counters expand into the old available ID ranges, with score-based legacy unlocks and recorded clears carried forward. The versioned availability array supports gaps in the new ordering. Pause simulation on focus loss and resume deliberately. A fresh run replaces the model and reuses the environment for the same level. Switching levels regenerates scenery from the new road layout. Save record improvements with a short coalescing interval and atomic same-directory replacement. Flush settings and dirty records on suspension, loss, retry or exit. Persist learned directional cues to reduce prompts. No elapsed wall-clock time affects the model.

Use the same seed and ordered commands for deterministic regression fixtures. Explicit playtest launches write local JSONL logs with tuning version, seed, command tick and result, warning, backup, crossing release, network loss and level completion events, and run summaries. Ordinary launches do not create playtest logs. A test replays the recorded commands against the model; a visual replay viewer can follow if useful. The test scripts exercise the model and the real input path. The app uses a portrait design viewport and adapts the HUD to mobile safe insets. Explicit device size tests remain necessary.

## Performance and offline validation

The regular app caps active rendering at 60 fps and reduces the cap on idle and pause screens. On application focus loss it stops gameplay processing and audio. An explicit resume is required. It does not request network data. The opt-in `StressRun` drives the same model/controller and renderer for a specified wall-clock interval, using the shared `GapPolicy`. Its data and save path are separate from regular play. Reports include frame intervals, renderer, GPU memory monitor, command outcomes and completed runs.

## Deployment

See README for Xcode export steps. tools/build_release.py exports a temporary source snapshot, prepares the Mac archive, verifies local signing and builds the unsigned arm64 iPhone Release app without modifying the repository's signing configuration. Keep generated output outside version control. No Apple credentials or signing secrets belong in source. The release snapshot also bakes the eleven static neighborhood scenes from the procedural source and verifies immediate transitions through them. The runtime loads each baked scene and prefetches the next one. Source development falls back to the procedural generator. The release target is 60 fps on the eventual oldest supported phone.

## Special dispatch shifts

SpecialShift owns a finite manifest, active ticks, command previews, events and completion accounting. CanalShift, RailShift and AirShift own their respective chamber, track and runway rules. The Main controller suspends the existing Traffic model and detaches Town while a SpecialTown is active, then restores both. SpecialTown shares geometry and lighting helpers, builds unique moving rigs and loads its own baked static scene in release exports. StreetHUD uses the same gesture recognizer, compact readout, shared menu layout and accessibility settings for each active scene. DriveRecords stores completed special bests by stable key and difficulty under a special rules version. The opt-in playtest logger emits special-prefixed records, which the summarizer reports by shift.

## Interface state in 1.22

Main keeps the prepared title, suspended menu, running model and terminal result as distinct presentation states. The title has an explicit start action, and its first committed swipe uses the ordinary command path. One overlay session tracks the selected tab, chapter and staged traffic preferences. The fixed sheet uses the same bounds, header and footer across tabs. The title, active run and result are its return destinations. Explicit previews, playtests and benchmarks enter gameplay directly. StreetLayout resolves the scaled touch size and stable camera clearances. StreetMenus builds the visible row descriptors and derives both the drawing and action rectangles from them. StreetHUD owns the projected traffic cues and compact header. Tests use semantic action rectangles for actual touch inputs. A terminal result can be collapsed for inspection without stepping the model.

In 1.22.1 a touch beginning on a menu remains owned by the overlay. A confirmed downward drag or outside tap dismisses the sheet on release. A canceled or reversed downward drag returns the sheet to its anchor. The result retains the independent upward retry path. Closing a settings session discards staged traffic edits unless the player confirms the restart.
