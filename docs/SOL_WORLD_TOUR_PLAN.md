# Gridlock · World Tour

## 100 stops in 1.44.0

The [complete route and driving guide](WORLD_TOUR_100.md) supersedes the earlier scope. The original eight collections retain their order and IDs. Nine new collections follow, with four destinations in the final collection. The map, List, daily rotation, Endless Tour, weekly starting cities, Live weather and regional passport now include all 100 destinations. The [design notes](GAME_DESIGN.md) cover the new traffic tuning and vehicle migration.

## Tokyo crossing in 1.32.0

[Watch the Shibuya signal cycle](review/world/tokyo-walk.gif). Twelve pedestrians wait off the carriageway at the four marked corners. The painted diagonals and walking paths share their axes. The two waves follow separate sides of each stripe and use the center at different times. They remain on the arrival sidewalk when the signal reopens.

The current gate schedule retains its first warning at tick 300, the cutoff at tick 480 and a minimum 120 ticks for vehicles to clear. Both opposing reservations must finish before the 180-tick walk. The last walkers arrive 12 ticks before the end. The next cutoff is 660 ticks after reopening. Reduced motion holds a single occupied pose during the walk. The HUD places the timer above the far sidewalk and keeps pressure bars beside the road.

## Browsing from the title in 1.31.0

Swipe left for the next stop or right for the previous stop. The title follows map order and wraps between Barcelona and Swindon. Each selection becomes the saved Tour stop and the starting selection in the map. Bonus roads cycle separately in chapter order, skipping locked roads. Swipe up to start the selected board.

## Tour home in 1.30.0

The game opens directly on a playable Tour stop. A new profile begins in Barcelona. All 48 destinations are open. The title links directly to the 3D map, and the Tour tab opens it during a drive or from Results. The map and list share a selection. A preview changes the island, while choosing a stop changes the drive.

The last selected Tour and Bonus boards are saved separately. Older profiles keep their selected board in its original section. Existing board IDs, records and unlocks carry over. The last stop directs players to the earliest missed stop if the Tour is incomplete. Earning the final stamp in any city shows **Tour complete**.

The original six chapters, daily drive and three dispatch shifts live in Bonus. The release history below describes earlier menus.

## Expanded districts in 1.29.0

[Stage review, gallery and driving tips](WORLD_TOUR_REVIEW.md) covers every destination. The 48 stages keep their IDs, goals, map positions and driving sides. Each gains at least one junction, bringing the total from 131 to 206 controlled locations. Some controls represent gates or staged maneuvers. The longest vehicles still need two queue spaces. The Melbourne hook lane retains its dedicated staging rule.

Tuning 22 spaces arrivals on shared receivers, timed corridors and tight turns. There is a longer break between oval departure waves, and left-driving outer turns now start farther offscreen. Timed closures keep accumulating queue pressure. Scoring remains at version 2. Existing records stay on the same board IDs despite changes in route difficulty.

The stage coordinates in `scripts/world_tour.gd` pair with the ground plans in `scripts/streetscapes/tour_ground.gd`. On a road edit, check the nearest platforms, entrances, water and paths in the same change. The scene builder fits both landmarks first. It then draws the paving and terrain, reserves activity along each walk, checks the approach sightlines, builds street walls and fills remaining curb space. The export bakes these static meshes. Traffic profiles in `tour_fleet.gd` only change vehicle geometry and paint.

Run the gallery command in the [README](../README.md) to generate 48 individual pictures and four contact sheets in `build/world-tour-gallery/`. Compare the previous views, inspect each road exit at the edge of the frame and run both control modes at each difficulty. For the second mode add `--single` after the arguments separator in the probe command.

## 3D World Tour in 1.27.0

Tap **Levels → World Tour** and zoom into a numbered group. Selecting a city brings its [landmark](review/world/islands.png) to the floating island above the sheet. Drag sideways across the sky to turn it, or tap the circular arrow for a quarter turn. The yellow button confirms the stop. Tapping outside the sheet or pulling down from the handle still dismisses it.

<img src="review/world/relief.png" width="310" alt="Barcelona and the raised world map"> <img src="review/world/relief-london.png" width="310" alt="London preview above a close view of western Europe">

The [terrain](../scripts/ui/tour_relief.gd) reads a single offline coastline mask. It builds 32 × 32 groups of blocks, reuses them during pans and increases the resolution as you zoom. Relief, desert, snow and tree placement are stylized. Only the coastlines and approximate destination coordinates use geographic data.

The [island](../scripts/ui/tour_postcard.gd) reuses the game's landmark geometry and car. The preview has its own camera and lighting. The car circles the road, clouds drift and a plane flies across the overview. Reduced motion stops the ambient animation and makes the rotate button turn immediately. Both scenes are released on leaving the map. Neither sends commands to the road.

Run `godot --path . --script tests/tour_scenes_test.gd -- --gallery` with a display to capture the 48 previews in collection order and check rotation, motion settings and cleanup.

## Interactive map in 1.26.0

Open **Levels → World Tour**. Tap a numbered region to see its destinations. Tap a pin or its name to preview the district, country and best score for the current mode and difficulty. Confirm with the yellow button. On the title screen, choosing a destination prepares the board for the first swipe. During a pause, you can resume the current board or start a different one.

<img src="review/world/map.png" width="310" alt="World Tour showing eight numbered groups at 390 by 844"> <img src="review/world/map-london.png" width="310" alt="London selected with separate pins for Swindon, Rotterdam and Paris">

