# iPhone device acceptance

On build 66, drive Las Vegas on Rush Hour in Continuous Flow. With Queue Overload off, hold the vertical green for 35 seconds and follow the lead cars past the last crossing. They should keep moving through the amber stripes. Repeat with both loss settings, alternating up and right every two seconds. Try Single Release with Queue Overload off and rotate through all four directions. Watch for opposing queues locking both ends of the Strip. Check long vans and two-way traffic, then watch a van leave the Paris circle. Confirm that the slower exit speed is legible on a phone.

Try San Francisco, Banff, Cape Town and Adelaide with Day and Clear. Watch the sky, then follow a busy queue. Check whether the wings or ball look like traffic cues. Try the mill and wheel from the title dock, pause during a turn, and verify a quiet sky and static landmarks with Reduce motion. Repeat the Golden Gate run with fog. [Seasonal and local activity](CITY_LIFE.md) lists the dates and sites.

Check the [score display](SCORE_HUD.md) in Safari and the native app. Drive through the change from 999 to 1,000 points in daylight and rain at night. Ask the driver to identify trips remaining, points, multiplier and the next green without coaching. Try it again with Reduce motion enabled. Check the camera cutout, glare, the size of the progress marks and the pause target. On results, ask which category earned the most points and how many cars cleared.

Inspect the curved flower beds in San Francisco and try the same road in night rain. Check if any railing light looks like a car, if the dark water hides a vehicle, or if a planter covers a stop line. Compare Sydney’s quay, Barcelona’s gardens and Tokyo’s scramble in strong daylight. Then follow one car down Lombard Street and across the water. Switch axes to queue traffic on the deck and confirm that the towers leave the exit readable. Try the Sydney merge, Times Square crowd and a pickup near the Rio beach. Check the outer incoming road at stops 16, 55 and 66, including in a tall Safari viewport. Switch to reduced motion and confirm that the active crossings and boarding delay are still understandable.

Open `build/release-1.50.0/ios/Gridlock.xcodeproj` in Xcode, select your development team and a connected and trusted iPhone, and use the Release configuration. The generated iPhone app is unsigned and requires signing before installation.

