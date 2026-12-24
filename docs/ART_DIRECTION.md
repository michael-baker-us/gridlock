# Art direction

## Small movements · 1.49

[City life](CITY_LIFE.md) replaces the repeated three-bird flyover and miniature landmark orbits. Keep most skies clear. Choose formations and routes for the destination, with long quiet gaps, no HUD labels and no gameplay effect. Attach sports to existing pitches. Where a mill or wheel turns, bake only the support and build moving parts in the registered parcel. Keep the Seattle cabins and Vienna cabins upright. Stop decorative animation with Reduce motion.

## City gardens and bridge lights · 1.47

[Visual review and matched frames](TOUR_LIGHT.md) · [Phone checklist](DEVICE_TEST.md)

Treat the view from above as a plan of lived-in streets. Vary height and roof use within the registered building footprint. Set taller floors back above the storefront, reserve part of the frontage for terraces and break long blocks with planted courts. Keep each new detail inside its projected clearance. Reuse the existing alley and door links. Distribute young and mature trees in uneven groups.

The district map now uses RGBA8. The first three channels retain their existing roles. Alpha holds the highest sampled solid up to eight world units. Read it outside the face of a wall to estimate shelter. The bridge channel comes from the same bank cut as the land mesh. Avoid adding another surface across the mouth of a harbor. Fixed structures can use UPLIT for a warm gradient after dark. Colored signs, the traffic palette, street markings and the HUD are separate.

## District lighting · 1.43

[Lighting study and paired frames](DISTRICT_LIGHT.md) documents the new materials and fixed-camera comparison. Keep the road and pressure marks clear. The second component of the baked mesh UV stores the signed shoulder coordinate for Tour asphalt only. Taper it to zero at crossings. The first component still identifies weather surfaces.

Create a single 256 × 256 RGB map while batching each district. The red channel describes nearby building and planting mass. Windows, lamps, signs and beacons contribute to the other two channels. Use the same texture in every time and weather combination, including when live conditions change. Keep warm and cool pools close to sources and leave bright road paint, cars and the HUD out of the ground shading.

Use chamfered crowns or tiered conifers in the tested planting envelope. Keep roof gardens, solar panels, vents and roof windows inside their lots. Landmark details should survive at a width of roughly a quarter of a phone screen. Barcelona uses clustered spires, Paris uses an open lower level with stone feet and Tokyo uses contrasting bands and viewing decks.

## Light and movement · 1.41

The [visual study](WORLD_TOUR_141.md) compares the same traffic, camera and time at phone size. The main light casts a single orthographic shadow over the batched neighborhood. A short camera depth range keeps the shadows on the visible board. Cool lower floors, brighter roof edges, changing glass and tiled roofs establish scale. The Compatibility renderer needs less direct light to keep pavement and roof detail visible in daylight. Keep moving cars, paint and the warning marks readable in shade and precipitation.

Build moving landmark parts in the six-by-four local parcel and transform them with the baked lot. Keep the cabin level as the wheel turns and both cable cars attached to the actual slopes. The same batch draws passengers, umbrellas and shoreline activity. Sample at 20 Hz from the simulation clock. Freeze decorative motion under Reduced Motion. Preserve crossing reservations and make background pedestrians visually separate from playable crossings.

## World Tour locations

Each World Tour board reserves a landmark site before adding ordinary lots. [TourLandmarks](../scripts/streetscapes/tour_landmarks.gd) builds the silhouettes, and WorldTourArt adds the surrounding district. Keep queue sightlines clear and use local rooflines, terrain, planting and street furniture to make the district recognizable at phone size. See the [48-board scenery review](WORLD_TOUR_SCENERY.md).

Place the recognizable district feature on the actual street composition first. Barcelona uses several neighboring chamfered courtyard blocks, Rio has a continuous beachfront public promenade and hotel frontage inland, Tokyo has a large scramble and signed station, and Melbourne has a domed station frontage and tram rails. Urban tower sizes and window spacing use the existing exaggerated car scale. Mountain scenes use faceted rock silhouettes and connected forest lots. Infrastructure scenes use actual road decks and separated pathways where relevant. The remaining city-specific reference briefs and renderer captures are in the [World Tour plan](SOL_WORLD_TOUR_PLAN.md).

Gridlock uses a colorful miniature town with a fixed orthographic camera looking diagonally across the roads at a 40-degree yaw and 50-degree elevation. The broad visual influence of Crossy Road informs the angled, block-built streetscape. Gridlock has original neighborhood geometry, vehicles, icons, roads and traffic interaction. The tighter camera fits the playable approaches and intersections, leaving room for portrait safe areas, score and gesture prompts. Scored traffic continues along streets beyond the camera edges. At the 390×844 design size, the closer framing makes the original four layouts approximately 16%, 13%, 29% and 11% larger than version 1.4.0.

