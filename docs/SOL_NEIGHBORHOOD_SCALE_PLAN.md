# Gridlock · Neighborhood scale and street life

**Execution plan for Sol · 23 December 2026 · Baseline 1.22.1 at `f070a1d`**

**Implementation in 1.23.0.** All 21 road neighborhoods and three dispatch shifts have new massing, property groups and context-specific details. The follow-up request for greater density adds further rows of lots along each actual street. The frontage planner uses a fixed portrait composition, checks the full footprint and approach sightlines, and reserves buildings before trees. Outer lots share walks and use compatible dimensions, while water, rail corridors, runway and green spaces retain their open character. The three pilots establish the stadium, skyline and suburban kit. The execution used compact procedural meshes and shared ground strips for the extra rows. Discrete illustrated props from the proposal were adapted to the available sites and phone scale.

![Three expanded neighborhoods in 1.23.0](review/environment/expanded-neighborhoods.png)

| Audit measure | 1.22.1 | 1.23.0 |
|---|---:|---:|
| Accepted registered sites | 749 | 1,088 |
| Origins in the standard portrait | 451 | 630 |
| Recorded access paths | 155 | 519 |
| Static vertices across ordinary boards | 555,507 | 759,791 |
| Web game pack | 4,543,592 bytes | 5,880,632 bytes |

The 40,423 scenery checks include four viewport sizes, identical parcel signatures and drive-through sightlines. The revised art has 39.7% more site origins inside the reference frame and 45.3% more registered sites overall. These are placement counts. The larger stadium and shared skyline foundations also grow in area independently of those counts. Rejected placements retain individual reasons for review. [Current board audit](review/environment/boards-1.23.csv) · [Current skipped sites](review/environment/skipped-1.23.csv). The pack grew 29.4% with the extra geometry and audit metadata. Six completed 60-second desktop samples returned median p95 of 17.70 ms before and 17.63 ms after, with identical median setup time and peak draw count. The growth exceeds the initial geometry and package review thresholds, and the measured frame time meets the proposed rendering tolerance. The ordinary scene remains a single static color mesh and a shadow mesh, and dispatch scenery remains one color mesh. The proposed visual preference and recognition targets still require human participants.

**Start with Garden Bend.** A player should see the corner of a stadium big enough to bring traffic to the whole neighborhood. Keep the bend, put the entrance on the walk, let a stand continue out of frame and show a few spectators gathering under its canopy. Across the street, give the local club one practice goal. The difference in scale should be obvious with the signs hidden.

Then build **Downtown** to prove density and **Park Avenue** to prove variety. Review the three together at phone size before expanding to the remaining 18 roads and three dispatch shifts. Preserve the original chunky forms, cheerful colors, fixed angled camera, zoom, one-thumb controls, road layouts, timing, HUD and weather. All work is presentation only.

[Scale study](review/environment/scale.svg) · [21-board measurements](review/environment/boards.csv) · [125 skipped placements and conflicts](review/environment/skipped.csv) · [Previous streetscape work](SOL_STREETSCAPE_PLAN.md)

## What is happening on screen

| Garden Bend | Downtown | Park Avenue |
|---|---|---|
| ![Small football stadium and larger practice field](review/environment/garden-bend.png) | ![Five towers in a tight group with open space behind them](review/environment/downtown.png) | ![Equal rows of garages, houses and trees](review/environment/park-avenue.png) |
| The practice lawn is larger than the entire stadium. Five almost identical houses fit on a street opposite. | The tallest buildings meet bare ground on two sides. Most of the remaining blocks are a single low building, a few trees or empty paving. | Flat backs of houses face the camera below the bridge. Above it, identical garages and trees repeat at equal intervals. |

These are baseline game captures, taken in Godot 4.7.2 Mobile at 390 × 844, day and clear, seed 1725, after 650 steps of [the existing capture fixture](../tests/capture_streetscapes.gd). I reviewed the active frame of every road board and the opening of Canal Steps, Pine Pass and Beacon Field. The remainder of this document preserves the original proposal and its baseline observations.

### Why authored scenes can still look sparse