| Exercise | Expected result |
| --- | --- |
| Drive stops 11, 37, 55 and 58 in sun, rain and darkness | Check that the Golden Gate landings, Broadway plazas, Sydney waterfront and Rialto read clearly without obscuring vehicles. |
| Retry the same traffic at stops 5, 29, 41 and 84 | Listen for comments about incoming groups. Record whether the driver can anticipate the next cross street without a label. |
| From Barcelona, swipe right to Niagara Falls and again to Bali | Check the wrap, start one stop with an upward swipe, then return to the title. |
| From Barcelona, tap Tour map → List → Transit → Wonders | Rome, Agra and Petra are individually selectable. Compare dense European map pins against the list on a small screen. |
| Watch the outer waterfront approach in Venice, Zanzibar, Cartagena and Tahiti | The full van enters from beyond the edge and the asphalt continues under it. Check both screen heights and the home indicator. |
| Upgrade a profile with a complete region and a saved daily | The regional vehicle, previously earned stamps and daily seed survive reload. The passport has 100 available stamps. |
| Browse three cities and start with one upward swipe | Each demo stops cleanly. The opening cars, points and light match a fresh start. Repeat with Reduced motion. |
| Play City Survival through a tier change, suspend and resume | The timer and traffic pause together. Check heat and frame intervals on a busy, rainy night. |
| Hold green through Paris, Cape Town and Twin Circles during a backup | Inspect each exit for gaps at the curb and under the wheels. A van should clear the ring before waiting at the stripes. Switch axes and check the next group enters only after the last rear bumper clears. |
| Try the Coastal Ring flyover and Twin Circles with either thumb | The lower traffic stays readable. Each rotary advances its own counter. Check visibility near the notch. |
| Follow the best-drive marker and try a weekly rally retry | Players can explain the marker, see the total after a chain and identify the next city. |
| Open Arcade, finish Barcelona in Endless, pause and return | The new city slides in with score and streak intact. The original road resumes unchanged. Repeat with Reduced motion. |
| Lose a mission in Safari, play Watch, then Share → Save PNG | Replay can be dismissed with a tap. Check the image in Downloads for legibility and a clean crop. On native iOS verify access to the exported file in Documents. |
| Compare warning, surge and priority cues on a small phone | Check that the road stays free of event text and that a widening curb, three diagonal hatches and a short priority stripe remain distinguishable. Check heat, frame rate and touch latency during repeated tours. |
| Enable Live from Barcelona, browse quickly to Tokyo and start immediately | Both clock and scene match the selected destination. Check again in Safari and native iOS. No GPS prompt appears. |
| Disable Queue overload and restart, then reopen the game | The switch stays off. A full curb bar stays playable. A real gridlock still ends the drive. Re-enable and restart to verify the ordinary loss. |
| Switch Live off and on with the weather service unreachable | Your previous settings return. Starting and pausing still work, and no late reply replaces a manual choice. |
| Start a Tour daily from Pause, leave it and try a Special | Each real stop uses its own weather. Fictional settings do not replace the Tour preference. |
| Play Busy and Rush Hour and reverse during amber | The committed axis goes green first. A single queued change follows. Repeating the committed axis cancels that change. |
| Pause Tokyo while pedestrians are crossing, open Tour → Cards and play today’s city, background the app, then return | The original camera, vehicles, pressure, score, signal and crossing phase remain frozen until Resume. Repeat from title and results. |
| Earn Local and Gold, switch control modes, relaunch and skip one calendar day | Visit and Local persist, Gold follows the mode, missed days do not remove earlier stamps. |
| Test with the ringer silent, then toggle Sound in Safari and native | Record mute, resumption after interruptions and visual cues for saved queues and broken streaks. |
| Change time of day and weather on a busy level | Preview updates immediately. Resume preserves the exact queue and light state. Paint, headlights and pressure warnings remain readable in night rain and snow. |
| Cold launch in airplane mode | Opening traffic and swipe hint appear. |
| Swipe in each direction from either comfortable thumb position | All eligible groups in the corresponding direction release, with road arrows on the accepted heading in Single Release. |
| Swipe right on Park Avenue, or send a linked group at both stops in Downtown | Multiple crossing releases with one gesture. |
| On Downtown with default Continuous Flow, swipe up or down once | Both northbound and southbound streets show green markers and release their traffic. Later cars in both directions continue through available downstream crossings. |
| Swipe left or right during the previous phase | Both horizontal directions turn green. Previously committed traffic clears before conflicting traffic enters. |
| Swipe up once on Old Town in Continuous Flow | Watch the same cars pass all three open crossings. Later arrivals follow without stopping for the car in front to finish crossing. |
| Swipe once on Park Avenue when both rightbound queues are ready | Cars start through both crossings and the header updates as they clear. No switch bars or rings obscure the stop lines. |
| Complete Park Avenue, then tap Same seed | The same layout and opening traffic appear with a new countdown and previous nonstop record. |
| Open Settings, stage another mode and cancel | Returning to play resumes the same queues. Confirming changes starts a fresh board. |
| Play Today's drive twice, then return to the town | Daily traffic repeats and ordinary progression remains intact. |
| Reload after switching control mode | Continuous Flow stays selected and its best scores remain independent of the single-release mode. |
| Swipe right or down on Bakery District | Traffic reaches the roundabout approach, then enters on the matching swipe when the circle is free. Both routes clear safely. |
| Hold a second finger, tap, or cancel a short swipe | No accidental additional release. |
| Swipe left, right, then up while the city is sliding | Each sideways swipe changes one stop. The title stays fixed. Up starts the selected city with its camera centered. The next horizontal swipe directs traffic. |
| Try a short horizontal drag, then browse with Reduced motion on | The short drag returns to the original city. Reduced motion switches immediately on release. |
| Leave the title untouched, then tap Swipe up to play | The title waits. Tapping sends the same single upward command as swiping up. The curb widens and gains three stripes before Queue Overload and the failed road remains highlighted. |
| Serve the highlighted queue before the curb bar fills | The swipe releases the indicated queue and clears its bar. Unserved queues retain their progress. |
| Compare sunny Barcelona, rainy Tokyo at night and the Sky braid ramps in native and Safari | Watch for clipped white roofs, flicker, hard-to-see bars and any frame hitch at the first turn or retry. Log temperature and battery over 15 minutes. |
| Try Busy and Rush Hour without a tutorial | Ask what the double queue ticks mean and whether switching or holding a green helped. Check the same sequence with Reduced Motion. |
| Watch a waiting queue at an occupied crossing or a closed gate | Single-release pressure holds while the crossing is occupied. In Continuous Flow, the opposing red queue builds pressure while the selected green direction is moving. Physical spillback pauses pressure at ordinary occupied crossings. Draining and closed gates charge stopped traffic in both modes and can cause Queue Overload. Pausing freezes the gate and bars. |
| Cause spillback into one Downtown junction | Amber corner markers appear around the blockage. A clearing swipe drains the downstream block. |
| Cause all Downtown intersections to block and settle | All four intersections are marked red, the result explains that no swipe can clear traffic, and the board freezes. |
| Wait at Harbor Drawbridge and Rail Yard | Crossing arms and moving scenery show the temporary closure, queues build safely, closure time pauses in background and the road reopens automatically. |
| Swipe through Hilltop Circle | Vehicles climb the curved ramp, meet the elevated street and circulate counterclockwise around the rotary from both entrances. |
| Swipe up after loss or completion | Retry the current layout or enter the next level. |
| Pause, background and resume | No elapsed simulation time or stale touch. |
| Open the new-neighborhood row in pause | Old Town is immediately playable; clearing it unlocks Garden Bend, then Crescent Circle. Original progression remains independent. |
| Review Downtown, Coastal Loop and Garden Bend in portrait | High-rises, beach and stadium are visible while every playable approach stays readable. |
| Swipe through the long links | Vehicles, markings and queue indicators follow the curves, and skewed junctions accept the same global directions. |
| Reload after unlocking levels and changing settings | Per-level records, both unlock tracks and preferences persist. |
| Open Pause, tap Sound, then reload | Sound stops immediately, the saved Sound off label remains after reload and the next tap re-enables sound. Arrow and queue cues remain readable. |
| Select Busy or Rush Hour in pause, then reload | The current board restarts with fuller queues and a larger finite target, the chosen difficulty persists and the best score corresponds to that mode. |
| Disable haptics and motion | Arrow and queue cues remain readable. |

