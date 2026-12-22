# Art direction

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

The authored landmarks reserve world-space lots before smaller scenery is distributed. Skyscrapers occupy the rear quadrant of Downtown, keeping active traffic legible. The stadium, coastal scenery and other landmarks fit the actual road geometry. The roundabouts have landscaped islands and fountains. The drawbridge leaves and striped crossing arms animate from the deterministic gate state, with a ferry or train passing while the roads are closed. The hilltop terrace and swept roadway mesh match actual vehicle elevation. Queue spaces and a stop line identify each approach; cars visibly join the same counterclockwise rotary lane after a matching directional swipe. A small one-way arrow is painted on the carriageway. The circle shares the same reservations, queue alerts and release pulses as the regular intersections. Low railings on the Park Avenue bridge sit outside the roadway. A seeded decoration pass keeps building footprints away from the extended street geometry and places compact street furniture along the verges. Decoration geometry is limited to the union of supported portrait views with a margin for roofs and shadows; the asphalt, terrain and water continue across the world. Soft contact shadows, sunlight and bright vehicle colors provide depth. Static scenery is baked into the release package, with combined vertex-colored geometry and a shadow batch. Cars and vans share combined solid mesh variants and one instanced shadow batch, and their nodes are pooled. Nunito Bold and Black provide rounded readable typography under the bundled SIL Open Font License.

| Event | Feedback |
| --- | --- |
| Available | Painted travel arrows on roads and cream brackets around eligible cars, amber brackets for spillback risk |
| Preview | All ready groups heading in the swiped direction highlight together |
| Release | Each affected crossing briefly pulses with a ring, and a shared sound and haptic cue acknowledge the swipe |
| Multiple crossings | A contextual first-time hint and a brief count confirm how many crossings advance together |
| Congestion | Amber occupancy marks beside full queues and vehicles approaching from offscreen |
| Continuous flow | Mint curb markers on both green directions and a persistent Up/Down or Left/Right phase in the scoreboard |
| Queue pressure | A growing curb bar with a visible end mark, a directional warning at halfway and a red final quarter |
| Queue overload | Frozen board with one full bar, the saving direction and swipe-up retry |
| Timed closure | Physical barrier, moving bridge or train, WAIT/CLOSED marker and automatic reopening time |
| Physical blockage | Amber corner markers around the occupied intersection, blocked intersection count and a directional clearing hint when available |
| Gridlock | Frozen board, all blocked intersections outlined red, explicit all-intersections loss message and swipe-up retry |
| Complete | Frozen board, clear result and swipe-up action |

Bundled synthesized audio and optional vibration reinforce movement and warnings. Reduced motion keeps the direction and warning cues while removing vehicle tilt and expanding rings. The level picker sits in the pause menu, leaving the play area free for one-thumb swipes.


## Time of day and weather

Every neighborhood uses the same runtime atmosphere system. Morning has warmer low-angle lighting and cool fill. Day uses the original bright palette. Sunset brings amber light and early illuminated lamps. Night uses cooler light, warm glowing windows and lamp pools, plus illuminated headlights and rear lights. Road markings and vehicle colors retain visibility.

Clear uses the selected sunlight. Overcast softens light and desaturates the scene. Rain draws moving streaks over dark, irregularly wet asphalt. Snow covers upward-facing land, roofs, trees and other scenery with snow while water, road paint and cleared roads remain visible. Fog adds slowly drifting translucent mist with bounded opacity. Reduced motion freezes the animated weather layer. The overlay sits under the game HUD and uses a single canvas shader.

The existing baked vertex-colored meshes carry surface classifications in their UV channel. A shared runtime material uses these classifications to distinguish asphalt, road paint, water, windows and lights. Lamp positions are baked alongside the unchanged town geometry. A small instanced batch draws lamp pools and another draws headlight pools. Day-clear uses the original material and lighting. Changing conditions swaps the material and lighting state at runtime without rebaking or rebuilding neighborhood geometry.

The time and weather selections are independent. Auto chooses each value reproducibly from the traffic seed using a separate presentation randomizer. The same traffic seed gives the same automatic conditions, including for a daily challenge. Manual choices apply immediately from Pause → Time & weather, can be combined with Auto, and carry across every board. The game pauses traffic while previewing a change and preserves scores, car positions, reservations and timing.