Road asphalt and sidewalks extend to the world boundary, beyond both sides of the portrait camera. Painted stop lines and space marks identify the controlled portions. Cleared cars continue along scenic exit paths and retire outside the visible area. The fixed camera fits the playable approaches and the controlled Bakery District roundabout.

Each neighborhood has its own landscape palette and mix of original block-built structures:

| Neighborhood | Visual identity |
| --- | --- |
| Market Corner | Warm farm village, red barn and silo, terracotta cottages, striped market stalls and gardens |
| Park Avenue | Leafy suburbs, detached homes with garages and driveways, lawns, pools, playgrounds and river bridge |
| Bakery District | Warm autumn colors, shops and rowhouses, market square and a landscaped controlled roundabout with a fountain island |
| Downtown | Cool urban concrete, a varied skyline of five glass, stepped and concrete skyscrapers, offices, apartments and plazas |
| Harbor Drawbridge | Canal banks, harbor cargo crane, containers, fish shops, ferry and articulated lifting road deck |
| Rail Yard | Weathered industrial town with boarded windows, corrugated roofs, cracked lots, salvage yard, cargo containers, repair workshop, freight depot and train |
| Hilltop Circle | Raised grassy terrace, retaining walls, alpine lodge, climbing road and rotary fountain |
| Coastal Loop | Continuous sandy coastline and turquoise ocean, foam, palms, striped umbrellas, boardwalk, pools and surf shops |
| Old Town | Warm masonry, historic clock tower and cobbled square, market lots and slanted boulevard |
| Garden Bend | Football stadium with striped pitch, seating tiers, goals and floodlights, beside the long curved parkway |
| Crescent Circle | Botanical conservatory, garden terraces, two long sweeping links and a rotary fountain |

Version 1.17 introduces an authored composition for each of the nineteen neighborhoods. Ground regions and footpaths continue through the camera edges. Homes face connected driveways, workshops share loading courts, and parks contain related planting groups. The scene builders use explicit neighborhood coordinates and rotate each facade towards its walk. The visual hierarchy reserves near intersections for low scenery. Tall buildings occupy rear sites that preserve projected views of stopped cars.

| Experimental neighborhood | Visual identity |
| --- | --- |
| Terminal Loop | Glass arrivals hall and annex, rain garden, staff parking and stepped banks |
| Skyway Exit | Distribution buildings, container yards, maintenance paths and raised viaduct |
| Garage Rush | Parking structure, office halls, marked parking courts and planted forecourts |
| Highway Merge | Engineered drainage swale, sound walls, terraced roadside banks and maintenance depot |
| Tram Avenue | Ballast, platform shelter, brick track boundaries, house rows and allotments |
| Incident Response | Tow depot, service bays, repair workshops and parts storage |
| Express Exit | Open fuel canopy with pumps, service court and delivery yard |
| Spiral Terrace | Stone-faced planting bands following the climb, stepped hillside gardens and a lower court beneath the viaduct |

The roundabouts retain landscaped islands and fountains. Bridge leaves, ferry, train and crossing arms animate from the deterministic gate state. The raised roads use the same geometry as the driving paths, with visible pier footings. A site registry checks the complete oriented footprint against sampled pavement, gate corridors, landmark lots, supports and sightlines to waiting cars. Outdoor pads and footpaths sit below the driving surface. Static scenery is baked into a combined vertex-colored mesh and a shadow batch, with metadata for footprints, access walks and lamps. Cars and vans retain their pooled nodes, shared geometry and instanced shadows. Nunito Bold and Black provide rounded typography under the bundled SIL Open Font License.

See [Streetscape redesign](SOL_STREETSCAPE_PLAN.md) for the design studies and engineering review.

| Event | Feedback |
| --- | --- |
| First swipe | Direction and countdown occupy the multiplier area until play begins. Rejected input changes the hint to amber. |
| Continuous Flow | Mint road arrows show both green directions. During amber the arrows disappear and a small arc advances in the header. |
| Single release and drag | A thin curb underline identifies ready groups, amber for possible spillback. Pressure takes precedence. |
| Release | Cars move. The car icon briefly brightens with a shared sound and optional haptic. Keep the crossing surface clear. |
| Points | Keep type in place. Tint the score, underline a new record and show streak progress inside the dark multiplier inset. |
| Pressure | Grow a line on the projected shoulder. Add contrast and width at warning, two moving marks for faster pressure and three diagonal stripes at 75%. |
| Spillback | A short tick marks the Tour threshold. Two transverse bands mark restricted exits. |
| Priority | A shrinking stripe beside a waiting vehicle tracks its five-second bonus window. |
| Queue overload | Show the full curb on the frozen board and explain the saving direction in results. Swipe up to retry. |
| Timed closure | The railing, raised deck or moving train shows the closure. Keep the curb visible as the queue grows. |
| Physical blockage | Trace the occupied intersection’s corners in amber or outline the occupied rotary. |
| Gridlock | Frozen board, blocked intersections outlined red, explicit loss reason and swipe-up retry. |
| Complete | Frozen board, result and swipe-up action. |

