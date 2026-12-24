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
		"points": [[-3.7, 0, 3.8], [-3.7, 0, -3.8], [3.7, 0, -3.8], [3.7, 0, 3.8], [-11.1, 0, 3.8], [-11.1, 0, -3.8]],
		"roads": [["N", [0, 1], false], ["E", [4, 0, 3], false], ["E", [5, 1, 2], false], ["S", [2, 3], false], ["S", [5, 4], false]],
		"gates": [], "waves": [1, 2], "circle": -1, "water": null,
		"lesson": "Keep both eastbound streets moving across the extra Eixample block.",
	},
	# 22 · Rio de Janeiro
	{
		"name": "Rio de Janeiro", "district": "Copacabana", "country": "Brazil",
		"location": Vector2(-43.21, -22.91),
		"goal": 36, "left": false, "kind": "coast", "feature": "rio", "rate": 6.4,
		"points": [[-8.05, 0, 0], [8.05, 0, 0], [0, 0, 0]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["T", [0, "E", 0, 1], false], ["T", [1, "W", 1, 1], false], ["T", [2, "E", 0, 2], false]],
		"gates": [], "waves": [], "circle": -1, "water": -9,
		"lesson": "Empty the beach avenue before the middle turn joins the eastbound queue.",
	},
	# 23 · Tokyo
	{
		"name": "Tokyo", "district": "Shibuya", "country": "Japan",
		"location": Vector2(139.75, 35.69),
		"goal": 36, "left": true, "kind": "city", "feature": "shibuya", "rate": 7,
		"points": [[0, 0, 6.4], [0, 0, -6.7], [0, 0, 0]],
		"roads": [["N", [0, 2, 1], true], ["S", [1, 2, 0], true], ["E", [0], false], ["E", [1], true], ["W", [1], true], ["W", [2], true], ["E", [2], true]],
		"gates": [[1, 480, 180, "walk"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Serve the two-way side street while the scramble closes the far junction.",
	},
	# 24 · Cape Town
	{
		"name": "Cape Town", "district": "Green Point", "country": "South Africa",
		"location": Vector2(18.43, -33.92),
		"goal": 40, "left": true, "kind": "park", "feature": "stadium", "rate": 5.3,
		"points": [[0, 0, 6], [0, 2.4, -7.8], [0, 0, 0]],
		"roads": [["N", [0, 2, 1], false], ["E", [0], false], ["W", [1], false], ["W", [2], false]],
		"gates": [], "waves": [2], "circle": 1, "water": null,
		"lesson": "Leave room on the climb for traffic leaving the stadium circle.",
	},
	# 25 · Chicago
	{
		"name": "Chicago", "district": "Main Branch", "country": "United States",
		"location": Vector2(-87.64, 41.85),
		"goal": 44, "left": false, "kind": "city", "feature": "river", "rate": 5.1,
		"points": [[-4, 0, 5.15], [-4, 0, -4], [4, 0, -4], [4, 0, 5.15], [-4, 0, 0.55], [4, 0, 0.55]],
		"roads": [["N", [0, 4, 1], false], ["E", [0, 3], false], ["S", [2, 5, 3], false], ["W", [5, 4], false]],
		"gates": [[1, 480, 240, "bridge"], [2, 999999, 240, "bridge"]], "waves": [], "circle": -1, "water": -4,
		"lesson": "Clear the new riverfront cross street between the two bridge lifts.",
	},
	# 26 · Melbourne
	{
		"name": "Melbourne", "district": "Central city", "country": "Australia",
		"location": Vector2(144.97, -37.82),
		"goal": 36, "left": true, "kind": "city", "feature": "tram", "rate": 8.0,
		"points": [[0, 0, 0], [-2.55, 0, -2.3], [9.3, 0, 0], [0, 0, -7.4], [9.3, 0, -7.4]],
		"roads": [["E", [0, 2], true], ["W", [2, 0], true], ["N", [0, 3], true], ["N", [2, 4], false], ["H", [0, 1], false], ["W", [4, 3], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"special": "hook",
		"lesson": "Stage the hook turn, then clear both blocks on the far side of the tramway.",
	},
	# 27 · Dunedin
	{
		"name": "Dunedin", "district": "The Octagon", "country": "New Zealand",
		"location": Vector2(170.49, -45.89),
		"goal": 26, "left": true, "kind": "shops", "feature": "octagon", "rate": 6.3,
		"points": [[-5.4, 0, 4.4], [-5.4, 0, -4.4], [5.4, 0, -4.4], [5.4, 0, 4.4], [0, 0, 4.4], [0, 0, -4.4]],
		"roads": [["N", [0, 1], false], ["S", [2, 3], false], ["E", [0, 4, 3], false], ["W", [2, 5, 1], false], ["N", [4, 5], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Hold vertical to use the new central chord and both sides of the civic square.",
	},
	# 28 · Buenos Aires
	{
		"name": "Buenos Aires", "district": "9 de Julio", "country": "Argentina",
		"location": Vector2(-58.43, -34.61),
		"goal": 34, "left": false, "kind": "city", "feature": "obelisk", "rate": 5.2,
		"points": [[-5.9, 0, 0], [6.1, 0, 0], [0, 0, 0], [-5.9, 0, -5.6], [0, 0, -5.6], [6.1, 0, -5.6]],
		"roads": [["E", [0, 2, 1], false], ["N", [0, 3], false], ["S", [5, 1], false], ["N", [2, 4], false], ["W", [5, 4, 3], false]],
		"gates": [], "waves": [0], "circle": -1, "water": null,
		"lesson": "Stagger the two horizontal avenues around the middle northbound crossing.",
	},
	# 29 · Lisbon
	{
		"name": "Lisbon", "district": "Bica", "country": "Portugal",
		"location": Vector2(-9.15, 38.72),
		"goal": 34, "left": false, "kind": "shops", "feature": "bica", "rate": 5.4,
		"points": [[-3.6, 0, 5.1], [-3.6, 1.6, -3.6], [4.8, 1.6, -3.6], [4.8, 0, 5.1]],
		"roads": [["NEE", [0, 1, 2], false], ["E", [0, 3], false], ["S", [2, 3], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Leave space on the lower street before bringing cars down from the upper turn.",
	},
	# 30 · Marrakesh
	{
		"name": "Marrakesh", "district": "Jemaa el-Fna", "country": "Morocco",
		"location": Vector2(-8.00, 31.63),
		"goal": 36, "left": false, "kind": "shops", "feature": "market", "rate": 5.0,
		"points": [[-3.8, 0, 4.1], [-3.8, 0, -4.1], [4.4, 0, 4.1], [4.4, 0, -4.1], [-3.8, 0, 9.5], [4.4, 0, 9.5]],
		"roads": [["N", [4, 0, 1], false], ["E", [0, 2], false], ["W", [3, 1], false], ["N", [5, 2, 3], false], ["W", [5, 4], false]],
		"gates": [], "waves": [1], "circle": -1, "water": null,
		"lesson": "Catch the westbound market wave before it reaches the next pair of crossings.",
	},
	# 31 · San Francisco
	{
		"name": "San Francisco", "district": "Lombard Street", "country": "United States",
		"location": Vector2(-122.40, 37.78),
		"goal": 34, "left": false, "kind": "homes", "feature": "lombard", "rate": 4.7,
		"points": [[-2.6, 1.8, 6.7], [2.6, 0, -6.6], [-1.6, 1.5, 0]],
		"roads": [["NN", [0, 2, 1], false], ["E", [0], false], ["W", [1], false], ["E", [2], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Use the new middle crossing to space the two halves of the descent.",
	},
	# 32 · Paris
	{
		"name": "Paris", "district": "Place Charles-de-Gaulle", "country": "France",
		"location": Vector2(2.35, 48.86),
		"goal": 42, "left": false, "kind": "city", "feature": "arch", "rate": 6.4,
		"points": [[0, 0, 6], [0, 0, -8], [0, 0, 0]],
		"roads": [["N", [0, 2, 1], false], ["E", [0], false], ["E", [1], false], ["W", [2], false]],
		"gates": [], "waves": [], "circle": 1, "water": null,
		"lesson": "Drain the approach to the circle before releasing another group at the middle light.",
	},
	# 33 · Seattle
	{
		"name": "Seattle", "district": "Colman Dock", "country": "United States",
		"location": Vector2(-122.32, 47.60),
		"goal": 30, "left": false, "kind": "works", "feature": "ferry", "rate": 5.2,
		"points": [[0, 0, 6], [0, 1.3, -6], [0, 0, 0]],
		"roads": [["N", [0, 2, 1], false], ["E", [0], false], ["W", [1], false], ["E", [2], false]],
		"gates": [], "waves": [0], "circle": -1, "water": null,
		"lesson": "Catch the ferry wave at the lower road before it heads uphill.",
	},
	# 34 · Rotterdam
	{
		"name": "Rotterdam", "district": "Erasmusbrug", "country": "Netherlands",
		"location": Vector2(4.48, 51.92),
		"goal": 34, "left": false, "kind": "city", "feature": "cable", "rate": 6.5,
		"points": [[-6.6, 0, 0], [6.9, 0, 0], [0, 0, 0], [0, 0, 6.6], [6.9, 0, 8.1], [-6.6, 0, 5.6]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["N", [5, 0], false], ["N", [4, 1], false], ["S", [2, 3], false], ["E", [5, 3, 4], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Clear the quay road and its angled back street before another vertical release.",
	},
	# 35 · Dubai
	{
		"name": "Dubai", "district": "Palm Jumeirah", "country": "United Arab Emirates",
		"location": Vector2(55.29, 25.21),
		"goal": 38, "left": false, "kind": "coast", "feature": "palm", "rate": 5.2,
		"points": [[0, 0, 5.9], [0, 0, 0], [0, 0, -6.1], [0, 0, 11.9]],
		"roads": [["N", [3, 0, 1, 2], false], ["E", [0], false], ["W", [1], false], ["E", [2], false], ["W", [3], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Hold green through four fronds while alternating the side streets.",
	},
	# 36 · Mumbai
	{
		"name": "Mumbai", "district": "Bandra–Worli Sea Link", "country": "India",
		"location": Vector2(72.88, 19.07),
		"goal": 40, "left": true, "kind": "city", "feature": "cable", "rate": 7.2,
		"points": [[-8.05, 0, 0], [8.05, 0, 0], [0, 0, 0]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["T", [0, "E", 0, 1], false], ["T", [1, "W", 1, 1], false], ["N", [2], false]],
		"gates": [], "waves": [2], "circle": -1, "water": null,
		"lesson": "Use the central crossing to make room between the two sea-link entrances.",
	},
	# 37 · Atlantic Road
	{
		"name": "Atlantic Road", "district": "Storseisundet", "country": "Norway",
		"location": Vector2(7.35, 63.02),
		"goal": 38, "left": false, "kind": "park", "feature": "skerries", "rate": 5.2,
		"points": [[0, 0, 9], [0, 1.7, -5.6], [0, 0, 3.65]],
		"roads": [["NN", [0, 2, 1], false], ["E", [0], false], ["W", [1], false], ["W", [2], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Clear the near island before the next wave climbs the span.",
	},
	# 38 · Auckland
	{
		"name": "Auckland", "district": "Harbour Bridge", "country": "New Zealand",
		"location": Vector2(174.76, -36.85),
		"goal": 44, "left": true, "kind": "city", "feature": "harbour", "rate": 8.4,
		"points": [[0, 0, 7.7], [0, 0, -7.7], [0, 0, 0]],
		"roads": [["N", [0, 2, 1], true], ["S", [1, 2, 0], true], ["N", [0, 2, 1], true], ["S", [1, 2, 0], true], ["E", [0], false], ["W", [1], false], ["E", [2], false]],
		"gates": [[0, 660, 0, "convert"]], "waves": [], "circle": -1, "water": null,
		"special": "reverse", "conversion": {"retire": [2], "open": [3], "alternate": []},
		"lesson": "Clear the extra lane at all three crossings before the barrier moves.",
	},
	# 39 · La Paz
	{
		"name": "La Paz", "district": "Línea Verde", "country": "Bolivia",
		"location": Vector2(-68.15, -16.50),
		"goal": 28, "left": false, "kind": "homes", "feature": "gondola", "rate": 5.1,
		"points": [[0, 0, 7], [0, 2.1, -6.4], [1.9, 1.05, 0]],
		"roads": [["N", [0, 2, 1], false], ["E", [0], false], ["E", [1], false], ["W", [2], false]],
		"gates": [], "waves": [2], "circle": -1, "water": null,
		"lesson": "Keep a gap on the offset middle terrace for the next climb.",
	},
	# 40 · Chongqing
	{
		"name": "Chongqing", "district": "Liziba", "country": "China",
		"location": Vector2(106.59, 29.57),
		"goal": 34, "left": false, "kind": "city", "feature": "monorail", "rate": 6.6,
		"points": [[-4.5, 0, 7.25], [-4.5, 3, -7.25], [4.3, 0, -7.25], [4.3, 0, 7.25], [-4.5, 1.5, 0], [4.3, 0, 0]],
		"roads": [["N", [0, 4, 1], false], ["E", [0, 3], false], ["E", [1], false], ["N", [3, 5, 2], false], ["W", [2], false], ["W", [5, 4], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Release the sloped middle street between the high and low roads.",
	},
	# 41 · Brusio
	{
		"name": "Brusio", "district": "Bernina spiral", "country": "Switzerland",
		"location": Vector2(10.13, 46.25),
		"goal": 36, "left": false, "kind": "forest", "feature": "spiralrail", "rate": 4.7,
		"points": [[0, 0, 6.1], [0, 0, -6.5], [0, 0, 0]],
		"roads": [["N", [0, 2, 1], false], ["E", [0], false], ["W", [2], false]],
		"gates": [[1, 600, 240, "train"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Clear the new village crossing before feeding traffic toward the train.",
	},
	# 42 · Sani Pass
	{
		"name": "Sani Pass", "district": "Drakensberg ascent", "country": "South Africa / Lesotho",
		"location": Vector2(29.29, -29.59),
		"goal": 36, "left": true, "kind": "forest", "feature": "pass", "rate": 5.0,
		"points": [[-2.8, 0, 6.3], [2.8, 1.8, -6.7], [1.7, 0.5, 0]],
		"roads": [["NN", [0, 2, 1], false], ["E", [0], false], ["W", [1], false], ["E", [2], false]],
		"gates": [[1, 500, 180, "works"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Empty the middle bend before the upper works close.",
	},
	# 43 · Nikkō
	{
		"name": "Nikkō", "district": "Irohazaka", "country": "Japan",
		"location": Vector2(139.54, 36.74),
		"goal": 40, "left": true, "kind": "forest", "feature": "cedars", "rate": 5.2,
		"points": [[-4.2, 0, 5.6], [-4.2, 0, -5.6], [4.2, 1.6, -5.6], [4.2, 1.6, 5.6], [-4.2, 0, 0], [4.2, 1.6, 0]],
		"roads": [["N", [0, 4, 1], false], ["S", [2, 5, 3], false], ["E", [0], false], ["W", [2], false], ["E", [4, 5], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Connect the valley road and ridge with a timed horizontal release.",
	},
	# 44 · Monte Carlo
	{
		"name": "Monte Carlo", "district": "Fairmont hairpin", "country": "Monaco",
		"location": Vector2(7.43, 43.74),
		"goal": 42, "left": false, "kind": "coast", "feature": "hotel", "rate": 4.9,
		"points": [[-4.8, 0, 2.2], [0, 0, -5.5], [4.8, 0, 2.2], [0, 0, 2.2]],
		"roads": [["NES", [0, 1, 2], false], ["N", [3, 1], false], ["W", [2, 3, 0], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Keep the link across the mouth of the hairpin clear for returning cars.",
	},
	# 45 · Toronto
	{
		"name": "Toronto", "district": "Queen Street", "country": "Canada",
		"location": Vector2(-79.39, 43.66),
		"goal": 30, "left": false, "kind": "shops", "feature": "streetcar", "rate": 6.1,
		"points": [[0, 0, 6.1], [0, 0, -7.2], [0, 0, 0]],
		"roads": [["N", [0, 2, 1], true], ["S", [1, 2, 0], true], ["E", [0], false], ["W", [1], false], ["E", [2], true], ["W", [2], true]],
		"gates": [[1, 500, 180, "tram"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Use the two-way middle street while passengers board at the far stop.",
	},
	# 46 · Dakar
	{
		"name": "Dakar", "district": "Petersen corridor", "country": "Senegal",
		"location": Vector2(-17.48, 14.72),
		"goal": 34, "left": false, "kind": "shops", "feature": "brt", "rate": 5.0,
		"points": [[-5.9, 0, 0], [6.1, 0, 0], [0, 0, 0]],
		"roads": [["E", [0, 2, 1], false], ["N", [0], false], ["S", [1], false], ["N", [2], false]],
		"gates": [], "waves": [1, 2], "circle": -1, "water": null,
		"lesson": "Fit the central northbound stream between the two terminal waves.",
	},
	# 47 · Bogotá
	{
		"name": "Bogotá", "district": "Ciclovía · Avenida Boyacá", "country": "Colombia",
		"location": Vector2(-74.09, 4.58),
		"goal": 36, "left": false, "kind": "park", "feature": "cycle", "rate": 5.4,
		"points": [[-4.8, 0, 4.8], [0, 0, -3.8], [6, 0, -3.8], [6, 0, 4.8], [0, 0, 4.8]],
		"roads": [["NEE", [0, 1, 2], false], ["E", [0, 4, 3], false], ["N", [3, 2], false], ["N", [4, 1], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Clear the route into the bend before a group enters from the new central street.",
	},
	# 48 · Hong Kong
	{
		"name": "Hong Kong", "district": "Des Voeux Road Central", "country": "China",
		"location": Vector2(114.18, 22.31),
		"goal": 40, "left": true, "kind": "city", "feature": "doubletram", "rate": 5.0,
		"points": [[-4.0, 0, 5.15], [-4.0, 0, -4.0], [4.0, 0, -4.0], [4.0, 0, 5.15], [-4.0, 0, 0.45], [4.0, 0, 0.45]],
		"roads": [["N", [0, 4, 1], false], ["E", [0, 3], false], ["N", [3, 5, 2], false], ["W", [5, 4], false]],
		"gates": [[1, 480, 210, "tram"], [2, 660, 210, "tram"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Use the new westbound street between the two tram closures.",
	},
	# 49 · Addis Ababa
	{
		"name": "Addis Ababa", "district": "Ayat–Tor Hayloch line", "country": "Ethiopia",
		"location": Vector2(38.70, 9.04),
		"goal": 40, "left": false, "kind": "city", "feature": "railstation", "rate": 6.4,
		"points": [[-8.05, 0, 0], [8.05, 0, 0], [0, 0, 0]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["T", [0, "E", 0, 1], false], ["N", [1], false], ["T", [2, "W", 1, 2], false]],
		"gates": [], "waves": [2], "circle": -1, "water": null,
		"lesson": "Drain the westbound receiver before the middle taxi ramp fills it again.",
	},
	# 50 · Mae Klong
	{
		"name": "Mae Klong", "district": "Railway Market", "country": "Thailand",
		"location": Vector2(100.00, 13.41),
		"goal": 42, "left": true, "kind": "shops", "feature": "railmarket", "rate": 5.0,
		"points": [[-4.2, 0, 5.15], [-4.2, 0, -4.2], [4.2, 0, -4.2], [4.2, 0, 5.15], [-4.2, 0, 0.45], [4.2, 0, 0.45]],
		"roads": [["N", [0, 4, 1], false], ["E", [0, 3], false], ["N", [3, 5, 2], false], ["W", [5, 4], false]],
		"gates": [[1, 480, 240, "train"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Clear the westbound market street while the train cuts the far approach.",
	},
	# 51 · Port Campbell
	{
		"name": "Port Campbell", "district": "Twelve Apostles coast", "country": "Australia",
		"location": Vector2(143.13, -38.70),
		"goal": 26, "left": true, "kind": "coast", "feature": "stacks", "rate": 6.2,
		"points": [[-8.05, 0, 0], [8.05, 0, 0], [0, 0, 0]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["T", [0, "E", 0, 1], false], ["T", [1, "W", 1, 1], false], ["T", [2, "W", 1, 2], false]],
		"gates": [], "waves": [2, 3], "circle": -1, "water": -9,
		"lesson": "Leave a gap for the westbound lookout turn when the parking waves return.",
	},
	# 52 · Nazca
	{
		"name": "Nazca", "district": "Pan-American Highway", "country": "Peru",
		"location": Vector2(-75.14, -14.70),
		"goal": 30, "left": false, "kind": "farm", "feature": "desert", "rate": 5.8,
		"points": [[0, 0, 5.6], [0, 0, -6.8], [0.9, 0, 0]],
		"roads": [["N", [0, 2, 1], false], ["E", [0], false], ["W", [1], false], ["W", [2], false]],
		"gates": [], "waves": [1, 2], "circle": -1, "water": null,
		"lesson": "Keep the crooked highway flowing between three separate side roads.",
	},
	# 53 · Banff
	{
		"name": "Banff", "district": "Trans-Canada Highway", "country": "Canada",
		"location": Vector2(-115.57, 51.18),
		"goal": 34, "left": false, "kind": "forest", "feature": "wildbridge", "rate": 6.4,
		"points": [[-4.6, 0, 0], [11.1, 0, 0], [4.6, 0, 0]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["T", [0, "E", 0, 1], false], ["N", [1], false], ["S", [2], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Drain the landing beyond the wildlife crossing before releasing the park turn.",
	},
	# 54 · Kruger
	{
		"name": "Kruger", "district": "Skukuza–Lower Sabie", "country": "South Africa",
		"location": Vector2(31.92, -25.12),
		"goal": 34, "left": true, "kind": "park", "feature": "safari", "rate": 6.5,
		"points": [[0, 0, 6.4], [0, 0, -6], [0, 0, 0]],
		"roads": [["N", [0, 2, 1], false], ["E", [0], false], ["W", [0], true], ["E", [2], false]],
		"gates": [[1, 480, 210, "herd"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Use the middle lodge road while the herd crosses farther ahead.",
	},
	# 55 · Milford Road
	{
		"name": "Milford Road", "district": "Homer Tunnel", "country": "New Zealand",
		"location": Vector2(167.99, -44.76),
		"goal": 38, "left": true, "kind": "forest", "feature": "tunnel", "rate": 7.0,
		"points": [[0, 0, 9.4], [0, 0, -9.4], [0, 0, 0], [-6.6, 0, 9.4], [-6.6, 0, -9.4]],
		"roads": [["N", [0, 2, 1], true], ["S", [1, 2, 0], true], ["E", [3, 0], false], ["W", [1, 4], false], ["S", [4, 3], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"special": "narrow",
		"lesson": "Drain both tunnel portals while the valley road carries its own southbound traffic.",
	},
	# 56 · Guanajuato
	{
		"name": "Guanajuato", "district": "Subterranean streets", "country": "Mexico",
		"location": Vector2(-101.28, 21.02),
		"goal": 42, "left": false, "kind": "shops", "feature": "arches", "rate": 5.2,
		"points": [[-4.8, 0, 2.2], [0, 1.7, -5.5], [4.8, 0, 2.2], [0, 0, 2.2]],
		"roads": [["NES", [0, 1, 2], false], ["N", [3, 1], false], ["E", [0, 3, 2], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Empty the lower cross street before bringing the group around the high bend.",
	},
	# 57 · New York
	{
		"name": "New York", "district": "Times Square", "country": "United States",
		"location": Vector2(-74.00, 40.72),
		"goal": 32, "left": false, "kind": "city", "feature": "times", "rate": 5.3,
		"points": [[0, 0, 7.6], [0, 0, 0], [0, 0, -7.6], [-5.9, 0, 7.6], [-5.9, 0, 0], [-5.9, 0, -7.6]],
		"roads": [["S", [2, 1, 0], false], ["E", [3, 0], false], ["W", [1, 4], false], ["E", [5, 2], false], ["N", [3, 4, 5], false]],
		"gates": [], "waves": [1, 3], "circle": -1, "water": null,
		"lesson": "Alternate the two avenues against the three crosstown streets.",
	},
	# 58 · Adelaide
	{
		"name": "Adelaide", "district": "Adelaide Oval", "country": "Australia",
		"location": Vector2(138.60, -34.93),
		"goal": 34, "left": true, "kind": "park", "feature": "oval", "rate": 6.3,
		"points": [[-8.05, 0, 0], [8.05, 0, 0], [0, 0, 0]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["T", [0, "E", 0, 1], false], ["T", [1, "W", 1, 1], false], ["T", [2, "W", 1, 2], false]],
		"gates": [], "waves": [2, 3], "circle": -1, "water": null,
		"lesson": "Drain the westbound pickup block between stadium departure waves.",
	},
	# 59 · Cairo
	{
		"name": "Cairo", "district": "6th October Bridge", "country": "Egypt",
		"location": Vector2(31.25, 30.05),
		"goal": 38, "left": false, "kind": "city", "feature": "viaduct", "rate": 6.0,
		"points": [[-4.4, 3, 7.25], [-4.4, 0, -7.25], [4.7, 0, 7.25], [4.7, 0, -7.25], [-4.4, 1.5, 0], [4.7, 0, 0]],
		"roads": [["N", [0, 4, 1], false], ["E", [0], false], ["W", [3, 1], false], ["N", [2, 5, 3], false], ["E", [2], false], ["W", [5, 4], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Clear the sloping link between the high ramp and the river-level street.",
	},
	# 60 · Lagos
	{
		"name": "Lagos", "district": "Oshodi", "country": "Nigeria",
		"location": Vector2(3.39, 6.45),
		"goal": 40, "left": false, "kind": "terminal", "feature": "terminals", "rate": 6.8,
		"points": [[-6.1, 0, 0], [6.6, 0, 0], [0, 0, 0], [0, 0, 6.6], [6.6, 0, 6.6], [-6.1, 0, 6.6]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["S", [0, 5], false], ["N", [4, 1], false], ["S", [2, 3], false], ["W", [4, 3, 5], false]],
		"gates": [], "waves": [2, 3], "circle": -1, "water": null,
		"lesson": "Serve the opposing streets between the two terminal waves.",
	},
	# 61 · Singapore
	{
		"name": "Singapore", "district": "Changi Terminal 1", "country": "Singapore",
		"location": Vector2(103.85, 1.29),
		"goal": 40, "left": true, "kind": "terminal", "feature": "airport", "rate": 5.3,
		"points": [[-4.8, 0, 2.2], [0, 2, -5.5], [4.8, 0, 2.2], [0, 0, 2.2]],
		"roads": [["NES", [0, 1, 2], false], ["N", [3, 1], false], ["E", [0, 3, 2], false]],
		"gates": [], "waves": [1], "circle": -1, "water": null,
		"lesson": "Clear the lower return link before the next group descends from the terminal.",
	},
	# 62 · São Paulo
	{
		"name": "São Paulo", "district": "Minhocão", "country": "Brazil",
		"location": Vector2(-46.63, -23.56),
		"goal": 44, "left": false, "kind": "city", "feature": "highpark", "rate": 7.0,
		"points": [[-4.7, 0, 5.8], [-4.7, 0, -5.8], [4.7, 2.8, 5.8], [4.7, 2.8, -5.8], [-10.1, 0, 5.8], [-10.1, 0, -5.8]],
		"roads": [["N", [0, 1], false], ["E", [4, 0], false], ["W", [1, 5], false], ["N", [2, 3], false], ["W", [2], false], ["E", [3], false], ["S", [5, 4], false]],
		"gates": [[2, 660, 0, "convert"]], "waves": [], "circle": -1, "water": null,
		"conversion": {"retire": [3, 4, 5], "open": [], "alternate": [0, 1, 2]},
		"lesson": "Prepare the extra surface block before the elevated road converts.",
	},
	# 63 · Harderwijk
	{
		"name": "Harderwijk", "district": "Veluwemeer aqueduct", "country": "Netherlands",
		"location": Vector2(5.62, 52.36),
		"goal": 30, "left": false, "kind": "coast", "feature": "aqueduct", "rate": 6.2,
		"points": [[0, 0, 5.2], [0, 0, -5.2], [6.8, 0, 5.2], [6.8, 0, -5.2]],
		"roads": [["N", [0, 1], true], ["S", [1, 0], true], ["E", [0, 2], false], ["W", [3, 1], false], ["S", [3, 2], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Use the parallel marina route while holding green beneath the water bridge.",
	},
	# 64 · London
	{
		"name": "London", "district": "Tower Bridge", "country": "United Kingdom",
		"location": Vector2(-0.12, 51.50),
		"goal": 38, "left": true, "kind": "city", "feature": "towerbridge", "rate": 7.6,
		"points": [[0, 0, 8], [0, 0, 0], [0, 0, -8], [0, 0, -14.2]],
		"roads": [["N", [0, 1, 2, 3], true], ["S", [3, 2, 1, 0], true], ["E", [0], false], ["W", [2], false], ["E", [3], false]],
		"gates": [[1, 480, 240, "bridge"]], "waves": [], "circle": -1, "water": 0,
		"lesson": "Drain the new far-bank crossing before the bridge opens.",
	},
	# 65 · Gibraltar
	{
		"name": "Gibraltar", "district": "Runway road · 2022", "country": "British Overseas Territory",
		"location": Vector2(-5.35, 36.13),
		"goal": 38, "left": false, "kind": "coast", "feature": "runway", "rate": 4.8,
		"points": [[0, 0, 5.8], [0, 0, -6.8], [0, 0, 0]],
		"roads": [["N", [0, 2, 1], false], ["E", [0], false], ["W", [2], false]],
		"gates": [[1, 480, 270, "plane"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Clear the town’s second crossing before the plane reaches the historic runway road.",
	},
	# 66 · Springfield
	{
		"name": "Springfield", "district": "I-44 at Route 13", "country": "United States",
		"location": Vector2(-93.32, 37.18),
		"goal": 42, "left": false, "kind": "works", "feature": "diamond", "rate": 6.5,
		"points": [[0, 0, 5.6], [0, 0, -5.6], [-6.5, 0, 5.6], [-6.5, 0, -5.6]],
		"roads": [["N", [0, 1], true], ["S", [1, 0], true], ["E", [2, 0], false], ["W", [1, 3], false], ["S", [3, 2], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"special": "diamond",
		"lesson": "Serve the outer frontage road between releases across the diamond.",
	},
	# 67 · Kuala Lumpur
	{
		"name": "Kuala Lumpur", "district": "SMART Tunnel", "country": "Malaysia",
		"location": Vector2(101.69, 3.14),
		"goal": 44, "left": true, "kind": "city", "feature": "smart", "rate": 7.1,
		"points": [[-4.8, 2.8, 5.8], [-4.8, 2.8, -5.8], [4.8, 0, 5.8], [4.8, 0, -5.8], [-10.1, 2.8, 5.8], [-10.1, 2.8, -5.8]],
		"roads": [["N", [0, 1], false], ["E", [4, 0], false], ["W", [1, 5], false], ["N", [2, 3], false], ["W", [2], false], ["E", [3], false], ["S", [5, 4], false]],
		"gates": [[2, 600, 0, "convert"]], "waves": [], "circle": -1, "water": null,
		"conversion": {"retire": [3, 4, 5], "open": [], "alternate": [0, 1, 2]},
		"lesson": "Make room on both raised blocks before tunnel traffic diverts.",
	},
	# 68 · Swindon
	{
		"name": "Swindon", "district": "Magic Roundabout", "country": "United Kingdom",
		"location": Vector2(-1.77, 51.56),
		"goal": 46, "left": true, "kind": "park", "feature": "magic", "rate": 6.4,
		"points": [[-3.7, 0, 4.8], [-3.7, 0, -4.8], [4.4, 0, -4.8], [4.4, 0, 4.8], [-3.7, 0, 0.6], [4.4, 0, 0.1]],
		"roads": [["N", [0, 4, 1], false], ["E", [0, 3], false], ["W", [2, 1], false], ["N", [3, 5, 2], false], ["W", [5, 4], false]],
		"gates": [], "waves": [], "circle": 1, "water": null,
		"lesson": "Empty the center link before feeding the approach to the circle.",
	},
]

static func contains(board: int) -> bool:
	return board >= FIRST and board < FIRST + COUNT

static func data(board: int) -> Dictionary:
	return BOARDS[board - FIRST]
