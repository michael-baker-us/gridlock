# Seasonal flights and small games · Gridlock 1.49

[Watch 18 seconds of gameplay](review/life/streets.mp4) · [Play World Tour](https://michael-baker-us.github.io/gridlock/?v=1.49.0)

Try **Day** and **Clear** at San Francisco (stop 11). Watch the bay for a line of pelicans. In Cape Town (04) follow a pass across the small pitch below Table Mountain. At Adelaide (38) the bowler runs in, the ball bounces, the batter cuts it to a fielder and the throw comes back. Garden Bend in Bonus has a larger football pitch. Amsterdam (57) has turning sails and the Vienna (70) wheel carries level cabins around the rim.

The preview shows recordings with selected dates, weather and start times so several events can be compared together. Each panel shows a separate drive. There is no date override in the game menu.

## Where and when to look

The old three-bird pass ran every 16 seconds at all 100 stops. Now 82 stops have no bird pass. Thirteen have local flights and five have seasonal visitors. Eligible flights start at different times by seed, with 34–49 seconds between starts. Rain, fog, snow and night keep the sky clear. Raptors use daytime only. Games need dry conditions and daylight while the venue is open. Reduce motion removes flyovers and holds fields and moving landmarks still.

| Stop | Seasonal visitors | In-game passage | Basis |
| --- | --- | --- | --- |
| Vancouver (60) | Snow geese in a V | Northwest March 15–April 15, southeast October 15–December 15 | [City of Richmond](https://www.richmond.ca/parks-recreation/parks/aboutrnp/urbanwildlife.htm) and [Destination Vancouver](https://www.destinationvancouver.com/inspirations/bird-watching) describe the Fraser–Skagit flock and peak viewing periods. |
| Chicago (05) | Sandhill cranes in a staggered line | Northwest in March, southeast October 15–December 15 | [Will County Forest Preserve](https://www.reconnectwithnature.org/headlines/news/spring-migration-these-birds-coming-back) and [Indiana DNR](https://www.in.gov/dnr/fish-and-wildlife/properties/jasper-pulaski-fwa/sandhill-cranes/) describe regional passage. |
| Auckland (18) | Bar-tailed godwits in a loose group | Northwest in March, south-southwest September 20–October 31 | [New Zealand Department of Conservation](https://www.doc.govt.nz/nature/native-animals/birds/birds-a-z/mirandas-migratory-birds/) describes the departure toward the Yellow Sea and spring arrival from the Arctic. |
| Gibraltar (45) | Soaring raptors | Northeast March–April, southwest September–October | The [Gibraltar Nature Reserve management plan](https://www.gibraltar.gov.gi/new/sites/default/files/HMGoG_Documents/2016-GNR_Management_Plan_FINALv2.pdf) describes the Strait crossing and wind-dependent routes. |
| Panama City (59) | Hawks rising in a thermal | East-southeast October 1–November 18 | [Audubon Panamá](https://audubonpanama.org/aves-de-panama/aves-migratorias.html) monitors southbound raptors above Cerro Ancón during this period. |

The dates and headings are simplified choices for the game. They model seasonal patterns. They cannot predict which birds are overhead today. The game uses the selected city's offset from an existing Live weather sample when available. Otherwise it uses that city's standard time to choose the calendar date, which can shift a boundary by an hour during daylight saving. The travel direction follows north on the road grid, rotated with the camera. No new request, account, device location or network permission is needed.

Other flights are local scenery. Gulls weave over Atlantic Road, Dunedin, Port Campbell, Sydney, Niagara Falls and Reykjavík. Pelicans alternate strokes and gliding at San Francisco and Los Angeles. A lone eagle banks over Banff, the Grand Canyon, Sani Pass, Kruger and Milford Road. Resident flights make no migration claim.

## Implementation and checks

[Bird flights](../scripts/streetscapes/bird_flights.gd) projects paths onto the existing district frame. The route selection favors paths away from intersections. The flock travels in from outside the frame. [Field play](../scripts/streetscapes/field_play.gd) uses the registered stadium footprint and deck height. [Street life](../scripts/streetscapes/city_life.gd) updates all of these parts at 20 Hz in the same instance batch as pedestrians on Tour streets. Garden Bend adds one batch. The match clock, orbital motion and wings use simulation time. Pausing, changing the time of day or replaying the same drive does not create any new traffic events.

The [city life test](../tests/city_life_test.gd) covers seasonal direction, local midnight, weather, quiet periods, offscreen travel, deterministic poses, field limits and the instance budget. See [release checks](ROADMAP.md) and [phone acceptance](DEVICE_TEST.md).
