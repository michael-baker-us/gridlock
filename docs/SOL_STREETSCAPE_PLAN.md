# Gridlock · Streets that feel lived in

**Environment art plan for Sol** · Proposed for the 19 boards in 1.16.0 · Source baseline `8e737bb` · Godot 4.7.2

**Implementation status · 1.17.0.** All 19 compositions are implemented. The grid fallback has been removed. Automated scenery, rule, interaction and condition checks have passed. Human recognition, preference and physical-device testing remain pending. [Release verification](RELEASE.md) records the local performance measurements, browser tests and the pre-existing Chromium audio device warnings. The original proposal and source line references below describe the 1.16 baseline. The current source resides in [NeighborhoodArt](../scripts/streetscapes/neighborhood_art.gd) and [Streetscape](../scripts/streetscapes/streetscape.gd). [Packaged scenery measurements](review/scenery-1.17.csv) · [All nineteen finished boards](review/streetscapes-1.17.png).

**Start with Terminal Loop.** A player should be able to cover the title, see a long glass arrivals hall on one side of the center street and a planted garden on the other, and understand why the road wraps around them. Carry the roof rhythm around the bend with paving alone. Leave the turning cars as the only moving detail.

Build three examples before converting the remaining sixteen boards. Keep the original block-built style, fixed angled camera, close portrait framing, swipe controls and all traffic behavior. All geometry below is scenery. No new roads, vehicles, decisions, unlocks or weather rules.

| Implemented Terminal Loop | Implemented Spiral Terrace | Implemented Market Corner |
|---|---|---|
| <img src="review/terminal-loop-1.17.png" width="230" alt="Terminal Loop with an arrivals hall, parking and rain garden"> | <img src="review/spiral-terrace-1.17.png" width="230" alt="Spiral Terrace with a terraced hillside and low garden court"> | <img src="review/market-corner-1.17.png" width="230" alt="Market Corner with a connected farm gate and market court"> |

![Overhead studies of a terminal forecourt, a terraced climb and a farm market](review/streetscape-studies.svg)

[Open the planning sheet at full size](review/streetscape-studies.svg) · The drawings show land use from above. Check every placement through the game camera.

## What makes the current streets feel random

| Terminal Loop · 1.16 | Spiral Terrace · 1.16 |
|---|---|
| <img src="review/terminal-loop-1.16.png" alt="A small terminal surrounded by disconnected taxi and office roofs" width="255"> | <img src="review/spiral-terrace-1.16.png" alt="Stacked roads over a flat gray field with detached clusters of signs" width="255"> |
| A tiny terminal sits on grass. The rows of taxi shops get more space and contrast than the destination. | The ramp is memorable. Below it, isolated park squares and shops end abruptly on a gray plane. Nothing connects the piers to the neighborhood. |

I inspected saved portrait captures for all 19 boards, using 1.13 for the first eleven and 1.16 for the eight experimental routes. I also counted the static geometry and signs in the 1.16 web package for every board.