Reduced Motion keeps the directional and pressure cues, with immediate totals and steady icon colors. [Quiet streets](QUIET_STREETS.md) records the visual comparisons and references.

## Time of day and weather

Every neighborhood uses the same runtime atmosphere system. Morning has warmer low-angle lighting and cool fill. Day uses the original bright palette. Sunset brings amber light and early illuminated lamps. Night uses cooler light, warm glowing windows and lamp pools, plus illuminated headlights and rear lights. Road markings and vehicle colors retain visibility.

Clear uses the selected sunlight. Overcast softens light and desaturates the scene. Rain draws moving streaks over dark, irregularly wet asphalt. Snow covers upward-facing land, roofs, trees and other scenery with snow while water, road paint and cleared roads remain visible. Fog adds slowly drifting translucent mist with bounded opacity. Reduced motion freezes the animated weather layer. The overlay sits under the game HUD and uses a single canvas shader.

The existing baked vertex-colored meshes carry surface classifications in their UV channel. A shared runtime material uses these classifications to distinguish asphalt, road paint, water, windows and lights. Lamp positions are baked alongside the unchanged town geometry. A small instanced batch draws lamp pools and another draws headlight pools. Day-clear uses the original material and lighting. Changing conditions swaps the material and lighting state at runtime without rebaking or rebuilding neighborhood geometry.

The time and weather selections are independent. Auto chooses each value reproducibly from the traffic seed using a separate presentation randomizer. The same traffic seed gives the same automatic conditions, including for a daily challenge. Manual choices apply immediately from Pause → Time & weather, can be combined with Auto, and carry across every board. The game pauses traffic while previewing a change and preserves scores, car positions, reservations and timing.

## Interface in 1.22

The title uses original geometric lettering over the selected scene. The dark asphalt readout, light enamel menu surface and yellow primary action share the palette in the [UI overhaul plan](SOL_UI_OVERHAUL_PLAN.md). Menus sit along the bottom with left-aligned headings and plain rows. Pause keeps the camera and world state in place. The ordinary driving HUD occupies a small upper-left readout and a separate pause symbol. Warnings stay near their queues or appear in a short lower-edge message. Special shifts prioritize time, completion and resource status. The camera uses stable compact margins throughout a run. The yellow action and check marks distinguish active controls and selections.

Version 1.22.1 keeps the menu overlay at a shared height for each viewport. The tab strip, title baseline and footer remain anchored during navigation. The chapter arrows occupy the header and each level row contains its current record. A small grab handle follows a downward drag with the sheet, while the scrim fades as the town reappears. With reduced motion the dismissal is immediate on release.

## Neighborhood scale and density in 1.23

The skyline has larger towers with a connected podium, and Garden Bend has a 7.2 × 8.0 stadium footprint with a 4.0 × 6.18 pitch, secondary training goal, spectator stands and an entrance court. Park Avenue uses different house widths, roof forms, garage sides and rear gardens. Doors and garage openings follow the car proportions. Seated and standing figures, occupied parking bays and striped shop canopies provide subtle signs of activity.

The authored centers of the 21 road boards are surrounded by additional street-facing plots and rear rows that continue beyond the portrait crop. Each board chooses its local use, from masonry shops and housing to logistics, farming, park planting and woodland. Buildings claim sites before incidental trees. Every proposed parcel checks road and terrain clearance, existing reservations and camera sightlines. The low courtyard option occupies narrow spaces below traffic sightlines. The canonical reference frame and fixed union of portrait views keep the composition deterministic across devices. Canal Steps has continuous banks and a deeper lock village, Pine Pass has a graduated woodland edge, and Beacon Field has an extended maintenance campus.

The visual pass uses the existing static batches and weather materials. No new scenery light sources or per-frame updates are needed. [Design and implementation evidence](SOL_NEIGHBORHOOD_SCALE_PLAN.md) · [Rendered pilots](review/environment/expanded-neighborhoods.png).
