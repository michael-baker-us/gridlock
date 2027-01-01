# Playing Gridlock

[Play online](https://michael-baker-us.github.io/gridlock/) · [All 100 stops](WORLD_TOUR_100.md) · [Return to the project](../README.md)

## Play

1. **Pick a city.** Swipe left or right on the title screen. All 100 World Tour stops are open from the start.
2. **Swipe up to start.** Up or down gives both vertical directions green. Left or right gives both horizontal directions green. You can also swipe along the angled roads.
3. **Watch the mint arrows.** With **Continuous Flow** on by default, new cars follow the green through successive intersections until you switch. Cars wait for crossing traffic, backups or closed gates and resume automatically if they still have green.
4. **Reach the car target.** The taxi counter advances as cars clear their last crossing. Swipe up after a clear to continue or after a loss to retry. Tap **Same seed** to replay the same starting traffic. Your choices can change later arrivals.

On desktop, browse cities with **Left** and **Right**, then press **Enter** to play. Drag with the mouse or use **WASD** or the **arrow keys** to direct traffic. **Esc** pauses or goes back. **Tab** selects a menu control and **Enter** activates it.

### Read the street

| What you see | What to do |
| --- | --- |
| A line growing along the curb | Give that queue a green before the line fills. It widens at 15% in World Tour and 50% on Bonus roads. |
| Two white marks moving with the line | The queue is filling faster. Hold green long enough for the group to get through. |
| Three diagonal stripes in the line | The queue has used at least 75% of its time. A full line ends the run when **Queue overload** is on, the default setting. |
| Two amber stripes across an exit | Traffic slows here. On Busy and Rush Hour, serve a backed-up lane to turn the stripes mint and speed up departures. |
| Amber corners around an intersection | A car is stuck in the crossing. Free its exit to get the junction moving again. |

During a drag, an amber underline warns that the next block may fill up. On Tour roads, the short tick on a curb marks 20%. When waiting queues at two different junctions reach it, traffic slows at exits across the district. [See the curb markings in play](QUIET_STREETS.md).

**Gridlock** ends a run only when every intersection is physically blocked and no swipe or automatic movement can free traffic. To play with that loss condition alone, turn off **Settings → Queue overload**. The curb warnings stay visible. Each ruleset keeps separate records.

### Score a better run

- Each car earns **10 points** on final clearance, plus up to 10 for a short wait. Every half-second stopped costs one wait point, including time at closed gates.
- Earn **5 extra points** for a Nonstop trip through two or more crossings. A wait before the first crossing is allowed.
- Keep total stopped time below two seconds per car. Every three consecutive quick trips raise the next quick trip’s multiplier, up to **4×**. A slower trip pays 1× and resets the streak.
- In World Tour, keep a marked emergency vehicle or double-decker bus below five seconds stopped for **75 extra points**. The white stripe beside it shows the time left.

On the results screen, **Base** shows the points for completed trips. **Low wait** and **Nonstop** show the bonuses before multiplication. **Streak** shows the extra points from multipliers. **City** appears for additional city awards. The longest bar marks the biggest contribution.

On regular Tour drives, the mint marker shows how many cars you had cleared at this point in your highest-scoring run. The white mark signals the final rush. After a Tour loss, tap **Watch** to review the last five seconds. Use **Share → Save PNG** to keep a result card. [Scoring and difficulty study](SCORE_AND_DIFFICULTY_REVIEW.md)

### Controls and difficulty

Tap Pause to change **Sound** or open **Settings** for controls, difficulty, haptics and reduced motion. Tap the town outside the sheet or swipe down to resume. Confirm traffic changes with **Restart with changes**. For one direction at a time, choose **Single release**. Each swipe sends one eligible group in that direction through each free crossing.

| Difficulty | Base traffic demand | Time to switch axes in World Tour Continuous Flow |
| --- | ---: | ---: |
| Normal | 1× | Immediate |
| Busy | 1.5× | 0.25 seconds |
| Rush Hour | 2× | 0.55 seconds |

The first green is immediate. During a switch the road arrows disappear and an amber arc in the header shows the time remaining. Swipe early to queue one change or reselect the committed direction to cancel it. Busier modes start with more waiting cars and higher targets. Each difficulty has its own scores. Settings and records save locally.

## World Tour

Open **Tour map** on the title screen or **Tour** in Pause or Results. Tap a cluster to zoom, drag to pan and tap a pin to preview a city. Drag sideways to turn the island and tap the yellow button to select it. **World** zooms out and **List** shows all 17 collections. Gridlock remembers your last Tour stop, even after a detour into Bonus.

Commuter traffic changes direction during a drive. Watch for school stops, deliveries and sudden waves of arrivals. Try timing Chicago’s lifting bridges or the trains at Mae Klong’s railway market. At [Tokyo’s scramble crossing](review/ui/scramble.png), use the other streets while pedestrians cross. Queues keep building during closures, so leave room upstream.

[Explore the 3D map](SOL_WORLD_TOUR_PLAN.md#3d-world-tour-in-1270) · [See all 100 islands](review/tour100/islands.png) · [Title, map and Bonus screens](review/ui/tour-home.png)

### Daily drives and Arcade

- **Tour map → Cards** shows today’s city and the past seven days. Earn Visit for a clear, Local for the city challenge, Gold for beating the points target and Rush for a Rush Hour clear. [Postcards and daily drives](TOUR_1_34.md)
- **Arcade → City Survival** keeps you in your selected city through six waves of rising traffic. Your longest time wins, with points breaking ties.
- **Arcade → Network trials** offers [12 routes and goals](WORLD_TOUR_ROADMAP.md), including Coastal Ring, Twin Circles, [Sky braid and Market hairpin](WORLD_TOUR_141.md).
- **Arcade** also includes Endless Tour, eight city missions, a five-city weekly rally and seasonal challenges. Earn three medals per city, collect six regional vehicles and change seasonal colors in **Arcade → Passport**. [Arcade modes and rewards](TOUR_ARCADE_PLAN.md)

### Time and weather

Open **Time & weather** from Run or Settings. Pair Morning, Day, Sunset or Night with Clear, Overcast, Rain, Snow or Fog on any road. Set either option to Auto for variety on new runs. Changes apply immediately without changing the traffic.

Turn on **Live** in World Tour to use the destination’s local clock, sunrise, sunset and current weather. Live follows you between cities and Tour dailies. Choose a preset or switch Live off to go back to manual settings.

Gridlock uses the course coordinates without asking for GPS. [Open-Meteo](https://open-meteo.com/en/docs) provides current model estimates, adapted to Gridlock’s lighting and weather presets under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). If the connection fails, play continues with your saved presets or Auto. Bonus and Specials use those settings throughout.

## Bonus

Open **Bonus** for 21 original roads in six chapters. Twenty have a clear target and Coastal Loop is endless. Clear a target to unlock the next road in its track. Swipe sideways on the title to browse unlocked roads. Your chapter, unlocks and scores carry forward.

Clear Market Corner to unlock **Today's drive**, a date-seeded Normal challenge with separate scores, Nonstop records and stamps. Daily retries use the same seed. Returning restores the paused road, title or results.

Choose **Bonus → Specials** for the boat locks at Canal Steps, railway passing loops at Pine Pass and runway scheduling at Beacon Field. Each shift has its own dispatch rules, difficulty and records. **Return to road** restores your drive.

### Bonus road guide

On Maple Street, opposite lanes travel together. At Station Square, swipe up or down in Continuous Flow to send both turn lanes. If the right exit backs up, switch to horizontal to make room at the second light.

Roundabouts release eligible queues on your swipe. Harbor Drawbridge and Rail Yard reopen automatically after ferries and trains pass. Those approaches have a larger pressure budget, but the queues keep charging while the gates are closed.

| Chapter | Level | Crossings | Surroundings | Normal goal |
| --- | --- | ---: | --- | --- |
| Basics | Market Corner | 1 | Farm village, barn, silo, market stalls and gardens | 12 cars |
| Basics | Park Avenue | 2 | Riverside suburbs, garages, lawns, pools, playgrounds and bridge | 22 cars |
| Basics | Old Town | 3 | Historic clock square, market houses and skewed straight crossroads | 36 cars |
| Basics | Garden Bend | 2 | Football stadium beside one long sweeping parkway | 42 cars |
| Lanes | Maple Street | 1 | Four two-way approaches around a neighborhood grocer | 24 cars |
| Lanes | Station Square | 2 | One-way paired turn lanes, station forecourt and shared eastbound queue | 36 cars |
| Lanes | Garage Rush | 2 | Scheduled garage departure waves | 36 cars |
| Roads | Highway Merge | 3 | Metered ramp and shared receiving lane | 36 cars |
| Roads | Express Exit | 4 | Shared feeder with two destinations | 36 cars |
| Roads | Skyway Exit | 3 | Raised expressway and descending exit | 36 cars |
| Roads | Spiral Terrace | 4 | Two ground-level and two elevated crossings joined by a climbing curve | 50 cars |
| Timing | Bakery District | 3 + roundabout | Autumn shops, rowhouses and a controlled roundabout | 35 cars |
| Timing | Tram Avenue | 4 | Independent tram crossing closures | 42 cars |
| Timing | Terminal Loop | 3 | Curving terminal road with changing directions | 36 cars |
| Pressure | Incident Response | 3 | Timed closure with police and tow trips | 36 cars |
| Pressure | Rail Yard | 4 | Weathered freight depot, salvage yards, workshop and train | 45 cars |
| Pressure | Crescent Circle | 3 | Botanical conservatory and two long swept links leading to a rotary | 55 cars |
| Pressure | Harbor Drawbridge | 2 | Canal, lifting bridge, ferry, cargo crane and harbor shops | 35 cars |
| Finals | Hilltop Circle | 2 | Raised terrace, alpine lodge, curved uphill road and rotary | 50 cars |
| Finals | Downtown | 4 | Glass and stepped skyscrapers, urban plazas and central park | 100 cars |
| Finals | Coastal Loop | 4 | Sandy beach, turquoise sea, palms, umbrellas and seaside streets | Endless |
