# Art direction

Gridlock uses a colorful miniature town with a fixed orthographic camera looking diagonally across the roads at a 40-degree yaw and 50-degree elevation. The broad visual influence of Crossy Road informs the angled, block-built streetscape. Gridlock has original neighborhood geometry, vehicles, icons, roads and traffic interaction. The camera fits each level's actual approach and crossing bounds, leaving room for portrait safe areas, score and gesture prompts.

Road asphalt and sidewalks extend to the world boundary, beyond both sides of the portrait camera. Painted stop lines and space marks identify the controlled portions. Cleared cars continue along scenic exit paths and retire outside the visible area. The fixed camera fits the playable approaches and the controlled Bakery District roundabout.

Each neighborhood has its own landscape palette and mix of original block-built structures:

| Neighborhood | Visual identity |
| --- | --- |
| Market Corner | Warm summer village, terracotta cottages, striped market stalls, fenced gardens, flowers and pines |
| Park Avenue | Green wooded parks, lower flowing river, reeds and a stone bridge over a continuous active road |
| Bakery District | Warm autumn colors, shops and rowhouses, market square and a landscaped controlled roundabout with a fountain island |
| Downtown | Cooler civic greens, glass-fronted offices, balconied apartments, paved plazas, parking courts and a central park |

The roundabout’s landscape and fountain remain the visual centerpiece. Three short spaces and a stop line identify each approach; cars visibly turn along the modeled circle after a matching directional swipe. The circle shares the same reservations, queue alerts and release pulses as the regular intersections. Low railings on the Park Avenue bridge sit outside the roadway. A seeded decoration pass keeps building footprints away from the extended street geometry and places compact street furniture along the verges. Decoration geometry is limited to the union of supported portrait views with a margin for roofs and shadows; the asphalt, terrain and water continue across the world. Soft contact shadows, sunlight and bright vehicle colors provide depth. Static scenery is baked into the release package, with combined vertex-colored geometry and a shadow batch. Cars and vans share combined solid mesh variants and one instanced shadow batch, and their nodes are pooled. Nunito Bold and Black provide rounded readable typography under the bundled SIL Open Font License.

| Event | Feedback |
| --- | --- |
| Available | Painted travel arrows on roads and cream brackets around eligible cars, amber brackets for spillback risk |
| Preview | All ready groups heading in the swiped direction highlight together |
| Release | Each affected crossing briefly pulses with a ring, and a shared sound and haptic cue acknowledge the swipe |
| Multiple crossings | A contextual first-time hint and a brief count confirm how many crossings advance together |
| Congestion | Filled amber curb marks and boundary arrival cue while the queue is full |
| Physical blockage | Amber corner markers around the occupied intersection, blocked intersection count and a directional clearing hint when available |
| Gridlock | Frozen board, all blocked intersections outlined red, explicit all-intersections loss message and swipe-up retry |
| Complete | Frozen board, clear result and swipe-up action |

Bundled synthesized audio and optional vibration reinforce movement and warnings. Reduced motion keeps the direction and warning cues while removing vehicle tilt and expanding rings. The level picker sits in the pause menu, leaving the play area free for one-thumb swipes.
