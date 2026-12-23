class_name WorldTour
extends RefCounted
## Stable World Tour catalog. Each road uses the board directions N/E/W/S.
## Location is approximate longitude and latitude in degrees, for the map only.
## T transfers into an existing receiver. H is the staged hook turn.

const FIRST := 21
const COUNT := 48
const SETS := ["First stops", "Street patterns", "Waterfronts", "High ground", "Transit streets", "Open roads", "City rush", "Engineering feats"]
const BOARDS := [
	# 21 · Barcelona
	{
		"name": "Barcelona", "district": "Eixample", "country": "Spain",
		"location": Vector2(2.18, 41.39),
		"goal": 32, "left": false, "kind": "city", "feature": "eixample", "rate": 4.6,
		"points": [[-3.7, 0, 3.8], [-3.7, 0, -3.8], [3.7, 0, -3.8], [3.7, 0, 3.8]],
		"roads": [["N", [0, 1], false], ["E", [0, 3], false], ["E", [1, 2], false], ["S", [2, 3], false]],
		"gates": [], "waves": [1, 2], "circle": -1, "water": null,
		"lesson": "Catch two successive greens on both eastbound streets.",
	},
	# 22 · Rio de Janeiro
	{
		"name": "Rio de Janeiro", "district": "Copacabana", "country": "Brazil",
		"location": Vector2(-43.21, -22.91),
		"goal": 36, "left": false, "kind": "coast", "feature": "rio", "rate": 6.4,
		"points": [[-4.6, 0, 0], [4.6, 0, 0]],
		"roads": [["E", [0, 1], true], ["W", [1, 0], true], ["T", [0, "E", 0, 1], false], ["T", [1, "W", 1, 1], false]],
		"gates": [], "waves": [], "circle": -1, "water": -9,
		"lesson": "Empty both receiving lanes before feeding another group.",
	},
	# 23 · Tokyo
	{
		"name": "Tokyo", "district": "Shibuya", "country": "Japan",
		"location": Vector2(139.75, 35.69),
		"goal": 36, "left": true, "kind": "city", "feature": "shibuya", "rate": 7,
		"points": [[0, 0, 4.6], [0, 0, -4.6]],
		"roads": [["N", [0, 1], true], ["S", [1, 0], true], ["E", [0], false], ["E", [1], true], ["W", [1], true]],
		"gates": [[1, 480, 180, "walk"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Watch people gather and empty the far crossing early.",
	},
	# 24 · Cape Town
	{
		"name": "Cape Town", "district": "Green Point", "country": "South Africa",
		"location": Vector2(18.43, -33.92),
		"goal": 40, "left": true, "kind": "park", "feature": "stadium", "rate": 5.3,
		"points": [[0, 0, 5.2], [0, 2.4, -5.2]],
		"roads": [["N", [0, 1], false], ["E", [0], false], ["W", [1], false]],
		"gates": [], "waves": [2], "circle": 1, "water": null,
		"lesson": "Leave space for the stadium departure wave.",
	},
	# 25 · Chicago
	{
		"name": "Chicago", "district": "Main Branch", "country": "United States",
		"location": Vector2(-87.64, 41.85),
		"goal": 44, "left": false, "kind": "city", "feature": "river", "rate": 5.1,
		"points": [[-4, 0, 4], [-4, 0, -4], [4, 0, -4], [4, 0, 4]],
		"roads": [["N", [0, 1], false], ["E", [0, 3], false], ["S", [2, 3], false]],
		"gates": [[1, 480, 240, "bridge"], [2, 999999, 240, "bridge"]], "waves": [], "circle": -1, "water": -4,
		"lesson": "Clear the far landing before the fleet reaches lift two.",
	},
	# 26 · Melbourne
	{
		"name": "Melbourne", "district": "Central city", "country": "Australia",
		"location": Vector2(144.97, -37.82),
		"goal": 36, "left": true, "kind": "city", "feature": "tram", "rate": 8.0,
		"points": [[0, 0, 0], [-2.55, 0, -2.3], [9.3, 0, 0]],
		"roads": [["E", [0, 2], true], ["W", [2, 0], true], ["N", [0], true], ["N", [2], false], ["H", [0, 1], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"special": "hook",
		"lesson": "Enter the left-side pocket on vertical, finish the right turn on horizontal.",
	},
	# 27 · Dunedin
	{
		"name": "Dunedin", "district": "The Octagon", "country": "New Zealand",
		"location": Vector2(170.49, -45.89),
		"goal": 26, "left": true, "kind": "shops", "feature": "octagon", "rate": 6.3,
		"points": [[-3.8, 0, 4.4], [-3.8, 0, -4.4], [3.8, 0, -4.4], [3.8, 0, 4.4]],
		"roads": [["N", [0, 1], false], ["S", [2, 3], false], ["E", [0, 3], false], ["W", [2, 1], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Send the short chord first. Catch the longer rim group where both arrive at B.",
	},
	# 28 · Buenos Aires
	{
		"name": "Buenos Aires", "district": "9 de Julio", "country": "Argentina",
		"location": Vector2(-58.43, -34.61),
		"goal": 34, "left": false, "kind": "city", "feature": "obelisk", "rate": 5.2,
		"points": [[-3.7, 0, 0], [3.7, 0, 0]],
		"roads": [["E", [0, 1], false], ["N", [0], false], ["S", [1], false]],
		"gates": [], "waves": [0], "circle": -1, "water": null,
		"lesson": "Time a horizontal run through both halves. A van takes the entire refuge while vertical greens serve both avenues.",
	},
	# 29 · Lisbon
	{
		"name": "Lisbon", "district": "Bica", "country": "Portugal",
		"location": Vector2(-9.15, 38.72),
		"goal": 34, "left": false, "kind": "shops", "feature": "bica", "rate": 5.4,
		"points": [[-3.6, 0, 5.1], [-3.6, 1.6, -3.6], [4.8, 1.6, -3.6]],
		"roads": [["NEE", [0, 1, 2], false], ["E", [0], false], ["S", [2], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Hold vertical for the climb, then switch as the group clears the summit. The yellow car on the incline gives a sense of distance only.",
	},
	# 30 · Marrakesh
	{
		"name": "Marrakesh", "district": "Jemaa el-Fna", "country": "Morocco",
		"location": Vector2(-8.00, 31.63),
		"goal": 36, "left": false, "kind": "shops", "feature": "market", "rate": 5.0,
		"points": [[-3.8, 0, 4.1], [-3.8, 0, -4.1], [4.4, 0, 4.1], [4.4, 0, -4.1]],
		"roads": [["N", [0, 1], false], ["E", [0, 2], false], ["W", [3, 1], false], ["N", [2, 3], false]],
		"gates": [], "waves": [1], "circle": -1, "water": null,
		"lesson": "Read the front car’s assigned destination before releasing the feeder. A full bay can hold the common line.",
	},
	# 31 · San Francisco
	{
		"name": "San Francisco", "district": "Lombard Street", "country": "United States",
		"location": Vector2(-122.40, 37.78),
		"goal": 34, "left": false, "kind": "homes", "feature": "lombard", "rate": 4.7,
		"points": [[-2.6, 1.8, 6], [2.6, 0, -6]],
		"roads": [["NN", [0, 1], false], ["E", [0], false], ["W", [1], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Release early enough to use the long descent as a buffer, then catch the group at the lower light.",
	},
	# 32 · Paris
	{
		"name": "Paris", "district": "Place Charles-de-Gaulle", "country": "France",
		"location": Vector2(2.35, 48.86),
		"goal": 42, "left": false, "kind": "city", "feature": "arch", "rate": 6.4,
		"points": [[0, 0, 5.6], [0, 0, -5.6]],
		"roads": [["N", [0, 1], false], ["E", [0], false], ["E", [1], false]],
		"gates": [], "waves": [], "circle": 1, "water": null,
		"lesson": "Read the exit mark. A long arc ties up the ring while the short exit can fill B. Drain B before admitting another long group.",
	},
	# 33 · Seattle
	{
		"name": "Seattle", "district": "Colman Dock", "country": "United States",
		"location": Vector2(-122.32, 47.60),
		"goal": 30, "left": false, "kind": "works", "feature": "ferry", "rate": 5.2,
		"points": [[0, 0, 4.8], [0, 1.3, -4.8]],
		"roads": [["N", [0, 1], false], ["E", [0], false], ["W", [1], false]],
		"gates": [], "waves": [0], "circle": -1, "water": null,
		"lesson": "Use the visible unloading ramp as advance notice. Save room on the hill instead of clearing the arterial twice.",
	},
	# 34 · Rotterdam
	{
		"name": "Rotterdam", "district": "Erasmusbrug", "country": "Netherlands",
		"location": Vector2(4.48, 51.92),
		"goal": 34, "left": false, "kind": "city", "feature": "cable", "rate": 6.5,
		"points": [[-4.6, 0, 0], [4.6, 0, 0]],
		"roads": [["E", [0, 1], true], ["W", [1, 0], true], ["T", [0, "E", 0, 1], false], ["N", [1], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Keep the straight lane flowing while a turn waits for quay space. Switch early when the turning lane backs up to the pylon.",
	},
	# 35 · Dubai
	{
		"name": "Dubai", "district": "Palm Jumeirah", "country": "United Arab Emirates",
		"location": Vector2(55.29, 25.21),
		"goal": 38, "left": false, "kind": "coast", "feature": "palm", "rate": 5.2,
		"points": [[0, 0, 7.4], [0, 0, 0], [0, 0, -7.4]],
		"roads": [["N", [0, 1, 2], false], ["E", [0], false], ["W", [1], false], ["E", [2], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "A horizontal green feeds two different blocks of the same trunk. Empty the top block first or the second feeder loses its slot.",
	},
	# 36 · Mumbai
	{
		"name": "Mumbai", "district": "Bandra–Worli Sea Link", "country": "India",
		"location": Vector2(72.88, 19.07),
		"goal": 40, "left": true, "kind": "city", "feature": "cable", "rate": 7.2,
		"points": [[-4.6, 0, 0], [4.6, 0, 0]],
		"roads": [["E", [0, 1], true], ["W", [1, 0], true], ["T", [0, "E", 0, 1], false], ["T", [1, "W", 1, 1], false]],
		"gates": [], "waves": [2], "circle": -1, "water": null,
		"lesson": "Hold green to empty the landing, then let the faster stream fill gaps without starving the slower lane.",
	},
	# 37 · Atlantic Road
	{
		"name": "Atlantic Road", "district": "Storseisundet", "country": "Norway",
		"location": Vector2(7.35, 63.02),
		"goal": 38, "left": false, "kind": "park", "feature": "skerries", "rate": 5.2,
		"points": [[0, 0, 5.6], [0, 1.7, -5.6]],
		"roads": [["NN", [0, 1], false], ["E", [0], false], ["W", [1], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Use the distant approach to judge which end will fill first. A group leaving for the overlook reduces demand at the far end.",
	},
	# 38 · Auckland
	{
		"name": "Auckland", "district": "Harbour Bridge", "country": "New Zealand",
		"location": Vector2(174.76, -36.85),
		"goal": 44, "left": true, "kind": "city", "feature": "harbour", "rate": 8.4,
		"points": [[0, 0, 6.4], [0, 0, -6.4]],
		"roads": [["N", [0, 1], true], ["S", [1, 0], true], ["N", [0, 1], true], ["S", [1, 0], true], ["E", [0], false], ["W", [1], false]],
		"gates": [[0, 660, 0, "convert"]], "waves": [], "circle": -1, "water": null,
		"special": "reverse", "conversion": {"retire": [2], "open": [3], "alternate": []},
		"lesson": "Watch the barrier machine approach. Empty the extra lane and prepare the opposite landing for the returning peak.",
	},
	# 39 · La Paz
	{
		"name": "La Paz", "district": "Línea Verde", "country": "Bolivia",
		"location": Vector2(-68.15, -16.50),
		"goal": 28, "left": false, "kind": "homes", "feature": "gondola", "rate": 5.1,
		"points": [[0, 0, 4.9], [0, 2.1, -4.9]],
		"roads": [["N", [0, 1], false], ["E", [0], false], ["E", [1], false]],
		"gates": [], "waves": [2], "circle": -1, "water": null,
		"lesson": "Use the next cabin approaching the platform as a cue to serve the lower street, then leave a gap for pickups.",
	},
	# 40 · Chongqing
	{
		"name": "Chongqing", "district": "Liziba", "country": "China",
		"location": Vector2(106.59, 29.57),
		"goal": 34, "left": false, "kind": "city", "feature": "monorail", "rate": 6.6,
		"points": [[-4.5, 0, 5.2], [-4.5, 3, -3.8], [4.3, 0, -3.8], [4.3, 0, 5.2]],
		"roads": [["N", [0, 1], false], ["E", [0, 3], false], ["E", [1], false], ["N", [3, 2], false], ["W", [2], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "One horizontal swipe serves both decks. Judge when to climb before the longer lower queue reaches A.",
	},
	# 41 · Brusio
	{
		"name": "Brusio", "district": "Bernina spiral", "country": "Switzerland",
		"location": Vector2(10.13, 46.25),
		"goal": 36, "left": false, "kind": "forest", "feature": "spiralrail", "rate": 4.7,
		"points": [[0, 0, 4.6], [0, 0, -4.6]],
		"roads": [["N", [0, 1], false], ["E", [0], false]],
		"gates": [[1, 600, 240, "train"]], "waves": [], "circle": -1, "water": null,
		"lesson": "The train overhead is advance notice. Empty B before the train comes back at road height.",
	},
	# 42 · Sani Pass
	{
		"name": "Sani Pass", "district": "Drakensberg ascent", "country": "South Africa / Lesotho",
		"location": Vector2(29.29, -29.59),
		"goal": 36, "left": true, "kind": "forest", "feature": "pass", "rate": 5.0,
		"points": [[-2.8, 0, 5], [2.8, 1.8, -5]],
		"roads": [["NN", [0, 1], false], ["E", [0], false], ["W", [1], false]],
		"gates": [[1, 500, 180, "works"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Feed the bay only when the outgoing leg has room. A full downhill pair can otherwise leave the uphill group at the lower line.",
	},
	# 43 · Nikkō
	{
		"name": "Nikkō", "district": "Irohazaka", "country": "Japan",
		"location": Vector2(139.54, 36.74),
		"goal": 40, "left": true, "kind": "forest", "feature": "cedars", "rate": 5.2,
		"points": [[-4.2, 0, 5.6], [-4.2, 0, -5.6], [4.2, 1.6, -5.6], [4.2, 1.6, 5.6]],
		"roads": [["N", [0, 1], false], ["S", [2, 3], false], ["E", [0], false], ["W", [2], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "A vertical green starts both trips. The descent finishes first. Decide whether to catch it alone or wait for the uphill vans.",
	},
	# 44 · Monte Carlo
	{
		"name": "Monte Carlo", "district": "Fairmont hairpin", "country": "Monaco",
		"location": Vector2(7.43, 43.74),
		"goal": 42, "left": false, "kind": "coast", "feature": "hotel", "rate": 4.9,
		"points": [[-4.8, 0, 2.2], [0, 0, -5.5], [4.8, 0, 2.2]],
		"roads": [["NES", [0, 1, 2], false], ["N", [1], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Flow can carry the whole bend on one vertical green. A horizontal hotel release uses the same landing just as the returning group arrives.",
	},
	# 45 · Toronto
	{
		"name": "Toronto", "district": "Queen Street", "country": "Canada",
		"location": Vector2(-79.39, 43.66),
		"goal": 30, "left": false, "kind": "shops", "feature": "streetcar", "rate": 6.1,
		"points": [[0, 0, 4.8], [0, 0, -4.8]],
		"roads": [["N", [0, 1], true], ["S", [1, 0], true], ["E", [0], false], ["W", [1], false]],
		"gates": [[1, 500, 180, "tram"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Keep the opposite direction and cross streets moving during boarding. Empty the held lane as the doors shut.",
	},
	# 46 · Dakar
	{
		"name": "Dakar", "district": "Petersen corridor", "country": "Senegal",
		"location": Vector2(-17.48, 14.72),
		"goal": 34, "left": false, "kind": "shops", "feature": "brt", "rate": 5.0,
		"points": [[-3.7, 0, 0], [3.7, 0, 0]],
		"roads": [["E", [0, 1], false], ["N", [0], false], ["S", [1], false]],
		"gates": [], "waves": [1, 2], "circle": -1, "water": null,
		"lesson": "Use a bus pulling in to anticipate two successive feeder waves. Hold horizontal through both or interrupt it to rescue the trunk.",
	},
	# 47 · Bogotá
	{
		"name": "Bogotá", "district": "Ciclovía · Avenida Boyacá", "country": "Colombia",
		"location": Vector2(-74.09, 4.58),
		"goal": 36, "left": false, "kind": "park", "feature": "cycle", "rate": 5.4,
		"points": [[-4.8, 0, 4.8], [0, 0, -3.8], [6, 0, -3.8], [6, 0, 4.8]],
		"roads": [["NEE", [0, 1, 2], false], ["E", [0, 3], false], ["N", [3, 2], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Serve the detour in two phases. A vertical green feeds A but also drains the competing line at B. Leave enough room for the next turn.",
	},
	# 48 · Hong Kong
	{
		"name": "Hong Kong", "district": "Des Voeux Road Central", "country": "China",
		"location": Vector2(114.18, 22.31),
		"goal": 40, "left": true, "kind": "city", "feature": "doubletram", "rate": 5.0,
		"points": [[-4.0, 0, 4.0], [-4.0, 0, -4.0], [4.0, 0, -4.0], [4.0, 0, 4.0]],
		"roads": [["N", [0, 1], false], ["E", [0, 3], false], ["N", [3, 2], false]],
		"gates": [[1, 480, 210, "tram"], [2, 660, 210, "tram"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Read two trams arriving from opposite edges. Their order can leave one long opening or two short openings. Drain the frontage before the second gap.",
	},
	# 49 · Addis Ababa
	{
		"name": "Addis Ababa", "district": "Ayat–Tor Hayloch line", "country": "Ethiopia",
		"location": Vector2(38.70, 9.04),
		"goal": 40, "left": false, "kind": "city", "feature": "railstation", "rate": 6.4,
		"points": [[-4.6, 0, 0], [4.6, 0, 0]],
		"roads": [["E", [0, 1], true], ["W", [1, 0], true], ["T", [0, "E", 0, 1], false], ["N", [1], false]],
		"gates": [], "waves": [2], "circle": -1, "water": null,
		"lesson": "Drain the taxi branch before a train unloads, or keep through traffic rolling if that branch is already near capacity.",
	},
	# 50 · Mae Klong
	{
		"name": "Mae Klong", "district": "Railway Market", "country": "Thailand",
		"location": Vector2(100.00, 13.41),
		"goal": 42, "left": true, "kind": "shops", "feature": "railmarket", "rate": 5.0,
		"points": [[-4.2, 0, 4.2], [-4.2, 0, -4.2], [4.2, 0, -4.2], [4.2, 0, 4.2]],
		"roads": [["N", [0, 1], false], ["E", [0, 3], false], ["N", [3, 2], false]],
		"gates": [[1, 480, 240, "train"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Spot the awnings and clear the market line before it closes. While it drains, send the bypass traffic onward at C.",
	},
	# 51 · Port Campbell
	{
		"name": "Port Campbell", "district": "Twelve Apostles coast", "country": "Australia",
		"location": Vector2(143.13, -38.70),
		"goal": 26, "left": true, "kind": "coast", "feature": "stacks", "rate": 6.2,
		"points": [[-4.7, 0, 0], [4.7, 0, 0]],
		"roads": [["E", [0, 1], true], ["W", [1, 0], true], ["T", [0, "E", 0, 1], false], ["T", [1, "W", 1, 1], false]],
		"gates": [], "waves": [2, 3], "circle": -1, "water": -9,
		"lesson": "A burst leaving the viewing area puts pressure on B. Choose between keeping through traffic rolling and returning the parked group.",
	},
	# 52 · Nazca
	{
		"name": "Nazca", "district": "Pan-American Highway", "country": "Peru",
		"location": Vector2(-75.14, -14.70),
		"goal": 30, "left": false, "kind": "farm", "feature": "desert", "rate": 5.8,
		"points": [[0, 0, 5.1], [0, 0, -5.1]],
		"roads": [["N", [0, 1], false], ["E", [0], false], ["W", [1], false]],
		"gates": [], "waves": [1, 2], "circle": -1, "water": null,
		"lesson": "A horizontal green empties both side roads. Decide whether to wait for the second group or let the long highway queue go first.",
	},
	# 53 · Banff
	{
		"name": "Banff", "district": "Trans-Canada Highway", "country": "Canada",
		"location": Vector2(-115.57, 51.18),
		"goal": 34, "left": false, "kind": "forest", "feature": "wildbridge", "rate": 6.4,
		"points": [[-4.6, 0, 0], [4.6, 0, 0]],
		"roads": [["E", [0, 1], true], ["W", [1, 0], true], ["T", [0, "E", 0, 1], false], ["N", [1], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Read the park ramp, then drain the far side of the merge. Animals on the bridge signal a clear separation between wildlife and traffic.",
	},
	# 54 · Kruger
	{
		"name": "Kruger", "district": "Skukuza–Lower Sabie", "country": "South Africa",
		"location": Vector2(31.92, -25.12),
		"goal": 34, "left": true, "kind": "park", "feature": "safari", "rate": 6.5,
		"points": [[0, 0, 4.8], [0, 0, -4.8]],
		"roads": [["N", [0, 1], false], ["E", [0], false], ["W", [0], true]],
		"gates": [[1, 480, 210, "herd"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Wait for the trailing group. Use the gap to serve the lodge instead of sending a fresh queue toward the crossing.",
	},
	# 55 · Milford Road
	{
		"name": "Milford Road", "district": "Homer Tunnel", "country": "New Zealand",
		"location": Vector2(167.99, -44.76),
		"goal": 38, "left": true, "kind": "forest", "feature": "tunnel", "rate": 7.0,
		"points": [[0, 0, 9.4], [0, 0, -9.4], [0, 0, 0]],
		"roads": [["N", [0, 2, 1], true], ["S", [1, 2, 0], true], ["E", [0], false], ["W", [1], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"special": "narrow",
		"lesson": "Select vertical to use the currently offered direction in Flow. Use the opposing portal’s countdown to decide when to clear cross traffic. Single release still needs the offered heading.",
	},
	# 56 · Guanajuato
	{
		"name": "Guanajuato", "district": "Subterranean streets", "country": "Mexico",
		"location": Vector2(-101.28, 21.02),
		"goal": 42, "left": false, "kind": "shops", "feature": "arches", "rate": 5.2,
		"points": [[-4.8, 0, 2.2], [0, 1.7, -5.5], [4.8, 0, 2.2]],
		"roads": [["NES", [0, 1, 2], false], ["N", [1], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Recognize which convoy will emerge first. Give the other route a green while the underground group travels, then leave it an exit slot.",
	},
	# 57 · New York
	{
		"name": "New York", "district": "Times Square", "country": "United States",
		"location": Vector2(-74.00, 40.72),
		"goal": 32, "left": false, "kind": "city", "feature": "times", "rate": 5.3,
		"points": [[0, 0, 7.6], [0, 0, 0], [0, 0, -7.6]],
		"roads": [["S", [2, 1, 0], false], ["E", [0], false], ["W", [1], false], ["E", [2], false]],
		"gates": [], "waves": [1, 3], "circle": -1, "water": null,
		"lesson": "One horizontal green can catch all three streets in Flow. In Single release pick the outside pair or the middle before the avenue surges.",
	},
	# 58 · Adelaide
	{
		"name": "Adelaide", "district": "Adelaide Oval", "country": "Australia",
		"location": Vector2(138.60, -34.93),
		"goal": 34, "left": true, "kind": "park", "feature": "oval", "rate": 6.3,
		"points": [[-4.6, 0, 0], [4.6, 0, 0]],
		"roads": [["E", [0, 1], true], ["W", [1, 0], true], ["T", [0, "E", 0, 1], false], ["T", [1, "W", 1, 1], false]],
		"gates": [], "waves": [2, 3], "circle": -1, "water": null,
		"lesson": "Watch the fans crossing the footbridge. Clear the first pickup line before their arrival starts the second wave on the city side.",
	},
	# 59 · Cairo
	{
		"name": "Cairo", "district": "6th October Bridge", "country": "Egypt",
		"location": Vector2(31.25, 30.05),
		"goal": 38, "left": false, "kind": "city", "feature": "viaduct", "rate": 6.0,
		"points": [[-4.4, 3, 5.1], [-4.4, 0, -5.1], [4.7, 0, 5.1], [4.7, 0, -5.1]],
		"roads": [["N", [0, 1], false], ["E", [0], false], ["W", [3, 1], false], ["N", [2, 3], false], ["E", [2], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "A horizontal swipe can fill the ramp from above while occupying its outlet below. Switch vertical before the ramp tail reaches the fork.",
	},
	# 60 · Lagos
	{
		"name": "Lagos", "district": "Oshodi", "country": "Nigeria",
		"location": Vector2(3.39, 6.45),
		"goal": 40, "left": false, "kind": "terminal", "feature": "terminals", "rate": 6.8,
		"points": [[-4.6, 0, 0], [4.6, 0, 0]],
		"roads": [["E", [0, 1], true], ["W", [1, 0], true], ["T", [0, "E", 0, 1], false], ["T", [1, "W", 1, 1], false]],
		"gates": [], "waves": [2, 3], "circle": -1, "water": null,
		"lesson": "Watch which canopy fills with departing passengers. A pair of small vehicle waves competes with a van-heavy group for the last spaces beyond B.",
	},
	# 61 · Singapore
	{
		"name": "Singapore", "district": "Changi Terminal 1", "country": "Singapore",
		"location": Vector2(103.85, 1.29),
		"goal": 40, "left": true, "kind": "terminal", "feature": "airport", "rate": 5.3,
		"points": [[-4.8, 0, 2.2], [0, 2, -5.5], [4.8, 2, 2.2]],
		"roads": [["NES", [0, 1, 2], false], ["N", [1], false]],
		"gates": [], "waves": [1], "circle": -1, "water": null,
		"lesson": "Release a short upper group while the lower bays fill. Change green to catch the returning taxis before they block the next arrivals.",
	},
	# 62 · São Paulo
	{
		"name": "São Paulo", "district": "Minhocão", "country": "Brazil",
		"location": Vector2(-46.63, -23.56),
		"goal": 44, "left": false, "kind": "city", "feature": "highpark", "rate": 7.0,
		"points": [[-4.7, 0, 5.8], [-4.7, 0, -5.8], [4.7, 2.8, 5.8], [4.7, 2.8, -5.8]],
		"roads": [["N", [0, 1], false], ["E", [0], false], ["W", [1], false], ["N", [2, 3], false], ["W", [2], false], ["E", [3], false]],
		"gates": [[2, 660, 0, "convert"]], "waves": [], "circle": -1, "water": null,
		"conversion": {"retire": [3, 4, 5], "open": [], "alternate": [0, 1, 2]},
		"lesson": "Use the final bypass window to relieve the surface road. Then save space for the combined stream at B. The deck stays closed for the rest of the run.",
	},
	# 63 · Harderwijk
	{
		"name": "Harderwijk", "district": "Veluwemeer aqueduct", "country": "Netherlands",
		"location": Vector2(5.62, 52.36),
		"goal": 30, "left": false, "kind": "coast", "feature": "aqueduct", "rate": 6.2,
		"points": [[0, 0, 5.2], [0, 0, -5.2]],
		"roads": [["N", [0, 1], true], ["S", [1, 0], true], ["E", [0], false], ["W", [1], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Hold the green under a passing boat. The landing queues are the constraint. Release the marina group before a descending pair runs out of space.",
	},
	# 64 · London
	{
		"name": "London", "district": "Tower Bridge", "country": "United Kingdom",
		"location": Vector2(-0.12, 51.50),
		"goal": 38, "left": true, "kind": "city", "feature": "towerbridge", "rate": 7.6,
		"points": [[0, 0, 8], [0, 0, 0], [0, 0, -8]],
		"roads": [["N", [0, 1, 2], true], ["S", [2, 1, 0], true], ["E", [0], false], ["W", [2], false]],
		"gates": [[1, 480, 240, "bridge"]], "waves": [], "circle": -1, "water": 0,
		"lesson": "Clear both landing queues before a lift, then prepare for two opposing releases on reopening. In Single release weigh which bank has less room.",
	},
	# 65 · Gibraltar
	{
		"name": "Gibraltar", "district": "Runway road · 2022", "country": "British Overseas Territory",
		"location": Vector2(-5.35, 36.13),
		"goal": 38, "left": false, "kind": "coast", "feature": "runway", "rate": 4.8,
		"points": [[0, 0, 5.1], [0, 0, -5.1]],
		"roads": [["N", [0, 1], false], ["E", [0], false]],
		"gates": [[1, 480, 270, "plane"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Decide whether to empty the departure lane before the next aircraft or clear the town side for reopening. Pressure runs throughout.",
	},
	# 66 · Springfield
	{
		"name": "Springfield", "district": "I-44 at Route 13", "country": "United States",
		"location": Vector2(-93.32, 37.18),
		"goal": 42, "left": false, "kind": "works", "feature": "diamond", "rate": 6.5,
		"points": [[0, 0, 5.6], [0, 0, -5.6]],
		"roads": [["N", [0, 1], true], ["S", [1, 0], true], ["E", [0], false], ["W", [1], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"special": "diamond",
		"lesson": "Keep vertical to advance a bounded alternating pair of opposing groups. Switch horizontal to drain ramps before the center reaches capacity. Drivers follow their original travel heading.",
	},
	# 67 · Kuala Lumpur
	{
		"name": "Kuala Lumpur", "district": "SMART Tunnel", "country": "Malaysia",
		"location": Vector2(101.69, 3.14),
		"goal": 44, "left": true, "kind": "city", "feature": "smart", "rate": 7.1,
		"points": [[-4.8, 2.8, 5.8], [-4.8, 2.8, -5.8], [4.8, 0, 5.8], [4.8, 0, -5.8]],
		"roads": [["N", [0, 1], false], ["E", [0], false], ["W", [1], false], ["N", [2, 3], false], ["W", [2], false], ["E", [3], false]],
		"gates": [[2, 600, 0, "convert"]], "waves": [], "circle": -1, "water": null,
		"conversion": {"retire": [3, 4, 5], "open": [], "alternate": [0, 1, 2]},
		"lesson": "Read the gauge and drain the shared outlet at C before diverted traffic reaches B. Leave the last tunnel group a way out.",
	},
	# 68 · Swindon
	{
		"name": "Swindon", "district": "Magic Roundabout", "country": "United Kingdom",
		"location": Vector2(-1.77, 51.56),
		"goal": 46, "left": true, "kind": "park", "feature": "magic", "rate": 6.4,
		"points": [[-3.7, 0, 4.8], [-3.7, 0, -4.8], [4.4, 0, -4.8], [4.4, 0, 4.8]],
		"roads": [["N", [0, 1], false], ["E", [0, 3], false], ["W", [2, 1], false], ["N", [3, 2], false]],
		"gates": [], "waves": [], "circle": 1, "water": null,
		"lesson": "Empty the next island before feeding a group across the center. This is the final challenge because adjacent circles can work at once but cannot promise the same exit space.",
	},
]

static func contains(board: int) -> bool:
	return board >= FIRST and board < FIRST + COUNT

static func data(board: int) -> Dictionary:
	return BOARDS[board - FIRST]