* **Placement order sometimes decides what survives.** A diagnostic replay of [Streetscape.site](../scripts/streetscapes/streetscape.gd#L106) found 749 accepted and 125 rejected calls across the 21 road boards. In Downtown all three `TowerPodium` beds intersect tower reservations. `WestBlock` intersects three earlier trees. Harbor’s `HarborWorkshop`, Crescent’s `GardenTeaHouse` and Express Exit’s `TravelLodge` also lost their sites to trees. Some refusals are essential. Downtown’s `FinancialHall` would block a queue sightline. Keep that protection.
* **Counts miss the composition.** Just 15 of Market Corner’s 60 registered site origins project inside the reference frame. Park Avenue has 42 in frame and still feels repetitive. Maple Street loses zero sites yet has a large expanse of vacant lawn. Judge the framed view and the shapes along the street.
* **Repeated geometry is doing most of the work.** [Homes and trees](../scripts/streetscapes/streetscape.gd#L335) use evenly interpolated positions. House height and color vary slightly. Roof, footprint, orientation and driveway side tend to repeat. [Parking](../scripts/streetscapes/streetscape.gd#L467) paints identical empty bays. Ground patches and walks have no destination check. A building can disappear while its surrounding paving survives.
* **The scale cues disagree.** The [car body](../scripts/town.gd#L1821) is 0.67 wide. Park Avenue’s garage door is 0.59 wide. The [tower](../scripts/town.gd#L1421) uses a nominal 0.46 floor increment while a common house door is 0.56 tall. The [main turf](../scripts/town.gd#L1511) occupies 2.72 × 3.77 units and the [practice lawn](../scripts/streetscapes/neighborhood_art.gd#L550) occupies 5.3 × 7. The latter covers 3.6 times the area.

**How to read the audit.** The board CSV counts procedural `scenery_sites`, base origins inside the fitted viewport, recorded access links, `scenery_rejected` and surface 0 of `TownScenery`. An origin can be hidden or a roof can appear with its origin outside. Landmarks, unregistered ground paint and the separate dispatch builder fall outside the site count. The second CSV replays each rejected footprint against the existing checks in placement order. Coordinates are X/Z rounded to 0.01. Pipes separate simultaneous conflicts. A repeated role identifies multiple intersecting objects. `road` includes the full road, rotary and rail exclusions. The rejected role sequence matched the game on each board. Use the list to investigate conflicts. Keep exclusions that protect roads, views and open spaces.

## Research and design decisions

| Source | Decision for Sol |
|---|---|
| The [National Model Railroad Association’s layout guide](https://www.nmra.org/node/4368) warns that compressing several industries into tiny replicas can damage credibility. | Compress the number of repeated sections. Keep a doorway, stair, bay or platform at a believable size. Crop an outer stand, warehouse wing or hotel at the frame edge. |
| [Paradox’s asset workflow](https://www.paradoxinteractive.com/games/cities-skylines-ii/news/adding-custom-assets) recommends comparing new assets against roads, trees and existing objects in context. | Build one temporary lineup with the actual car, garage, home, tree, storefront, office and tower. Check a world-unit view and a phone view before detailing models. |
| The [National Design Guide](https://www.gov.uk/government/publications/national-design-guide/national-design-guide-accessible-version) connects block and plot sizes, building lines, entrances, activity and street character. | Draw the public walk, lot boundaries and shared yards first. Give every visible front door a route and every exposed rear wall a use. Let the local street or shoreline set the alignment. |
| [Oskar Stålberg’s Townscaper interview](https://www.gamedeveloper.com/game-platforms/how-townscaper-works-a-story-four-games-in-the-making) describes gardens emerging from enclosed space, with variation in the details. | Use simple local conditions. Two houses sharing a rear edge can share a lane. A sheltered corner can host a café terrace. A slope can take steps. Author the block in advance and bake it. |
| [Smith and Worch’s GDC talk](https://www.gdcvault.com/play/1012647/What-Happened-Here-Environmental-Storytelling) describes using props, lighting and composition to imply events. | Show something underway. A half-unloaded delivery, open bay and pallets tell one story. Stage the objects together so the player can infer who uses the space. |
| [FIFA’s pitch guide](https://inside.fifa.com/innovation/stadium-guidelines/technical-guidelines/stadiums-guidelines/pitch-dimensions-and-surrounding-areas) recommends 105 × 68 m for the field. | Borrow the 1.54 length-to-width ratio and distinguish playing surface, perimeter and spectator areas. Gridlock keeps its miniature scale. |
| [Godot’s GPU guide](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html) describes joining static geometry ahead of time. [Riot’s gameplay clarity article](https://www.riotgames.com/en/news/valorant-shaders-and-gameplay-clarity) describes controlling environmental brightness ranges. | Bake grouped details and vary silhouettes with few surfaces. Reserve bright moving shapes, hard white marks and urgent color changes for play. |

## One scale across the game

![Comparison of current and proposed tower and house heights and stadium and practice footprints on a shared grid](review/environment/scale.svg)

All dimensions are **starting values in Godot world units**, independent of zoom. The chart compares elevations and plans at one scale. The camera stays fixed. Use a 0.72-long × 0.67-wide × 0.62-high car as the visual reference. Keep the deliberately oversized traffic easy to see. The 0.92 queue spacing includes a 0.20 gap and is unsuitable as body length.

| Element | Pilot dimensions | Check in the model |
|---|---|---|
| Standing figure, door, single garage | Figure 0.42–0.48 high, door 0.60–0.68 high, garage clear opening ≥0.82 wide × 0.72 high | Fit a car silhouette inside the opening with visible clearance. Widen the garage wing too. |
| Detached home | 1.85–2.35 wide before garage, 1.65–2.30 deep, ridge 1.45–1.85 high | Try a narrow gable, a wider porch and an offset garage. Let the frontage fit fewer homes if necessary. |
| Shop, apartment, mature tree | Shop bay 1.5–2.2 wide, ground floor 0.95–1.15 high, apartment 2.5–4.5 high, tree 1.4–2.6 high | A mature canopy can shade a house. Preserve the difference between a street tree and an ornamental shrub. |
| Office and tower | 0.66–0.78 per upper floor, 2.7–3.4 wide main shaft, 8–10.5 high hero tower above grade, 1.5–2.2 high shared base | Count floors from available height after the lobby. Make the tallest roof about six house ridges high. Step neighbors down through mid-rise blocks. |
| Stadium | Try 7.2 × 8.0 overall, 4.0 × 6.18 turf, low near seating, rear canopy up to 1.8 initially | The field alone should exceed the training area by at least 3×. The gate and stand should read together even if the far end crops. |
| Service hall or freight shed | Combine 2–4 doors on a long wall. Allow ≥1.0 clear height for a bakery van and ≥1.0 width per loading opening. | Align loading apron, wheel track, open shutter and pallet positions on one axis. |

These ranges apply to the environment. Keep road and vehicle geometry, hit areas, path length, camera fit and timings unchanged. Special shifts use the hull, train or aircraft as their local reference. Preserve door, railing and human proportions where they meet the shore, platform or terminal.

## Three pilots in order

### 1 · Garden Bend — a match is about to start

1. Replace the current reservation and model together in [Town._build_landmarks](../scripts/town.gd#L1257) and [Town._sports_stadium](../scripts/town.gd#L1511). Test a **7.2 × 8.0** envelope centered at **(7.0, 0, 0)** with yaw 0 and height 1.8. This box passed `_road_clear` and `_occludes_queue` in a local probe. That excludes checks against existing scenery, the full sidewalk, actual mesh, shadow, HUD and phone crop. Recompose the entire lot in [stadium()](../scripts/streetscapes/neighborhood_art.gd#L550).
2. Keep the center circle and nearest goal visible. Build a low near rail, open corner with stairs, two broad seat-color bands, a shaded far stand and a roof supported by visible ribs. Fit the floodlights to the new corners and register their true heights. If the bend is tight, chamfer the public concourse or slide the bowl farther right. Let the rear seating crop before reducing the pitch.
3. Run a broad fan of paving from the public walk to the stair. Put a pair of waiting groups behind the rail, a kiosk under the roof and a bank of bikes beside the gate. Use a few irregular blocks of spectators in the stands. Leave an empty aisle. Remove the competing full practice markings. Give the far side one 3.2 × 2.1 training patch, a net, equipment shed and a planted boundary.
4. Replace the identical cottage strips with a short club terrace and side yards. Fold visitor parking into a connected outer parcel. Remove the `ARENA` word during recognition review.

**Pass** when the stadium dominates nearby housing in plan, the gate visibly meets a path, the training court is clearly secondary and both intersections, the bend and every queue remain readable. Deliver this pilot with the original and new shot, a footprint view and a busy night-rain frame before porting the kit.

### 2 · Downtown — a city extending past the frame

* Keep the fountain square as calm open space. Behind it, replace the five identical-sized plinths with two connected blocks split by a visible service lane. Test one 10.2-high stepped tower, a second at roughly 8 and a 3–5-high shoulder. Vary the widths, facade recesses, setbacks and roof silhouettes. Let a mid-rise wing run off the far edge.
* Integrate the shared base inside the tower group. The three existing `TowerPodium` requests are hedge beds. They cannot supply a structural podium. Reserve an L-shaped footprint with two adjoining rectangles and a clear passage. Move the west trees after the west block. Replace the unsafe `FinancialHall` request with a low entrance or recessed steps.
* Wrap two corners with storefronts. Put a recessed lobby, sheltered tables and a low service court on distinct faces. On the near side use roofs, stair wells, vents and paired loading bays. Keep the foreground low enough to see the cars behind it.

**Pass** when the skyline has a visible base, middle and crown, at least two built edges continue out of frame, and a player can still count four backed-up intersections. Check the title wordmark over the tallest roof too.

### 3 · Park Avenue — a street built over time

* Replace the six equally spaced slots per row with a sequence of lot widths. Start with two related cottages, a larger corner home with a side garage, a shared garden gate, then the partial beginning of another pair. Preserve the street alignment. Vary setbacks by 0.15–0.45 only where a porch, tree or driveway explains the change.
* Give the camera-facing backs patios, kitchen extensions, clotheslines or rear windows. Tie the isolated pool to one fenced yard. Carry a hedge to the gate, leave a gap at the path, then pick up the line with the neighbor’s shorter fence. Break the top row of identical trees into one canopy group and a sunny garden.
* Connect the playground entrance to the river walk. Put a stroller beside the bench, one small seated group by the gate and a bicycle against a wall. Leave the water and bridge ends open.

**Pass** when three visibly different house silhouettes appear, no three adjacent homes share the same roof, setback and garage side, every driveway meets a walk or lane and the river remains continuous. A regular row is appropriate for an attached terrace in Old Town.

## Implementation sequence

### A · Make important placements reliable

1. Extend [the capture fixture](../tests/capture_streetscapes.gd) with a CSV audit and a diagnostic view of the fitted frame. Label each attempted site with a stable board, block and lot key, its role, required or optional status, oriented footprint, height and rejection reasons. Keep the current diagnostics and role names available for existing tests. Record landmarks alongside the generic sites. Reproduce the two baseline CSVs before altering any art.
2. In [Streetscape](../scripts/streetscapes/streetscape.gd) separate the clearance query from mesh creation. Reserve in order **road, rail, water, supports and sightlines → defining buildings → access and yards → smaller buildings → planting and props**. Use a short authored sequence of alternatives for a constrained lot, such as a narrower wing, a stepped edge or a lower front. Report a missing required group as a build error. Skip optional objects with a reason. Keep rejected road and queue exclusions intact.
3. Give a building and its dependent paving, canopy, fence and props a common owner. Reserve the outer footprint first. Check details inside it in local coordinates. Allow a prop on its own terrace at the correct height. Keep neighboring parcels disjoint. Check shadows, eaves and signs separately. Avoid orphan paths when the parent fails. Validate the true bounds of the existing landmark builders as well as `site()` groups.
4. Reuse the samples in [frontage()](../scripts/streetscapes/streetscape.gd#L161) to return walk edges and tangents. Define short lengths of street by start, finish, outward side and actual depth. Subdivide each with an authored list of widths and gaps. Align the front entrance with the walk or a named courtyard. On curves, use the tangent at the door and check both building ends. Snap garden paths to gates and loading aprons to bays. Accept a connected endpoint within 0.10 unit on the same surface or a modeled step. Test the full path for intervening walls and water.
5. Keep compositions in [NeighborhoodArt](../scripts/streetscapes/neighborhood_art.gd). Add typed helpers under `scripts/streetscapes/` for dimensions, lot reservations and related detail groups as the pilots need them. Share reusable pieces with [SpecialTown](../scripts/specials/special_town.gd#L86) using explicit transforms and dimensions. That class has its own scene and no ordinary traffic board. Avoid constructing a road-dependent `Streetscape` there. Keep new helpers deterministic. Use explicit variants or stable lot IDs, independent of traffic seed and insertion order. Build once and bake.

### B · Increase visible density with purpose

* **At the curb**, keep clear strips around pressure marks, gates, direction changes and stop lines. Put the busiest shapes a walk or courtyard farther back. Never add traffic arrows, bright moving scenery, fake drivable streets or decorative copies of queueing cars.
* **Across the block**, join several properties with one uninterrupted feature such as a retaining wall, arcade, towpath or hedge. Break it where a person or delivery would pass. Give every pilot two visible signs of use, one at the destination and another on its approach. Use small static figures in pairs, groups or staggered seating, with muted clothes and no overhead markers. Keep them behind a boundary and out of traffic.
* **Along the edges**, let a second row, tree canopy, cut slope or neighboring roof continue out of view. Cover the union of supported portrait crops. Limit offscreen mesh work to forms that enter at least one view, including projected roof and shadow. Preserve deliberate open surfaces such as water, a pitch, a runway or the fountain square.
* **At night**, vary which room groups glow with a stable facade pattern. Keep blank wall and shadow between lit groups. Start with existing window, ground, water and lamp categories in [Town](../scripts/town.gd) and [the weather shader](../assets/shaders/town_weather.gdshader). Explicitly classify glass and pale trim. Keep warm windows dimmer than warnings. Check wet paving, snow-covered roofs and fog. No additional live lights, pedestrian simulation or scenery update loop in this pass.

For each pilot, mark two specific street lengths in the baseline and retain those endpoints. Measure the union of lengths facing a connected entrance, building facade, garden boundary or usable court divided by eligible walk length. Exclude crossings and preserve designated public open space before measuring. Aim for **at least 15 percentage points more connected frontage** on the sparse Downtown edges. In Park Avenue, measure repeated house silhouettes and connected yards instead. In Garden Bend, use turf area, gate access and the visible crop. Treat these as review signals. A higher prop count alone earns no credit.

### C · Roll out by neighborhood type

Numbers are stable source IDs plus one, independent of the current chapter order. For each row, capture the stated feature and its protected gameplay cue together.

| Wave / scene | Build this relationship | Protect |
|---|---|---|
| **Street life** | | |
| 01 Market Corner | Continue crop rows past the barn. Face loaded produce crates toward staffed stalls. Show a partly empty cart at the open farm gate. | First swipe and incoming cars |
| 03 Bakery District | Attach narrow shops around an oven chimney. Carry awnings around one corner, with a delivery yard behind and café seating on the square. | Rotary entries |
| 09 Old Town | Fit short masonry terraces to the skewed boulevard. Use one stepped alley into the clock square and roof changes at lot boundaries. | Three staggered stops |
| 16 Tram Avenue | Put a waiting group beneath the shelter, rear allotments behind attached homes and a continuous platform edge inside the rail boundary. | Tram sweep and countdowns |
| 20 Maple Street | Wrap the grocer around the corner. Occupy the bare rear lawn with a shared garden, small shed and side porches. | Two-way approach separation |
| 21 Station Square | Enlarge the station canopy across a forecourt with luggage and bike racks. Make the hotel a clear second tier behind it. | Turn lanes and arrows |
| **Water and terrain** | | |
| 04 Harbor Drawbridge | Connect crane, unloading shed, stacked catch boxes and auction hall with a working quay. Replace the foreground tree line with net sheds and a slip. | Ferry, leaves and timer |
| 07 Hilltop Circle | Step lodge wings into a contour with stairs to a lookout. Group conifers by slope and leave exposed rock below the retaining wall. | Grade change and rotary |
| 08 Coastal Loop | Tie a low hotel wing to a shared pool, shaded boardwalk and two dune openings. Cluster towels and parasols by access. Keep the sea open. | Inside bends |
| 11 Crescent Circle | Join the conservatory to a nursery yard and tea terrace. Let planted borders follow both sweeps and stop at gates. | Both curves and rotary |
| 19 Spiral Terrace | Fit terraced homes against the outer hill, continue a stair through the planting and tuck a low service court between existing piers. | Both decks and lower queues |
| **Work and transport** | | |
| 06 Rail Yard | Join the freight shed to a weathered unloading apron with a partly cleared pallet row. Continue the scrap fence around the yard. | Arms and train |
| 12 Terminal Loop | Continue a covered walkway between arrival halls. Put baggage carts at a separate service door. Group people by the exit facing the rain garden. | U-turn and both legs |
| 13 Skyway Exit | Use a continuous warehouse back wall, recessed loading bays and a pallet court under the viaduct. | Pier bases and lower route |
| 14 Garage Rush | Give the parking deck real depth with visible slabs and a stair core. Occupy selected outer bays with muted parked silhouettes behind a curb. | Live garage source |
| 15 Highway Merge | Shape a continuous embankment, drainage ditch and intermittent tree cover. Put one work shed behind the acoustic wall. Leave the verge broad. | Merge gap and priorities |
| 17 Incident Response | Connect a fenced parts yard to open repair bays. Reserve emergency colors, cones and flashing shapes for the active incident. | Tow movement and closure |
| 18 Express Exit | Expand the fuel canopy into a forecourt with a diner patio and sheltered rest garden. Keep delivery access behind the shop. | Exit fork |
| **Dispatch** | | |
| Canal Steps | Step the lockkeeper’s house and towpath between the actual bank heights. Add mooring ropes, fenders and a waiting bench. | Gauge, gates and vessel rings |
| Pine Pass | Shape a rock cutting and dense woodland edge around a small signal cabin. Add stacked sleepers on a service spur of paving. | Signal lights, switch points and siding |
| Beacon Field | Back a connected apron with a cropped hangar, low terminal and baggage carts. Continue the coastline with a breakwater. | Runway, airborne approaches and shadows |

## Verification and handoff

**After each pilot** supply a baseline and candidate at identical scale with HUD on, a clean frame, an overhead reservation overlay, a busy warning frame and a short clip following traffic across the scene. Include measured dimensions, lost placements with reasons and a screenshot of the lineup. Review gray building masses first. Fix silhouette, ownership and access before adding detail.

| Gate | Evidence required |
|---|---|
| Geometry | Extend [scenery tests](../tests/scenery_test.gd) to cover required sites, landmark extents, garage openings, accessible entries, lot ownership and the pilot ratios. Fail on missing required anchors, detached dependent props or new unsafe occlusion. Compare projected meshes against moving and waiting vehicles, pressure bars, gate labels, signals and turn cues. Preserve existing elevated-road occlusions only. |
| Portrait | Compare 320 × 568, 375 × 667, 390 × 844 and 430 × 932 with safe areas, title, menu, active traffic, blocked crossings and overload. Include daily and specials. Inspect night rain, morning snow and sunset fog. Run all 20 atmosphere combinations and reduced motion. |
| Packaging | Preserve [the bake](../tools/bake_scenery.gd), ordinary `TownScenery` and `TownShadows`, dispatch `DispatchScenery`, lamp positions and surface tags. Check the same views in procedural Mobile and baked Web Compatibility, Chromium and WebKit. Compare deterministic commands, grants, scores and terminal ticks in both flow modes. |
| Cost | Rebuild the baseline and candidate with identical settings. Record vertices, static draws, load and restart time, web pack bytes and median of three matched 60-second p95 frame times. Investigate any added static draws, over 15% vertex growth per board, over 5% pack growth or a p95 regression above 1 ms. These are proposed review thresholds. Remove hidden faces and offscreen duplicates first. |
| Human review | Randomize old/new phone captures for five people with titles hidden. Ask which building draws the crowd, how someone gets there, what feels out of scale and which queue needs help. Aim for four of five recognizing each pilot and preferring its sense of activity, with no decline in correct queue choices. Record actual answers and physical iPhone performance separately. Both remain open. |

Run from the repository root with the pinned engine. Capture the baseline before editing on a clean checkout, then repeat with a different output directory. The existing fixture takes one-based IDs. Its diagnostic branch skips the extra weather frames, so run those separately. Add 320 × 568 and the three shifts to the fixture in step A.

```sh
GODOT="/Applications/Godot 4.7.2.app/Contents/MacOS/Godot"
"$GODOT" --headless --path . --editor --import --quit
for pass in diagnostics conditions; do
  "$GODOT" --path . --resolution 390x844 --script tests/capture_streetscapes.gd -- \
    --levels=10,4,2 --"$pass" --output=res://build/environment/before/"$pass"
done
for suite in scenery conditions traffic interaction new_routes two_lane special special_integration ui_layout ui_navigation; do
  "$GODOT" --headless --path . --script "tests/${suite}_test.gd" || exit 1
done
python3 tools/build_release.py --web-only
python3 tools/build_release.py --mac-only
```

Before release, run the remaining [repository checks](../AGENTS.md) and [packaged stress procedure](RELEASE.md). Update [Art Direction](ART_DIRECTION.md), [Roadmap](ROADMAP.md) and [Release](RELEASE.md) with actual captures and measurements. Keep the three pilots reviewable separately, then deliver one wave at a time. No new controls, level mechanics, persistence or dependencies are needed.
