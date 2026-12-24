# World Tour scenery review

See the [build 61 review of all 100 streets](TOUR_STREETS.md) for in-game renders, the two principal scenes in each district, local arrivals and before-and-after comparisons. The original review follows.

This gallery documents version 1.25. See the [expanded networks and district gallery](WORLD_TOUR_REVIEW.md) for version 1.29.

The earlier boards often shared a skyline, park plots or a small model bridge. Hiding the level name made Rotterdam and Mumbai especially difficult to tell apart. The revised boards reserve a prominent site first, then build the local street walls and landscapes around it. The mountains, wildlife and human figures use the same block and faceted forms as the rest of Gridlock.

These are **compressed portraits**. For example, the Eiffel Tower and the Arc de Triomphe share the Paris board, and the Rio board brings Corcovado closer to Copacabana. The roads still use their original gameplay layouts. The images below come from the game camera at 390 × 844 with the HUD hidden.

## First stops and street patterns

![First twelve destinations](review/world/landmarks-01.png)

* Barcelona has the Sagrada Família and chamfered courtyards. Rio has Christ the Redeemer above a wooded hill, promenade palms and wave paving. Tokyo has the red and white Tokyo Tower and a Hachikō statue by the scramble.
* Cape Town pairs Table Mountain and a cable car with the stadium. Chicago has Marina City's circular balconies. Melbourne has the green dome and row of clocks at Flinders Street.
* Dunedin has St Paul's Cathedral. Buenos Aires has the Obelisco. Lisbon has the yellow Bica funicular between stepped houses.
* Marrakesh has the Koutoubia minaret and enclosed rooftop courtyards. San Francisco has Coit Tower and flower terraces. Paris has the Eiffel Tower, a detailed arch and slate roofs.

## Waterfronts and high ground

![Waterfronts and high ground](review/world/landmarks-02.png)

* Seattle, Auckland and Toronto each have a different tower profile. The Space Needle has its tripod and broad saucer, Sky Tower has stacked viewing levels and the CN Tower has a tapered shaft and striped mast.
* Rotterdam has the angled Erasmusbrug pylon. Dubai has the arched Atlantis hotel on a breakwater. Mumbai has the Gateway of India. The Atlantic Road has red fishing huts and rocky skerries.
* La Paz has Illimani rising behind brick terraces. Chongqing shows a train passing through Liziba Station. Brusio has a red train on a rising loop inspired by the [Bernina viaduct](https://www.myswitzerland.com/en-us/experiences/brusio-circular-viaduct/).
* Sani Pass has [stone rondavels](https://commons.wikimedia.org/wiki/File:Sani_Pass_-_panoramio.jpg). Nikkō pairs Kegon Falls with [autumn foliage](https://www.japan-guide.com/e/e3817.html). Monte Carlo has a twin-towered casino façade.

## Transit streets and open roads

![Transit streets and open roads](review/world/landmarks-03.png)

* Toronto's tower sits beyond the streetcar avenue. Dakar has the [African Renaissance Monument](https://www.culture.gouv.sn/index.php/le-monument-de-la-renaissance-africaine/). Bogotá has the hilltop sanctuary of Monserrate.
* Hong Kong has the Bank of China Tower's diagonal braces. Addis Ababa has the [Lion of Judah](https://visitethiopia.travel/addis-ababa/the-lion-of-judah-statue/). Mae Klong has the tiered roof of [Wat Ban Laem](https://www.thailandtourismdirectory.go.th/en/attraction/97689).
* Port Campbell has layered limestone stacks, surf and a lookout walk. Nazca has a hummingbird geoglyph and pale tracings across the desert. A darker etched edge keeps the [hummingbird visible in snow](review/world/nazca-snow.png). Banff has snow-capped peaks, turquoise water and dark pines.
* Kruger has elephants beneath a thorn tree and grassland. Milford Road has a waterfall against dark cliffs. Guanajuato has a gold basilica and a red dome.

## City rush and engineering feats

![City rush and engineering feats](review/world/landmarks-04.png)

* New York has One Times Square and its rooftop ball. Adelaide has the Oval scoreboard. Cairo has the latticework of Cairo Tower against warm masonry.
* Lagos has [yellow and black danfo minibuses](https://www.redbull.com/ng-en/events/red-bull-danfo-rally/red-bull-danfo-rally-what-is-a-danfo). Singapore has Jewel's glazed dome and Rain Vortex. São Paulo has the curved horizontal bands of the Copan building.
* Harderwijk has the [De Hoop windmill](https://herderewich.nl/monument/molen-de-hoop/). London adds the White Tower and blue details to Tower Bridge. Gibraltar has a steep limestone ridge overlooking the runway.
* Springfield has a [Route 66 motor court](https://www.springfieldmo.org/blog/post/top-route-66-photo-spots-in-springfield-mo-you-cant-miss/). Kuala Lumpur has the Petronas Towers and skybridge. Swindon has a steam locomotive at the [railway works](https://www.steam-museum.org.uk/visit/about-us/steam-and-the-history-of-swindon-works/).

## What to check next

The [landmark test](../tests/world_tour_art_test.gd) checks that each location reserves its own unique model, with the center and top of the site inside the reference frame, sufficient lot width and a clear view of the traffic. The scenery suite checks street clearance and waiting cars across four portrait sizes. The shots show the reference view. Shorter screens may crop the edges and the title can cover part of a tall landmark until play begins.

To test recognition with players, show each board without the captions or title. Ask which place it suggests and what they recognized first. Record confused pairs and test again under rain and night lighting. Separately, ask players to identify the fullest queue. The geometry checks alone cannot measure either judgment.