* **The layout repeats.** [Town._decorate](../scripts/town.gd#L1190) moves across a three-unit grid from −14 to 13 on each axis, jitters centers by ±0.20, then picks a prop. The seed is fixed. All eight experimental routes reach the same fallback mix. The finite grid also leaves visible patches of bare base color on wider boards.
* **Buildings bring their own little islands.** [Shops](../scripts/town.gd#L2039) face local +Z and include their own slab, striped awning and roof text. [Homes](../scripts/town.gd#L1555) have driveways, but the grid chooses rotation independently of street access. The gaps between those islands rarely form a usable sidewalk, yard or square.
* **Text carries too much of the identity.** The eight experimental scenes contain 96 baked labels. Terminal Loop has five TAXI signs. Spiral Terrace has six TAXI and six CAFÉ signs. These counts include the margins beyond a single phone view. [All 19 measurements](review/scenery-1.16.csv)
* **Keep what already works.** The coast has a continuous edge, Downtown groups height behind the action, and the stadium follows the bend. Apply the same care to the ground between landmarks and the curb. Rail Yard in snow shows why wall silhouettes and relief matter when surface colors converge.

## Art direction at thumb distance

1. **Draw the ground first.** Divide the visible area into a few large shapes with a clear use. Carry a field, quay, footpath or building row through the frame edge. End it at a wall, hedge, shore or entrance. Leave some open space with a recognizable purpose.
2. **Build the frontage.** Trace a continuous walk outside the existing pavement. Doors meet it directly or via a short path. Turn the corner with a shared apron. Keep garages facing a driveway, benches facing a view and loading doors facing a yard. Use pale, narrow paths with no lane paint so players never try to direct traffic onto them.
3. **Give the board one dominant silhouette.** Support it with a family of two or three roof shapes and a repeating detail in one local accent. Use broad light and dark faces, stepped eaves, recessed entrances and contact shadows. Carry the local accent onto a bench end, fascia or fence. Reserve the strongest moving colors and contrast for traffic. Start with zero decorative roof words and allow up to two distinct landmark signs per board where useful. Preserve functional cues such as the garage P.
4. **Compose for depth.** Use the far edge for taller masses, the middle for entrances and the near edge for low walls, gardens or water. Check actual projected roofs. A terrace behind a junction can still cover a queue. No scenic arrows, blinking signals, decorative traffic or new full-screen effects.
5. **Use repetition with a reason.** An orchard can have rows. A platform can have columns. Keep each run on its own baseline with a deliberate break at a gate or door. Seeded variation may change a few leaves, roof shades or crate stacks within a named group. Fix building use, footprint, orientation and spacing by hand.

## First three builds

### 12 · Terminal Loop — arrivals court

* Keep the existing U and the through street down its middle. On the straight portion the three centerlines lie at X = −4.8, 0 and +4.8. With pavement half-width 1.065, each inner strip is only 2.67 units wide. Start with the current terminal center (−2.45, 2.5) in X/Z. Use a slim hall about 1.35 units wide and a series of shallow roof bays running along Z. Fit the complete canopy and shadow by checking the curved end.
* Face the west leg with a covered walk, a recessed glass band and one ochre canopy edge. Continue the paving to the central street behind the hall. On the east strip, recess a long planted rain garden with a footpath and two end trees. Taper both strips as the roads converge. Wrap a low grass bank and service fence around the outside. Remove the generic storefront rows.
* **Check** at 390×844 with the roof text hidden. The hall must read as one building. Follow a car up, across and back down without losing it behind the roof. The opposite open strip should make the return direction easy to find.

### 19 · Spiral Terrace — hillside viaduct

* Use the real rise from (−4, 0, −2.5) to (4, 3.2, −2.5). Sketch two or three stepped planting bands outside the half-turn. Leave a visible gap to the rail. Wrap the rear edge with a low stone retaining wall and one cluster of wind-shaped trees. Keep the inside of the bend low.
* Align a warm paved court and planting beds with the existing pier intervals. Seat each visible pier on a small footing. Carry the shadow along the elevated span, breaking it at open gaps. Give the upper deck a pale blue outer fascia and the lower court warm masonry. Depth must also read through silhouette, posts and shadow in snow. Leave the asphalt, rails at junctions and stop paint intact.
* **Check** both stacked cross streets at Z = −2.5 and 5.8. Compare before and after at the same tick. Allow existing deck occlusion of moving traffic. No added cover over lower stop lines, pressure bars, waiting cars or the moment a car emerges. Remove all generic shop signs.

### 01 · Market Corner — farm gate

* Keep the barn and silo at (3.6, −3.6) in X/Z. The barn door faces +Z. Run a packed-earth apron out from the door near X = 3.24 to the pavement. Break a fence exactly at the opening. Place hay under the eave, orchard rows across the vertical road and long crop beds opposite them.
* On the near corner, turn two striped stalls inward across a single yard. Link the yard to both adjacent walks. Use one crate stack at the delivery end. Preserve a plain grass corner beside the first stopped vehicles.
* **Check** the tutorial with its top and bottom panels visible. The barn door, stall opening and first waiting cars must remain visible. Keep this board quieter than the terminal. If space is tight, remove a stall before changing the camera.

## Remaining boards in build order

Numbers match the picker. Use the existing zero-based IDs in code. Each row describes one composition and the sightline to preserve.

| Board | What ties it together | Keep clear |
|---|---|---|
| **Wave A · Roads and events** | | |
| 13 Skyway Exit | A low distribution warehouse runs along the upper approach. Sawtooth roofs stop at the abutment. A pale maintenance path passes between pier bases. | The underpass exit and the downhill queue |
| 15 Highway Merge | A long drainage swale narrows with the ramp. Edge it with cut grass and a sound wall on the far side. Remove the bench squares and shops. | The merge gap and ramp meter |
| 18 Express Exit | Put one fuel canopy and a low service building along the exit branch. A single gravel apron joins them. Continue a windbreak along the main line. | The fork, EXIT tags and both downstream stops |
| 14 Garage Rush | Repeat the garage floor bands on a stair tower. Carry a covered pedestrian walk to a low office court. Use painted empty bays to frame the entrance. | The garage mouth, P, release countdown and first visible car |
| 16 Tram Avenue | Lay a continuous ballast bed. Add a short side platform between crossings, a single shelter and paths to a row of narrow homes. | The tram body, both barriers and both timers |
| 17 Incident Response | Give the existing wreck lot a towing depot, open fence gate and one maintenance bay. Echo the bay roof on a low roadside workshop. | Police, tow boom, cones and closure cue |
| **Wave B · Streets and public spaces** | | |
| 02 Park Avenue | Align garage driveways to the walk. Place a pool behind a house. Run a riverside path to one fenced playground with a gate. | Bridge ends and the short link queue |
| 03 Bakery District | A bakery with a tall chimney anchors a row of attached shops. Continue its striped awning color onto stalls facing one paved square. | Rotary entries and circulation paint |
| 04 Downtown | Unite the rear towers on a stepped podium. Continue a grid of paving joints to the central fountain. Frame the foreground with low transit entrances. | All four queues during a backup |
| 08 Coastal Loop | Follow the sand with a continuous timber walk and two dune openings. Replace the repeated Downtown center plaza with a shaded beach court. | Inside edges of all four bends |
| 09 Old Town | Face masonry terraces along the skewed boulevard. Open one stepped gap onto the clock square. Let a cobbled lane disappear between roofs. | All three staggered stop lines |
| **Wave C · Water, industry and parks** | | |
| 05 Harbor Drawbridge | Run a stone quay under the crane, align container stacks parallel to the water and put a fish market on the opposite bank. | Ferry sweep, lifting leaves and timer |
| 06 Rail Yard | Connect depot and workshop visually with matching brick bases and corrugated roofs. Use separate gravel yards and a broken fence along the ballast. | Train sweep and both crossing arms |
| 07 Hilltop Circle | Return the retaining wall around a lodge terrace. Follow the contour with conifers and a stepped footpath ending at an overlook. | Climbing cars and the full circle |
| 10 Garden Bend | Run a fan-shaped entry plaza from the stadium gates toward the curved walk. Add a reduced practice pitch beyond the stands. | The inside of the long bend |
| 11 Crescent Circle | Extend the conservatory ribs into a pergola. Follow the two sweeps with broad planting beds and a low reflecting pool. | Both changes of heading and the rotary |

## Implementation sequence

### 1 · Capture the baseline and isolate placement

* Add `tests/capture_streetscapes.gd` using [capture_previews.gd](../tests/capture_previews.gd) for setup. Use an isolated save, seed 1725, Normal, Continuous Flow, day and clear skies. Freeze automatic processing. Capture the opening and after 650 steps, calling `GapPolicy.choose` and swiping before steps 0, 45, 90 and so on. Drain events and sync the town each step. Keep a HUD-on image and a clean scenery view. Save under `build/`. Use the same harness on the baseline and each revision.
* In [Town._decorate](../scripts/town.gd#L1190), split out the existing grid and its post-pass additions into a temporary legacy path. Dispatch by level before placing anything. Each board must run one composition and one `_add_lamps()` call. Retain the existing landmarks where useful and preserve their registered bounds. Move the terminal, garage, incident lot and service station into the appropriate path exactly once. Leave unmigrated boards visually unchanged.
* Add `scripts/streetscapes/` with typed GDScript builders per neighborhood or closely related family. Keep composition coordinates there. Let Town supply mesh helpers, palette, road references and batching. Start with a direct function for Terminal Loop. Extract shared helpers when the second board needs them. No runtime layout search or editor dependency.

### 2 · Build one block at a time

| Pass | Implementation | Review before proceeding |
|---|---|---|
| Ground | Use [flat patches](../scripts/town.gd#L1694) on level terrain. For a curved walk, sample [the rendered street](../scripts/town.gd#L513) along its arc, offset outward from the pavement and triangulate a strip. Trim it at junctions, driveways and gates. | With buildings hidden the use of each space is apparent. No floating strips, flicker or shoulders that look drivable. |
| Buildings | Group each building under a local `Node3D`. Rotate the door normal toward the intended walk. Make slabs and signs optional. Give each group an ID, an oriented footprint including eaves, minimum and maximum Y, and door and walk endpoints where applicable. | Show a debug overlay of footprints, door links and road edges. Catch overlaps before batching. |
| Details | Add a single related group at a time. Align fence breaks to paths and shadows to the surface beneath them. Select local variations from a stable board and group seed. | Remove any group whose absence makes the road easier to follow without losing the setting. |

Use [the existing clearance test](../scripts/town.gd#L1085) as a first pass. It checks a point and margin in X/Z. For each solid group, test its full footprint against swept pavement polygons, extended entrances and departures, rotary islands, reserved structures, water and moving gate envelopes. Compare height intervals before rejecting overlaps under a deck. Explicitly allow the existing garage over its source. Scope any other exception to a named structure and surface. For a narrow site shorten the building, taper the planting or leave the space open. Do not move a crossing.

### 3 · Check depth, weather and packaging

* Before [static batching](../scripts/town.gd#L2166), project each new solid's bounds using the fitted camera at all three phone sizes. Flag overlaps with vehicle-height samples, stop lines, [pressure paths and warnings](../scripts/hud.gd#L318), gate labels and turn cues. Inspect flagged areas in rendered frames for actual depth. Keep a list of existing overpass occlusions for comparison. HUD elements draw on top but can still lose contrast against busy scenery.
* Preserve `weather_surface` metadata and the UV classification in [Town._weather_surface](../scripts/town.gd#L2117). Explicitly tag new glazing, water, lamps and light-colored trim. Reusing a paint color can otherwise classify a roof as a road marking. Keep lamp positions aligned with the night light pools. Changing weather must never rebuild the neighborhood.
* Keep [the release bake](../tools/bake_scenery.gd) working with `TownScenery`, `TownShadows`, lamp positions and intentional labels. Verify transforms after grouping. No per-frame scenery scripts or extra lights. As starting review thresholds, investigate more than 10% growth in solid vertices per scene or 5% in the complete web pack against 6,177,900 bytes. Compare the same export settings. Prefer removing hidden faces and duplicate slabs to reducing vehicle detail.
* Complete the three pilots, then Waves A, B and C in separate reviewable changes. After all 19 have a builder, remove the grid fallback and unused decoration helpers. Fail a coverage test on an unknown level. Update [art direction](ART_DIRECTION.md) and [roadmap](ROADMAP.md) with actual screenshots, measurements and outstanding human checks.

## Acceptance for each wave

- [x] Extend [scenery_test.gd](../tests/scenery_test.gd) for composition IDs, required anchors, access links, duplicate signs and oriented footprint clearance. Run the geometry checks before batching in procedural mode. Separately verify all packaged scenes load with their expected lamps, signs and shadows. The existing landmark checks skip baked scenes.
- [x] Review paired images at 375×667, 390×844 and 430×932. Check the tutorial, active green, a full pressure bar and any local event in motion. Include day/clear, night/rain, morning/snow and sunset/fog. Run the full conditions suite for all 20 combinations. Keep the road and its surroundings continuous to the screen edges.
- [x] Compare the same seed and swipe sequence in both modes before and after. Confirm identical car positions, grants, gate times and scores. No simulation, save or camera changes.
- [x] Run the pinned engine commands below from the repo root. Compare procedural and baked views in native Mobile and browser Compatibility. Check the local web build in Chromium and WebKit. Repeat the [packaged stress test](RELEASE.md) on the same machine and report frame p95, draw calls and setup time against baseline.
- [ ] Show shuffled, untitled phone captures to five people. Ask what place they see, where a visitor would enter, and which queue needs attention. For each pilot aim for four of five recognizing the intended setting with no drop in correct queue choices compared with the original. Record actual responses. Physical iPhone readability and human preference remain open until tested.

```sh
GODOT="/Applications/Godot 4.7.2.app/Contents/MacOS/Godot"
"$GODOT" --headless --path . --editor --import --quit
for suite in scenery conditions interaction traffic new_routes; do
  "$GODOT" --headless --path . --script "tests/${suite}_test.gd" || exit 1
done
"$GODOT" --path . --resolution 390x844 --script tests/capture_streetscapes.gd
python3 tools/build_release.py --web-only
python3 tools/build_release.py --mac-only
```

**First deliverable for review** · Terminal Loop only, with the same traffic in both versions, one overhead footprint view, three portrait comparisons, night rain and a short clip following one car around the U. If the terminal needs a label to be recognizable, revisit the roof and forecourt before adding details.