The original map followed Atlas's dark ocean, green land and grouped destinations. Numbers count stops, a mint ring fills as you clear them, and individual cleared stops carry a checkmark. Yellow marks the current preview. Nearby stops separate at maximum zoom with lines back to their locations.

Drag inside the map to pan. Use the zoom buttons or a mouse wheel for scale, **World** for the overview and the arrows to step through destinations in collection order. **List** opens the selected collection page. Return with **Map** to keep the same view, or switch pages first to focus on another collection. **City** returns to the campaign. Pull down from the sheet handle or tap the town to dismiss.

### Map data and maintenance

Made with [Natural Earth](https://www.naturalearthdata.com/about/terms-of-use/). The artwork uses the public geographic data in Atlas's Natural Earth 5.1.2 snapshot. Gridlock stores approximate longitude and latitude alongside the stable board IDs in [the catalog](../scripts/world_tour.gd). These points represent cities or nearby landmarks. They do not change road layouts or saved progress.

Atlas supplied the city centers for 35 stops. Additional location references include [Storseisundet](https://en.wikipedia.org/wiki/Storseisundet_Bridge), [Brusio](https://en.wikipedia.org/wiki/Brusio_spiral_viaduct), [Monte Carlo](https://mapy.com/en/?id=1038094936&source=osm), [Harderwijk](https://en.wikipedia.org/wiki/Veluwemeer_Aqueduct), [Swindon](https://en.wikipedia.org/wiki/Magic_Roundabout_%28Swindon%29), [Sani Pass](https://www.geonames.org/957606), [Kruger](https://en.wikipedia.org/wiki/Lower_Sabie), [Nikkō](https://virtualglobetrotting.com/map/irohazaka/), [Mae Klong](https://thailandnavigator.com/places/mae-klong-railway-market), [Port Campbell](https://visitgreatoceanroad.org.au/attractions/12-apostles/), [Milford Road](https://en.wikipedia.org/wiki/Homer_Tunnel), [Bogotá](https://ungegn.un.org/dashboard/cities/details?id=208) and [Nazca](https://mapcarta.com/W875560540).

Version 1.27 uses a 2048 × 1024 grayscale image in place of the original overview and 32 detail textures. Godot imports it as an Image so the renderer can sample land cells directly. Normal builds need no Atlas checkout or external map service.

To regenerate the art, install Pillow in a Python environment and run `python3 tools/build_tour_map.py ../atlas/public/atlas/v1` with the Atlas snapshot available. Import the mask with Godot 4.7.2 and run `godot --headless --path . --script tests/tour_map_test.gd`.

## Original proposal

**Research and implementation plan for Sol · 23 December 2026**

Proposed expansion for Gridlock 1.23.0 at `1112601` · Godot 4.7.2 · tuning 21 · scoring 2

**Build Barcelona and Tokyo first.** One tests whether a place can feel unmistakable through its street geometry alone. The other tests whether the player can read a new interruption by watching people gather at a curb. Show these side by side on a phone before building the rest of the first set.

The expanded tour adds **48 finite road boards in eight sets of six**, spanning six continents. All released destinations open directly from Levels → World Tour. Together with the existing campaign, the complete game would have **69 roads and three dispatch shifts**. The player still controls all eligible traffic with one thumb. A city earns its place by changing what the player watches before swiping.

**[Browse the 48-stop atlas](review/world/atlas.html)** · **[Read the 42 additional level briefs](SOL_WORLD_TOUR_DESTINATIONS.md)**

Open the self-contained HTML locally to search for a place, compare challenges or filter by side of travel. The two Markdown documents are the implementation handoff. The atlas is a companion snapshot.

## Visual update · version 1.25.0

The [scenery review](WORLD_TOUR_SCENERY.md) includes current renderer captures for all 48 destinations. The game uses a separate landmark model for every board and compresses the geography to fit the traffic camera. The original traffic layouts and timings remain intact.

## Implementation record · version 1.24.0

All 48 destination IDs are playable in the World Tour picker. The authored catalog is in [world_tour.gd](../scripts/world_tour.gd). The game uses the same 60 Hz simulation with additional lane-specific reservations, finite receivers, two-stage hook turns, shared single-lane passage, crossovers, phased route conversion, waves and typed timed barriers. The scenery builder [WorldTourArt](../scripts/streetscapes/world_tour_art.gd) supplies grouped, locally styled street walls, footprint-checked landmarks, shoreline, rock formations, transit facilities and public spaces. Major route structures such as the bridges, aqueduct and wildlife crossing are built into the terrain by [Town](../scripts/town.gd).

![Actual first six in the renderer](review/world/first-stops.png)

![Actual varied infrastructure in the renderer](review/world/world-variation.png)

The supplied route studies are the design backlog. The playable layouts compress the studied intersections to suit portrait play. In particular, the engineering challenges use a one-tube controller at Homer Tunnel, opposed crossover lanes in Springfield, an extra lane that changes direction in Auckland, and draining route closures in São Paulo and Kuala Lumpur. Melbourne uses a two-stop, one-car hook pocket sharing the main intersection's exclusion rule. The crosswalk, runway and animal events use protected, deterministic closure windows. Toronto has a curbside lane-specific hold.

Several elaborate proposals use smaller first-release adaptations. Paris uses a larger single controlled ring with straight-through paths. Swindon is a single controlled-ring study with a nearby arrangement of scenic islands. Sani Pass uses a timed uphill route through a staggered grade in place of the two-leg passing-bay allocator. Some terminal and transit districts use seeded entry waves instead of the proposed parking dwell or passenger-level simulation. The diagrammed full circuits, all five playable Swindon rings, separate parking berth dwell and some detailed turn destinations remain enhancements. The game does not represent a real navigable street map.

Each of the 48 destinations cleared in both modes at all three difficulties for seed 1725 using the pressure-aware test policy. A second bank at seed 8201 tested all 48 in both controls on Normal and Rush Hour, checking vehicle spacing each tick. All Normal trials cleared and 93 of 96 Rush Hour trials cleared. Human familiar-place recognition and real-iPhone play remain pending. Timings and goals are still tuning values.

## Tour directory

| Set · stable IDs | Destinations in suggested order | First prototype |
|---|---|---|
| 1 · [First stops](#first-stops) · 21–26 | Barcelona → Rio de Janeiro → Tokyo → Cape Town → Chicago → Melbourne | Barcelona and Tokyo |
| 2 · [Street patterns](SOL_WORLD_TOUR_DESTINATIONS.md#street-patterns) · 27–32 | Dunedin → Buenos Aires → Lisbon → Marrakesh → San Francisco → Paris | Dunedin |
| 3 · [Waterfronts](SOL_WORLD_TOUR_DESTINATIONS.md#waterfronts) · 33–38 | Seattle → Rotterdam → Dubai → Mumbai → Atlantic Road → Auckland | Seattle |
| 4 · [High ground](SOL_WORLD_TOUR_DESTINATIONS.md#high-ground) · 39–44 | La Paz → Chongqing → Brusio → Sani Pass → Nikkō → Monte Carlo | La Paz |
| 5 · [Transit streets](SOL_WORLD_TOUR_DESTINATIONS.md#transit-streets) · 45–50 | Toronto → Dakar → Bogotá → Hong Kong → Addis Ababa → Mae Klong | Toronto |
| 6 · [Open roads](SOL_WORLD_TOUR_DESTINATIONS.md#open-roads) · 51–56 | Port Campbell → Nazca → Banff → Kruger → Milford Road → Guanajuato | Banff |
| 7 · [City rush](SOL_WORLD_TOUR_DESTINATIONS.md#city-rush) · 57–62 | New York → Adelaide → Cairo → Lagos → Singapore → São Paulo | New York |
| 8 · [Engineering feats](SOL_WORLD_TOUR_DESTINATIONS.md#engineering-feats) · 63–68 | Harderwijk → London → Gibraltar → Springfield → Kuala Lumpur → Swindon | Harderwijk |

Each set gives the player a fresh starting point. Start with an easy read, introduce a second demand, finish with a more demanding interaction. Restart the difficulty curve at the next set. Reserve advanced combinations for the back half of each set. Swindon is the final technical stretch goal. Keep its release independent of the preceding 47 boards.

The first six have full movement diagrams below. Every additional brief supplies its own geographic reference, proposed road connections, swipe decision, environmental composition and a test that can fail even if the level is technically clearable.

![Six proposed street layouts and their movement paths](review/world/route-study.svg)

[Full-size movement diagrams](review/world/route-study.svg) · [Game design](GAME_DESIGN.md) · [Street scale and density](SOL_NEIGHBORHOOD_SCALE_PLAN.md) · [Two-lane movements](SOL_TWO_LANE_ROADS_PLAN.md)

## First stops

| Stop | Stable ID · city | Player lesson | Normal goal | First comparison |
|---|---|---|---:|---|
| 01 | 21 · Barcelona | Send two streets together | 32 | Downtown |
| 02 | 22 · Rio de Janeiro | Empty both receiving lanes | 36 | Station Square |
| 03 | 23 · Tokyo | Clear the scramble before the crowd | 36 | Maple Street and Harbor Drawbridge |
| 04 | 24 · Cape Town | Leave room for the stadium wave | 40 | Hilltop Circle and Garage Rush |
| 05 | 25 · Chicago | Follow the boats to the next lift | 44 | Tram Avenue and Harbor Drawbridge |
| 06 | 26 · Melbourne | Finish a right turn on the next green | 36 | Station Square and Terminal Loop |

The displayed stop number and the stable board key serve different purposes. For this draft, stop 01 has ID 21 and stop 48 has ID 68. Command-line levels run from 22 to 69. Store the explicit IDs and only use ID + 1 for command-line selection. Goals, traffic rates, timings and difficulty order are **prototype values**. Keep IDs stable if tests change the order. Melbourne gets fewer cars because one turn requires two decisions. Keep the usual Busy and Rush Hour scaling and measure the resulting time to clear.

### What counts as an adaptation

Use **“Inspired by”** in the picker detail when space permits. The sources below document real places. The lettered intersections, lane counts, traffic directions on individual streets, timings, event frequency and targets are game designs. Rotate each plan as a unit to fit the camera. Preserve left and right, the relationship between streets and water, and the defining movement. No geographic north indicator is needed.

Before modeling each place, save a short reference note with a source link, a hand-drawn street plan, the three features being kept and any liberties taken. Compare a local street-level view and an overhead view. Draw original geometry and invented shop signs. Keep imagery, map tiles, logos and live map services out of the build. Use the local district name in the level row and the shorter city name in results. Verify names and local traffic conventions with someone familiar with the area when possible.

## 01 · Barcelona, Spain — Eixample

[Barcelona Tourism](https://bid.barcelonaturisme.com/wv3/en/page/19/eixample.html) identifies the grid and clipped block corners as defining features. The [city’s Cèsar Martinell garden](https://guia.barcelona.cat/ca/detall/jardins-interior-d-illa-de-cesar-martinell_97142135851.html) shows the quieter world inside a block, enclosed by galleries and balconies.

**Build one full block.** A is southwest, B northwest, C northeast and D southeast. Send eastbound traffic A → D and B → C, northbound A → B and southbound C → D. Use straight streets and start near the existing 6.9-unit pitch. Cut the building and pavement corners back at 45 degrees. Keep stop lines against the actual conflict area. Stagger the two eastbound arrival bursts by about one block of travel.

**The decision.** A horizontal green starts two convoys. Hold it to catch both second crossings or switch early to relieve the avenues. D receives two streams that already passed a light. Unlike Downtown, the directed links cannot form a closed cycle. A player can focus on making a green wave.

**Make it recognizable.** Wrap warm, attached apartment fronts around a planted court. Step the near wing down to reveal balconies, laundry and the passage into the garden. Crop neighboring octagons at all four edges. Reserve one chamfer for a café, another for deliveries. Skip the distant cathedral.

**Prove it.** In a recorded opening, one held horizontal green clears both eastbound routes through two lights. On a second seed an earlier vertical switch saves a red queue. Check all four clipped corners at 320 × 568. A player should see the octagon with the HUD hidden.

## 02 · Rio de Janeiro, Brazil — Copacabana

[Riotur](https://www.riotur.rio/o-que-fazer/copacabana-e-leme) describes Avenida Atlântica’s wave mosaic, hotels and kiosks. [Rio’s operations center](https://cor.rio/corrida-em-copacabana-interdicao-da-avenida-atlantica-sera-antecipada-neste-domingo-12-4/) documents a beachside carriageway closure and reversible lane on the building side for a Sunday event.

**Build a Sunday waterfront.** Keep the beachside carriageway open to people for the whole run. Give cars a two-way avenue on the building side. Put two T-junctions about 9.2 units apart. Both feeders approach from inland. At A, a northbound car turns right into the eastbound lane toward B. At B, a northbound car turns left into the westbound lane toward A. Each continues straight out after the opposite signal. Both avenue lanes also receive through traffic from offscreen.

**The decision.** One vertical swipe feeds both halves of the same block. A horizontal green drains both in Flow. In Single release choose the crowded direction first. Leave the beach road visibly separated by planters and a low barrier. There is no mid-run reversal.

**Make it recognizable.** Run one long band of contrasting wave paving along the sand. Place a bike group on the closed road, a kiosk at a path and a net near the water. Build a continuous hotel frontage with varied balcony depths on the opposite side. Let the shoreline curve beyond the active signals. Keep the lanes straight.

**Prove it.** Fill A → B with a van at the tail. A’s turn must wait, B’s turn can still go, and the relief cue points east. Reverse the setup. No car can reverse lanes or enter the beach path. Include granted turns in occupied space before the rear clears.

## 03 · Tokyo, Japan — Shibuya Scramble

[GO TOKYO](https://www.gotokyo.org/en/spot/78/) locates the crowds between the station and the surrounding shopping streets. [JNTO](https://www.japan.travel/en/spot/2177/) describes pedestrians crossing from all directions and [documents left-hand driving](https://www.japan.travel/en/plan/getting-around/cars/).

**Build the crowd as a signal.** Use a left-running, two-way north–south spine. A is a smaller eastbound station street. B is a broad intersection with two-way cross traffic, diagonal crosswalks and a fifth pedestrian plaza. Keep vehicle commands on four headings. A remains playable during the scramble.

**First timing experiment at 60 Hz**

| Starting tick | Player sees | Model action |
|---|---|---|
| 300 | Small groups gather behind the curbs | Preview only. Cars can still enter B. |
| 480 | Waiting figures reach the curb and the crossing indicator changes | Close B to new grants. Drain every committed movement for at least 120 ticks. |
| 600 or later | Pedestrians cross in several directions | Start only after the last rear clears every stripe. Hold B for 180 ticks including the last walkers leaving. |
| Reopen | Clear stripes and a visible curb green | Restore eligibility. Held green resumes automatically. Schedule the next preview 480 ticks after reopening. |

**The decision.** Clear B before the crowd, then serve the side street at A without packing the northbound link. Set the next green as the last walkers leave. Single release only sends cars when eligible. No gesture can shorten the crossing or touch a pedestrian.

**Make it recognizable.** Frame the scramble with a station canopy, a slanted shopfront and luminous, abstract sign panels. Group figures into a few batches moving along authored paths. Use the simulation clock, freeze on pause and show static occupied stripes with a countdown for reduced motion. Protect vehicle colors and pressure bars at night.

**Prove it.** Hold a partner reservation through tick 600. Walkers stay on the curb until both lanes clear. Keep downstream space for every vehicle admitted across B, including southbound cars heading to A. Verify the camera shows a useful move at A throughout a typical closure.

## 04 · Cape Town, South Africa — Green Point

The [engineering account of Green Point Circle](https://www.idc-online.com/technical_references/pdfs/civil_engineering/Granger_Bay_Boulevard_and_Green.pdf) describes an elevated rotary over a pedestrian concourse serving the stadium and waterfront. [South African traffic-circle guidance](https://www.arrivealive.co.za/safe-driving-at-the-roundabout-traffic-circle-and-mini-circle) specifies clockwise circulation.

**Build the level in section first.** A is a street crossing at the start of a broad climb. Northbound traffic continues to the raised rotary B. A westbound stadium departure stream enters B from the right. Eastbound traffic crosses A. Model a real gap under the ring with a visible walking route and daylight through the center. Start with three waiting spaces on the final climb, measured between clearance and stop. Every approach follows the same clockwise lane and exits straight ahead.

**The decision.** A visible group leaves the stadium forecourt in a seeded burst. Serve horizontal traffic to let that wave through B while also clearing A’s cross street. Holding vertical too long sends another group up the short ramp ahead of the wave. Start the cars beyond the frame, with a cue at the access road before the surge.

**Make it recognizable.** Crop a large oval stadium roof into the far edge, give it a broad plaza and connect the plaza under the ring to a transit canopy. Support columns must leave the route open. Walkers below have no effect on cars. This is the opposite timing lesson to Tokyo.

**Prove it.** Sample signed arc travel for cars and vans from both entries, compare with arrow tangents, and verify the opposite sign still holds on Bakery District, Hilltop Circle and Crescent Circle. Force a full climb, drain it and recover. A crowd below never closes the rotary.

## 05 · Chicago, United States — Chicago River, Main Branch

The [Chicago Architecture Center](https://www.architecture.org/online-resources/stories-of-chicago/chicagos-movable-bridges) explains the seasonal lifts for tall-masted boats. [Chicago Loop Bridges](https://chicagoloopbridges.com/MovableCR.html) describes fleets traveling through the system one bridge at a time.

**Build two opposite approaches.** An eastbound river drive links A → B on the near bank. The west bridge carries cars north from A over lift 1. The east bridge carries cars south across lift 2 into B. A single fleet travels east. Make both bridges visible at once. Use two local gates with independent decks, stop lines and state. Begin with a four-second lift window per bridge and a three-second visible sail between lifts.

**The decision.** The first lift queues outbound cars after A. The second cuts off arrivals before B. During the first lift, use vertical green to empty the second landing. Switch horizontal to clear the river drive, then catch the reopened outbound road. The traffic moves in opposite directions even though both bridges share a Flow axis.

**Make it recognizable.** Show paired steel leaves, squat operator houses, a stepped riverwalk and a wall of varied tall buildings behind the far bank. Use the same small fleet all the way across. A boat waits upstream until its bridge is visibly open. Never teleport it to bridge 2.

**Prove it.** A late van on bridge 1 delays the fleet and the second warning by the same amount. Trigger lift 2 from actual first passage and reopening, with visible lead time. Prevent entry onto lift 2 without a free landing space before B. Test a long drain, pause mid-lift, resume, replay and both directions of pressure relief. No bridge moves under a vehicle.

## 06 · Melbourne, Australia — Central city tram streets

[Transport Victoria’s hook-turn guide](https://transport.vic.gov.au/road-and-active-transport/road-rules-and-safety/hook-turns) explains how a driver turns right from the left lane, waiting for the receiving street’s green to keep the intersection clear for trams. Its [tram guide](https://transport.vic.gov.au/road-and-active-transport/road-rules-and-safety/driving-with-trams) gives the local context. Model one signed intersection in the central city, without claiming a particular street pair.

**Build the smallest working hook turn.** At A, a northbound through lane runs parallel to the tracks. A separate left lane carries right-turning cars. An eastbound through street continues from A to B, where a northbound street crosses it. The hook and through cars share one eastbound receiving queue. Show rails and a tram at a stop beyond the playable area. Keep the moving tram closure out of this prototype.

1. **Up** admits the lead turning car to a marked far-left waiting position. Reserve one car-sized space clear of tracks, through paths and crosswalks. Limit the turning stream to cars in the pilot. A second turner waits behind the original line. Through traffic can continue.
2. **Right** finishes the turn once conflicting grants clear and the receiver has room. In Flow either horizontal swipe works. Give the waiting car the first safe slot ahead of newly released eastbound traffic at A. A green at B still drains the receiver. In Single release a right swipe with no room can serve B, then the player swipes right again when space opens.
3. **Continue east to B.** Preserve vehicle ID, color, stopped time and score history. Award points once after B. A forced wait uses normal wait scoring. Never grant an automatic Nonstop bonus for staging.

**The decision.** Holding vertical keeps the avenue moving but fills the waiting space. Switch to finish the turn before the next group arrives. In the first lesson show “Up to wait · right to turn” in Single release or “Vertical in · horizontal out” in Flow. Use a curb line and the existing bracket. Keep arrows out of the intersection.

**Make it recognizable.** Run twin rails through the scene, repeat thin wire poles along the curb and frame a covered shopping arcade with narrow lanes behind it. The waiting car should be the clearest moving object at the corner.

**Prove it before shipping.** Model the pocket as a distinct one-place stop, with its own direction, pressure, release check and reservation. Do not hold A’s lock while parked or repeat A in the same road’s crossing list. Include the pocket in swipe previews, loss advice and policy choices. Test a late phase change during entry, a full exit, a van passing the waiting car, an empty pocket with continuous eastbound arrivals and a second turner. Require a legal recovery whenever B can drain. If people repeatedly interpret the pocket as a crash, hold Melbourne for revision and ship the other five independently.

## Navigation and replay

Keep the existing four tabs and the fixed sheet. Within Levels, use a **City / World Tour** switch in the current header. City keeps its six chapter pages. World Tour gets one horizontal strip of eight named set buttons and a vertical list of six locations. Show partial neighboring buttons, selected state by shape and text, and a compact set count. Keep the active button in view. At 320 × 568 scroll the list inside the fixed bounds. Do not shrink rows or open a second sheet.

- A set button changes only the six rows. A tap on a destination starts play. Open on the current board, remember both section positions during the session and restore the last played board on relaunch. Keep the daily row in City and its schedule unchanged.
- Latch horizontal movement to the set strip, vertical scrolling to the list, and pull-down dismissal to the handle or a list already at its top. A drag cancels the row tap. Preserve outside-tap dismissal. Neither a menu swipe nor a second finger may dispatch traffic. Check the handle, footer and sheet edge stay still when changing sections or sets.
- Show the destination, district and best score in each row. Reuse existing clear records to earn a landmark silhouette on first clear. Show **4 of 6 visited** for the current set and **17 of 48** for the tour. Count only published IDs. Always show the correct partial denominator during rollout. Replaying improves records without adding visits. City remains out of 20.
- Results offer the next published stop, including across a set boundary. The final published stop offers Replay. A loss retries the current board. Preserve Same traffic, the upward shortcut and the existing score categories. City still ends at Coastal Loop.
- Keep the global phase rule, both gesture mappings and both control modes. Preserve the active green through every temporary closure in a run. Keep all time and weather settings independent of gameplay. Seed scripted events such as the SMART diversion separately from cosmetic rain. No permanent map, travel progress or extra HUD panel during play.

## Build the first six

| Change set | Files and work | Exit condition |
|---|---|---|
| 1 · Catalog and Barcelona | [LevelRoute](../scripts/level_route.gd), [main](../scripts/main.gd), [menus](../scripts/ui/menus.gd), [Traffic](../scripts/traffic.gd), [ArrivalDirector](../scripts/arrival_director.gd). Separate tour navigation from campaign order. Build the Barcelona graybox and one complete block. | A 1.23 save opens with the same city, records, difficulty and unlocks. Barcelona is selectable in one tap from its row. City progression and daily seeds match baseline. |
| 2 · Tokyo and shared gates | Add board-specific driving side, guarded downstream storage and a multi-lane pedestrian closure. Update [Town](../scripts/town.gd), [HUD](../scripts/hud.gd) and [GapPolicy](../scripts/gap_policy.gd) together. Prototype Tokyo in an isolated fixture until Rio’s lower ID exists. | Compare Barcelona and Tokyo at phone size. A held green, a late van and an already moving pair all behave safely. The crowd never overlaps a vehicle. |
| 3 · Rio and first three | Generalize the existing Station Square lane-transfer code for two T-junctions. Add authored compositions to [NeighborhoodArt](../scripts/streetscapes/neighborhood_art.gd) using [Streetscape](../scripts/streetscapes/streetscape.gd). | All three boards play in both modes. Station Square retains its recorded outcomes. No empty ID or placeholder row is public. |
| 4 · Cape Town and Chicago | Pass circulation through the path builder and ring paint. Generalize the garage burst source. Drive two bridge transforms and the fleet from one sequence of simulated gate events. | Both boards visibly explain the next wave. Test all old rotaries, timed gates and overpasses. This is the five-city fallback release point. |
| 5 · Melbourne | Test a pocket and receiver in isolation, then connect scoring, relief hints, gestures and scenery. | A held receiving green completes a legal staged turn, occupied staging never counts as gridlock, and new players can explain the two swipes. |
| 6 · Pilot release | Complete the test matrix below. Update [game design](GAME_DESIGN.md), [traffic simulation](TRAFFIC_SIMULATION.md), [art direction](ART_DIRECTION.md), [roadmap](ROADMAP.md) and [release evidence](RELEASE.md). | Publish measured results, named remaining risks and captures for every destination. |

## Build the next 42

**Implement the smallest reusable behavior first.** Work in isolated test scenes for out-of-order experiments. Publish one complete six-stop set at a time when possible. Keep the easier stops available if an experimental board needs more time.

| Set | Reuse and build in this order | Gate for wider rollout |
|---|---|---|
| 2 · Street patterns | Start with Dunedin’s two travel times and San Francisco’s descent. Reuse per-stop directions for Lisbon, exit assignment for Marrakesh and divided lanes for Buenos Aires. Extend Cape Town’s rotary path for Paris. | A short and a long exit share the same ring without changing its circulation or promising the same exit space. |
| 3 · Waterfronts | Generalize departure waves in Seattle, independent turns in Rotterdam, and measured crests on the Atlantic Road. Test successive receivers in Dubai and fair merging in Mumbai before Auckland’s change of direction. | The reversible strip drains completely and switches once. The usual lanes keep moving through the change. |
| 4 · High ground | Build La Paz and Chongqing with existing elevation tools, then Nikkō’s two paths and Monte Carlo’s return. Use a single train timeline in Brusio. Prove the two-leg allocator separately for Sani Pass. | Traffic and camera projections agree at every height. A full passing bay has a legal way out. |
| 5 · Transit streets | Isolate one lane for Toronto. Reuse seeded waves for Dakar, turn transfers for Bogotá and separated exits for Addis Ababa. Then combine two tram requests in Hong Kong and multiple clearance checks at Mae Klong. | Protect only the affected movement. Overlapping closures never expose a one-tick green. |
| 6 · Open roads | Start with Banff and Nazca. Test delayed return at Port Campbell and guarded animal passage in Kruger. Reuse the narrow-road controller at Homer Tunnel and destination reservations in Guanajuato. | No stopped vehicle is hidden in a tunnel. No unserved queue points toward a permanently closed route. |
| 7 · City rush | Build New York’s opposing pulses, Adelaide’s walking delay and Cairo’s deck. Add Lagos’s three-way merge and Singapore’s parallel bays. Finish with the single deck conversion in São Paulo. | Preserve IDs, total demand and point accounting across pickups, delayed departures and route changes. |
| 8 · Engineering feats | Use Harderwijk as a control for London’s shared lift. Reuse timed clearance for historical Gibraltar. Prototype Springfield’s two crossovers, Kuala Lumpur’s evacuation and Swindon’s multi-ring separately. | Require matched traces across weather, fair simultaneous requests and independent player recognition of each route. Keep failed experiments out of the release. |

### Shared rules to prototype

| Problem | Proposed contract | Negative test |
|---|---|---|
| Linked sources and delayed returns | Author demand by source using a seeded schedule. A bus, cabin or crowd visual reads that schedule. For a parking loop, keep the car in simulation with its original ID and waiting history. Use a fixed dwell at a marked berth, with the existing stopped-time scoring rule. Start an exit queue only when ready. | Remove all decorative motion. Arrival ticks, grants and points remain identical. No hidden backlog materializes at the screen edge. |
| One lane used both ways | Alternate eligible directions when both are waiting. Start with a maximum of three space units per contested batch. Close the entry, drain, then hand over. A lone direction can reuse the lane. Count vans as two. Require free downstream units before admission. On Sani Pass use separate directional berths at P, each fitting a van, and keep egress ahead of fresh entry. | Test equal-tick requests, a waiting van against a stream of cars, and a blocked destination. No forced wrong-way release or starvation once space is available. |
| Lane-specific holds | Identify the affected movement and stop. Use open → draining → occupied → open. Union overlapping requests. Reserve the full receiving footprint before entering a protected crossing. Use a fixed pressure allowance for the complete authored cycle and show the actual reopening state. | Delay a partner reservation past its advertised time. No vehicle, boat, train, pedestrian or animal may enter a conflicting path. Pressure continues while blocked. |
| Route conversion | Announce once, stop admissions, preserve earlier grants, then change lane use after the last rear clears. Route uncommitted demand at a visible upstream fork. Keep a legal receiving route for every waiting car. Retire a closed queue only when empty. | At the same tick request a grant and closure. Closing wins for new requests. Replay with an occupied exit and compare final car IDs. |
| Crossovers and rings | Define explicit incompatible movement pairs and reserve receiving capacity atomically. In Flow arbitrate opposing requests that cannot safely run together by oldest eligible request, rotating exact ties. Enforce bounded batches. Single release serves only the requested movement. Preserve normal spillback elsewhere. | Check the projected heading against the actual approach. A busy lock alone cannot trigger Gridlock. Check all legal swipes and pending automatic moves before declaring a permanent failure. |

**Prevent duplicate levels.** Before art approval, record the sequence of stops and axes, capacity bottleneck, source pattern and best response on two matched seeds. Compare against the closest existing and tour boards. If rotating the plan or swapping the background leaves the same choices, change a route or drop the weaker board. In particular, compare Tokyo with Toronto (whole crossing versus curb lane), Seattle with Adelaide (one unloading wave versus two delayed banks), Chicago with London (sequential versus shared lifts), Banff with Kruger (separated versus at-grade wildlife) and Auckland with São Paulo (reversal versus permanent removal). For New York, compare against Old Town with identical arrival totals. Keep the board only if the paired outside pulses change when a player should switch on the middle street.

### Catalog, saves and rendering

- **IDs and totals.** Leave `LevelRoute.ORDER`, `PAGES`, `track_neighbor` and classic unlocks intact. Add a tour catalog keyed by stable ID. Store set, order, display name, district, driving side, Normal goal, lesson, traffic definition, art composition and a published flag. Derive lists, neighbors, counts and result destinations from published entries. A missed prototype must never renumber later saves.
- **Sparse releases.** The current `initial_access()`, command-line selection, score arrays and [baker](../tools/bake_scenery.gd) assume dense indices. Keep arrays sized through the maximum allocated ID and use explicit playable IDs for selection, validation, tests, random policies and baking. Preserve original key semantics in [DriveRecords](../scripts/drive_records.gd). Ignore unknown or unpublished IDs for selection while retaining their stored records. Test a build with ID 26 omitted and ID 27 present before relying on partial releases. Keep `SAVE_VERSION` unchanged for additive records. Test migration separately if changing the schema.
- **Board definitions.** Use typed definitions for the tour. Existing tables such as `Traffic.GOALS` and `ArrivalDirector.BASE_INTERVALS` are constants. Add lookup functions that read the old tables for IDs 0–20 and the new catalog for tour IDs. Validate every road’s entry length, direction, segment count, receiver, capacity and gate at startup. Route scenery anchors and frontage budgets through the same ID. Keep the original traffic definitions and random streams intact. Replace campaign assumptions such as `Traffic.LEVEL_COUNT - 1` in menus and [progression tests](../tests/progression_test.gd). Audit `multi_lane()`, `has_nonstop()`, difficulty overrides and numeric filters. Budget total demand across entrances. Measure offscreen run-in and usable bumper space from each path.
- **Movement.** Thread the side sign through `_add_divided_lane`, `Road._circle_path`, `Town._roundabout`, stripe placement, hints and arrows. Never mirror the camera or the swipe. Extend `occupancy`, `_exit_units`, `held_exit_direction`, transfer scoring and `_record_exit_hold` beyond their Station-only checks. Derive incoming reservations from the actual receiver and segment. Use explicit compatible movement pairs for turns. Opposite headings alone do not prove swept paths are clear.
- **Gates.** Use `LocalGate` with a per-crossing kind and schedule. Today the local sequence is tied to Tram Avenue and Incident Response. Check all `reservations_at()` before closing. Add separate warning, draining, occupied and reopening visuals. Keep pressure and wait-point decay active during closures with the existing fixed gate budget throughout the cycle. Keep Queue Overload distinct from all-crossing Gridlock. A timed reopening or legal pocket exit precludes permanent deadlock.
- **Rendering.** Extend [the scenery bake](../tools/bake_scenery.gd) and validate procedural and baked paths. Keep compact static color and shadow meshes. Pool dynamic walkers, boats and decks. Place the main feature first, reserve sidewalks and approaches, then fill adjacent parcels through and beyond all frame edges. Preserve recent zoom and scale. Shorten a repeated facade or crop a roof before shrinking an entire district. Keep every playable stop, pressure bar and moving approach visible.

### Keep the Pages build practical

Benchmark the first six **before multiplying the artwork**. Record compressed bytes per scene, total pack size, first playable frame, cold and warm level switches, peak memory and frame timing on both native and Web. Report a 48-board forecast using the median and largest measured scene deltas. Separate geometry growth from engine download size. Keep a self-contained export. Reuse mesh builders, material palettes and prop kits. If the pack grows too quickly, test rebuilding repeated background lots from compact deterministic placement records on level load. Compare load times, memory and visual signatures with baked output before changing the release path. Keep the active board and at most the next board warm. Test ten cross-set jumps for retained meshes and rising memory.

## Acceptance and evidence

1. **Rules and saves.** Add `tests/world_tour_test.gd` with one named case per destination plus shared rule fixtures. Test all six combinations of mode and difficulty. Reproduce seed, commands, reservations, pressure, vehicle IDs, outcomes and score on replay. Compare the original 21 boards on matched traces before and after. Load a fresh profile, a legacy profile and a full 1.23 profile. Verify separate bests, clear marks, last city, both sections, daily stamps and all three dispatch records after reload.
2. **Balance.** Extend [policy tests](../tests/policy_test.gd) with an explicit tour filter. Use the existing 45-tick cadence, 9,000-tick cap and seeds 1725–1744. Compare rotation, first available and informed play. Run 2,160 trials for each six-board set. Across 48 boards × two modes × three difficulties × three policies × 20 seeds this gives **17,280 proposed trials per seed bank**. Repeat on unseen seeds 8201–8220 after tuning. Record per-board clears, overload cause, points per cleared car, Nonstop share, time, peak pressure and the number of signature events seen. Aim for at least 18/20 informed clears per combination. Investigate any board regularly won by holding one phase or finished before its defining event. Test idle and each fixed phase separately.
3. **Geometry and presentation.** Run [endurance](../tests/endurance_test.gd), [scenery](../tests/scenery_test.gd), [conditions](../tests/conditions_test.gd), [layout](../tests/ui_layout_test.gd) and [navigation](../tests/ui_navigation_test.gd). Use [captures](../tests/capture_streetscapes.gd) at 320 × 568, 375 × 667, 390 × 844 and 430 × 932. Save opening, peak event, recovery, night rain and morning snow. Check approach visibility, cars entering at full size, legibility without color or sound, correct lanes and absence of scenery cutoffs. Include reduced motion and both swipe mappings.
4. **Performance and packaging.** Run the repository verification list in [AGENTS.md](../AGENTS.md). Bake and build with Godot 4.7.2. Check all 69 roads and three dispatch shifts if the full set ships. Compare three matched 60-second runs against 1.23 on the same device and renderer. Use Downtown as a control and Tokyo at peak crowd as the new stress case. Record setup time, p95 frame time, draw calls and Web pack growth against 5,880,632 bytes. Investigate a control regression over 10% or sustained frame loss. Verify the Pages build in WebKit and Chromium including reload and saved records.
5. **Human review.** Use five first-time players per six-stop set, rotating the order and limiting each session to one set. Hide place names and ask what is happening, where the next queue will build and which swipe they would try. Then offer the six names and ask them to match the scenes. Aim for four of five to predict the defining move within two attempts per destination. Ask which destination they voluntarily replay. Record geographic familiarity separately from control comprehension. Verify thumb reach, motion and sustained play on a real iPhone when available.

**Original proposal scope.** The research, planning atlas, six pilot diagrams and acceptance criteria preceded the 1.24 implementation. The implementation record at the top reports the results and remaining adaptations. Human recognition, enjoyment and phone performance remain open.