For the GitHub Pages build on iPhone Safari, turn off device Silent Mode and check that the first swipe produces an audible traffic cue. Mute using Pause → Sound, resume, swipe, reload, unmute and swipe again. Switch apps or lock the screen, return to Safari, resume the game and verify that subsequent swipes produce cues. Repeat with Silent Mode on to confirm the device's own mute behavior.

Test at least 50 strokes from each grip on compact and large iPhones, including projected-axis swipes. Measure first feedback, retry motion and cold launch using high-frame-rate video. Run a 900-second stress session with `-- --stress-seconds=900` in the Xcode Run arguments on the oldest supported phone, and record frame timing, temperature and energy. The proposed targets are 95% correct gestures, p95 response within 50 ms, cold launch within two seconds, retry within 250 ms and 95% of frames under 18 ms. These are physical-device targets and remain unmeasured until a signed build runs on hardware.

## Local release status

Build 51 compiles unsigned for a generic iPhone. Device acceptance remains open. Compare cold and warm launch through first playable input. In Safari record transferred bytes and time to the first responsive frame. Record peak and settled memory after browsing ten cities, entering and leaving the map ten times, and returning from a daily with a road held in memory.

For each hardware session, record the phone model and OS, grip and stroke counts, correct intended directional releases, double releases, grip changes, p95 first touch response and retry motion, cold launch time, 15-minute frame intervals, temperature/energy observations, airplane-mode lifecycle outcomes and any version-specific regressions. Record permission and signing errors separately from observed gameplay findings.

Switch repeatedly between the Run, Tour, Bonus and Settings tabs, including Time & weather. The top edge and primary footer should stay fixed. Tap an unlocked level to select it directly. Tap outside the sheet or hold and swipe down on the sheet, then confirm that traffic resumes on the next simulation tick with the same phase and queue. Cancel a short drag, add a second finger, and try a downward pull followed by a reverse drag on a frozen result. None should submit a traffic command. Check the same actions on a small iPhone in Safari.

## World Tour congestion · 1.36

On a small iPhone, play Chicago and a divided street such as Auckland in Rush Hour. Ask the player which queue they would serve at the first warning, what the paired amber stripes mean and whether a partial blockage seems recoverable. Record the time from warning to swipe, the number of blocked junctions, the final cause and whether they can explain it before viewing Results. Repeat with reduced motion, both controls and a saved traffic seed. Check that the timer still advances during a bridge lift and freezes on pause.


## Quiet streets · Build 57

Use [the paired scenes](QUIET_STREETS.md) as references. With sound off, check Barcelona, rainy Tokyo at night and a short rotary approach. Cover the lower edge with either thumb. Record the first queue the player identifies, whether they recognize accelerated pressure and whether they notice a critical queue at a closed gate. Repeat with Reduced Motion. Compare the axis in the header to the road arrows through an amber interval. Watch for overlaps at larger score totals and on divided or raised streets.

## District lighting · Build 58

- At normal screen brightness in daylight, compare the Rio beach to the white crosswalk paint and the adjacent sidewalk. Check that foam and sand remain distinct on both native and Safari.
- Set Tokyo to Night and Rain. Look for street glare hiding the priority stripe or a fast filling curb. Pause, toggle Reduced Motion and restart. The light patterns should stay attached to their streets.
- Compare Barcelona, Banff and a raised road while switching conditions. Watch for visible dark rectangles under bridges, shimmering rooflines and gutters crossing junctions. Log frame pacing and device temperature on the oldest available iPhone.
