class_name WorldTour
extends RefCounted
## Stable World Tour catalog. Each road uses the board directions N/E/W/S.
## Location is approximate longitude and latitude in degrees, for map pins and live conditions.
## T transfers into an existing receiver. H is the staged hook turn.

const FIRST := 21
const COUNT := 100
const SETS := ["First stops", "Street patterns", "Waterfronts", "High ground", "Transit streets", "Open roads", "City rush", "Engineering feats", "New wonders", "Harbor lights", "Eastern routes", "Old capitals", "City lights", "Across Africa", "High horizons", "Southern skies", "Grand finale"]
# Gold thresholds are indexed by difficulty, Single first then Continuous.
# Baselines in docs/review/1.34-calibration.csv and tour100-calibration.csv.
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
		"tip": "Keep both eastbound streets moving", "skill": "nonstop", "target": 14,
		"gold": [1580, 2160, 2690, 2500, 3140, 3720],
	},
	# 22 · Rio de Janeiro
	{
		"pulse": "beach", "name": "Rio de Janeiro", "district": "Copacabana", "country": "Brazil",
		"location": Vector2(-43.21, -22.91),
		"goal": 36, "left": false, "kind": "coast", "feature": "rio", "rate": 6.4,
		"points": [[-8.05, 0, 0], [8.05, 0, 0], [0, 0, 0]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["T", [0, "E", 0, 1], false], ["T", [1, "W", 1, 1], false], ["T", [2, "E", 0, 2], false]],
		"gates": [], "waves": [], "circle": -1, "water": -9,
		"lesson": "Empty the beach avenue before the middle turn joins the eastbound queue.",
		"tip": "Clear the beach before the turn joins", "skill": "nonstop", "target": 16,
		"gold": [1110, 1180, 1040, 2230, 1690, 1600],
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
		"tip": "Clear the crossing before WALK", "skill": "safe_closures", "target": 2,
		"gold": [840, 1650, 2200, 1060, 1560, 1910],
	},
	# 24 · Cape Town
	{
		"name": "Cape Town", "district": "Green Point", "country": "South Africa",
		"location": Vector2(18.43, -33.92),
		"goal": 40, "left": true, "kind": "park", "feature": "stadium", "rate": 5.3,
		"points": [[0, 0, 6], [0, 2.4, -7.8], [0, 0, 0]],
		"roads": [["N", [0, 2, 1], false], ["E", [0], false], ["W", [1], false], ["W", [2], false]],
		"gates": [[0, 552, 163, "walk"]], "waves": [2], "circle": 1, "water": null,
		"lesson": "Leave room on the climb for traffic leaving the stadium circle.",
		"tip": "Watch the crowd below the stadium", "skill": "longest_streak", "target": 9,
		"gold": [950, 1300, 1610, 2220, 1900, 1610],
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
		"tip": "Clear the river between bridge lifts", "skill": "safe_closures", "target": 2,
		"gold": [770, 960, 1520, 1800, 1550, 1600],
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
		"tip": "Stage the hook, then clear its exit", "skill": "nonstop", "target": 7,
		"gold": [640, 1020, 1080, 690, 920, 1040],
	},
	# 27 · Dunedin
	{
		"name": "Dunedin", "district": "The Octagon", "country": "New Zealand",
		"location": Vector2(170.49, -45.89),
		"goal": 26, "left": true, "kind": "shops", "feature": "octagon", "rate": 6.3,
		"points": [[-5.4, 0, 4.4], [-5.4, 0, -4.4], [5.4, 0, -4.4], [5.4, 0, 4.4], [0, 0, 4.4], [0, 0, -4.4]],
		"roads": [["N", [0, 1], false], ["S", [2, 3], false], ["E", [0, 4, 3], false], ["W", [2, 5, 1], false], ["N", [4, 5], false]],
		"gates": [[4, 730, 150, "walk"]], "waves": [], "circle": -1, "water": null,
		"lesson": "Hold vertical to use the new central chord and both sides of the civic square.",
		"tip": "Clear the Octagon before the walk", "skill": "longest_streak", "target": 10,
		"gold": [520, 790, 940, 1250, 1700, 1440],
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
		"tip": "Fit northbound cars between waves", "skill": "wave_quick", "target": 4,
		"gold": [880, 1170, 1410, 2390, 2700, 2000],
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
		"tip": "Clear the lower street before the hill", "skill": "longest_streak", "target": 14,
		"gold": [940, 1210, 1450, 2010, 1980, 1090],
	},
	# 30 · Marrakesh
	{
		"name": "Marrakesh", "district": "Jemaa el-Fna", "country": "Morocco",
		"location": Vector2(-8.00, 31.63),
		"goal": 36, "left": false, "kind": "shops", "feature": "market", "rate": 5.0,
		"points": [[-3.8, 0, 4.1], [-3.8, 0, -4.1], [4.4, 0, 4.1], [4.4, 0, -4.1], [-3.8, 0, 9.5], [4.4, 0, 9.5]],
		"roads": [["N", [4, 0, 1], false], ["E", [0, 2], false], ["W", [3, 1], false], ["N", [5, 2, 3], false], ["W", [5, 4], false]],
		"gates": [[1, 645, 177, "walk"]], "waves": [1], "circle": -1, "water": null,
		"lesson": "Catch the westbound market wave before it reaches the next pair of crossings.",
		"tip": "Keep the market entrance clear", "skill": "wave_quick", "target": 4,
		"gold": [970, 1650, 1500, 2680, 2570, 1870],
	},
	# 31 · San Francisco
	{
		"name": "San Francisco", "district": "Lombard to Golden Gate", "country": "United States",
		"location": Vector2(-122.40, 37.78),
		"goal": 34, "left": false, "kind": "homes", "feature": "lombard", "rate": 4.7,
		"points": [[-2.6, 1.8, 6.7], [2.6, 0, -6.6], [-1.6, 1.5, 0], [2.6, 0, -18.5]],
		"roads": [["NNNN", [0, 2, 1, 3], false], ["E", [0], false], ["W", [1], false], ["E", [2], false], ["W", [3], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Carry the downhill queue across the Golden Gate and clear the far bank.",
		"tip": "Leave room at the far tower", "skill": "quick_trips", "target": 26,
		"gold": [1340, 1180, 1680, 2260, 2540, 1850],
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
		"tip": "Clear the circle before feeding it", "skill": "longest_streak", "target": 14,
		"gold": [1990, 1290, 1870, 2020, 1760, 1920],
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
		"tip": "Catch the ferry wave before the hill", "skill": "wave_quick", "target": 4,
		"gold": [1570, 2160, 2780, 2000, 2600, 2610],
	},
	# 34 · Rotterdam
	{
		"name": "Rotterdam", "district": "Erasmusbrug", "country": "Netherlands",
		"location": Vector2(4.48, 51.92),
		"goal": 34, "left": false, "kind": "city", "feature": "cable", "rate": 6.5,
		"points": [[-6.6, 0, 0], [6.9, 0, 0], [0, 0, 0], [0, 0, 11.6], [6.9, 0, 12.5], [-6.6, 0, 10.9]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["N", [5, 0], false], ["N", [4, 1], false], ["S", [2, 3], false], ["E", [5, 3, 4], false]],
		"gates": [], "waves": [], "circle": -1, "water": null,
		"lesson": "Clear the quay and the two flanking streets before releasing the Erasmusbrug.",
		"tip": "Empty the far quay for the bridge", "skill": "nonstop", "target": 8,
		"gold": [550, 780, 880, 2340, 910, 990],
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
		"tip": "Keep gaps between the four fronds", "skill": "longest_streak", "target": 18,
		"gold": [1460, 1960, 2930, 2520, 2950, 2610],
	},
	# 36 · Mumbai
	{
		"pulse": "alternating", "name": "Mumbai", "district": "Bandra–Worli Sea Link", "country": "India",
		"location": Vector2(72.88, 19.07),
		"goal": 40, "left": true, "kind": "city", "feature": "cable", "rate": 7.2,
		"points": [[-9.55, 0, 0], [8.05, 0, 0], [0, 0, 0]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["T", [0, "E", 0, 1], false], ["T", [1, "W", 1, 1], false], ["N", [2], false]],
		"gates": [], "waves": [2, 3], "circle": -1, "water": null,
		"lesson": "Use the central crossing to make room between the two sea-link entrances.",
		"tip": "Alternate the two sea-link queues", "skill": "wave_quick", "target": 5,
		"gold": [1230, 1160, 1450, 1780, 1750, 1570],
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
		"tip": "Clear the island before the climb", "skill": "quick_trips", "target": 28,
		"gold": [1180, 1560, 1670, 2540, 2640, 1890],
	},
	# 38 · Auckland
	{
		"name": "Auckland", "district": "Harbour Bridge", "country": "New Zealand",
		"location": Vector2(174.76, -36.85),
		"goal": 44, "left": true, "kind": "city", "feature": "harbour", "rate": 8.4,
		"points": [[0, 0, 7.7], [0, 0, -11.6], [0, 0, 0]],
		"roads": [["N", [0, 2, 1], true], ["S", [1, 2, 0], true], ["N", [0, 2, 1], true], ["S", [1, 2, 0], true], ["E", [0], false], ["W", [1], false], ["E", [2], false]],
		"gates": [[0, 660, 0, "convert"]], "waves": [], "circle": -1, "water": null,
		"special": "reverse", "conversion": {"retire": [2], "open": [3], "alternate": []},
		"lesson": "Clear the extra lane at all three crossings before the barrier moves.",
		"tip": "Empty the extra lane before it closes", "skill": "nonstop", "target": 6,
		"gold": [790, 1120, 1480, 1050, 1350, 1720],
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
		"tip": "Leave a gap on the middle terrace", "skill": "wave_quick", "target": 3,
		"gold": [1120, 1040, 1240, 1790, 1920, 1210],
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
		"tip": "Clear the slope between both roads", "skill": "nonstop", "target": 7,
		"gold": [1090, 1450, 1840, 1880, 2500, 2350],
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
		"tip": "Drain the village before the train", "skill": "safe_closures", "target": 1,
		"gold": [1340, 1370, 1670, 1480, 1860, 1590],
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
		"tip": "Clear the bend before roadworks", "skill": "safe_closures", "target": 1,
		"gold": [1050, 1130, 1570, 1770, 1480, 1600],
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
		"tip": "Link valley and ridge on one green", "skill": "longest_streak", "target": 16,
		"gold": [880, 1310, 1780, 2190, 3000, 2170],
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
		"tip": "Keep the hairpin exit open", "skill": "nonstop", "target": 10,
		"gold": [1120, 1230, 1420, 3160, 1630, 1370],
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
		"tip": "Use the side street during boarding", "skill": "safe_closures", "target": 1,
		"gold": [650, 1030, 1460, 1290, 1530, 1450],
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
		"tip": "Go north between terminal waves", "skill": "wave_quick", "target": 5,
		"gold": [1610, 2330, 2370, 2250, 2740, 1940],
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
		"tip": "Clear the bend before the next wave", "skill": "nonstop", "target": 8,
		"gold": [1220, 1160, 1440, 2030, 1720, 1320],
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
		"tip": "Use westbound gaps between trams", "skill": "safe_closures", "target": 2,
		"gold": [940, 1100, 1280, 1240, 1440, 1340],
	},
	# 49 · Addis Ababa
	{
		"pulse": "station", "name": "Addis Ababa", "district": "Ayat–Tor Hayloch line", "country": "Ethiopia",
		"location": Vector2(38.70, 9.04),
		"goal": 40, "left": false, "kind": "city", "feature": "railstation", "rate": 6.4,
		"points": [[-8.05, 0, 0], [8.05, 0, 0], [0, 0, 0]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["T", [0, "E", 0, 1], false], ["N", [1], false], ["T", [2, "W", 1, 2], false]],
		"gates": [], "waves": [2], "circle": -1, "water": null,
		"lesson": "Drain the westbound receiver before the middle taxi ramp fills it again.",
		"tip": "Drain the taxi exit before pickups", "skill": "wave_quick", "target": 4,
		"gold": [790, 1070, 1330, 1220, 1580, 1320],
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
		"tip": "Clear the market before the train", "skill": "safe_closures", "target": 1,
		"gold": [1220, 1250, 1470, 1870, 2030, 1510],
	},
	# 51 · Port Campbell
	{
		"pulse": "coach", "name": "Port Campbell", "district": "Twelve Apostles coast", "country": "Australia",
		"location": Vector2(143.13, -38.70),
		"goal": 26, "left": true, "kind": "coast", "feature": "stacks", "rate": 6.2,
		"points": [[-8.05, 0, 0], [8.05, 0, 0], [0, 0, 0]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["T", [0, "E", 0, 1], false], ["T", [1, "W", 1, 1], false], ["T", [2, "W", 1, 2], false]],
		"gates": [], "waves": [2, 3], "circle": -1, "water": -9,
		"lesson": "Leave a gap for the westbound lookout turn when the parking waves return.",
		"tip": "Leave two spaces for the coach", "skill": "wave_quick", "target": 4,
		"gold": [720, 860, 1120, 1310, 1440, 1190],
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
		"tip": "Use gaps between highway waves", "skill": "wave_quick", "target": 5,
		"gold": [1560, 1560, 1420, 1960, 2650, 1650],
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
		"tip": "Clear the park turn before wildlife", "skill": "nonstop", "target": 4,
		"gold": [620, 890, 1090, 1450, 1300, 1260],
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
		"tip": "Use the lodge road during crossings", "skill": "safe_closures", "target": 1,
		"gold": [650, 860, 1130, 830, 990, 1240],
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
		"tip": "Empty both ends of the tunnel", "skill": "nonstop", "target": 15,
		"gold": [720, 940, 1210, 1120, 1090, 1320],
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
		"tip": "Drain the lower street before the hill", "skill": "longest_streak", "target": 13,
		"gold": [1100, 1100, 1360, 2270, 1350, 1300],
	},
	# 57 · New York
	{
		"name": "New York", "district": "Times Square", "country": "United States",
		"location": Vector2(-74.00, 40.72),
		"goal": 32, "left": false, "kind": "city", "feature": "times", "rate": 5.3,
		"points": [[0, 0, 7.6], [0, 0, 0], [0, 0, -7.6], [-5.9, 0, 7.6], [-5.9, 0, 0], [-5.9, 0, -7.6]],
		"roads": [["S", [2, 1, 0], false], ["E", [3, 0], false], ["W", [1, 4], false], ["E", [5, 2], false], ["N", [3, 4, 5], false]],
		"gates": [[1, 484, 175, "walk"]], "waves": [1, 3], "circle": -1, "water": null,
		"lesson": "Alternate the two avenues against the three crosstown streets.",
		"tip": "Watch for the Broadway crowd", "skill": "wave_quick", "target": 6,
		"gold": [1320, 980, 1400, 2340, 2390, 1470],
	},
	# 58 · Adelaide
	{
		"pulse": "stadium", "name": "Adelaide", "district": "Adelaide Oval", "country": "Australia",
		"location": Vector2(138.60, -34.93),
		"goal": 34, "left": true, "kind": "park", "feature": "oval", "rate": 6.3,
		"points": [[-8.05, 0, 0], [8.05, 0, 0], [0, 0, 0]],
		"roads": [["E", [0, 2, 1], true], ["W", [1, 2, 0], true], ["T", [0, "E", 0, 1], false], ["T", [1, "W", 1, 1], false], ["T", [2, "W", 1, 2], false]],
		"gates": [], "waves": [2, 3], "circle": -1, "water": null,
		"lesson": "Drain the westbound pickup block between stadium departure waves.",
		"tip": "Use the gap after each stadium wave", "skill": "wave_quick", "target": 5,
		"gold": [910, 1080, 1420, 1430, 1820, 1500],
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
		"tip": "Clear the slope down to the river", "skill": "quick_trips", "target": 25,
		"gold": [1470, 1680, 1950, 2130, 2780, 2210],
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
		"tip": "Serve side streets between waves", "skill": "wave_quick", "target": 6,
		"gold": [760, 1000, 1380, 2620, 1520, 1250],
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
		"tip": "Clear the return before arrivals", "skill": "wave_quick", "target": 4,
		"gold": [1190, 1210, 1180, 2780, 1610, 1150],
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
		"tip": "Empty the surface block before rerouting", "skill": "longest_streak", "target": 18,
		"gold": [1280, 1630, 1880, 3310, 3800, 2960],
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
		"tip": "Use the marina under the bridge", "skill": "nonstop", "target": 10,
		"gold": [700, 930, 1470, 1510, 1070, 1090],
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
		"tip": "Clear the far bank before the lift", "skill": "safe_closures", "target": 1,
		"gold": [810, 1160, 1510, 940, 1380, 1610],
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
		"tip": "Clear the town before the plane", "skill": "safe_closures", "target": 1,
		"gold": [1200, 1410, 1730, 1460, 1660, 1780],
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
		"tip": "Use the frontage between releases", "skill": "nonstop", "target": 12,
		"gold": [860, 1040, 1320, 1720, 1170, 1280],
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
		"tip": "Leave room for the tunnel diversion", "skill": "nonstop", "target": 12,
		"gold": [1310, 1640, 1840, 3330, 4030, 3140],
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
		"tip": "Clear the link before the next circle", "skill": "nonstop", "target": 15,
		"gold": [1010, 1370, 1500, 2060, 2140, 1650],
	},
] + preload("res://scripts/tour_expansion.gd").BOARDS

static func contains(board: int) -> bool:
	return board >= FIRST and board < FIRST + COUNT

static func data(board: int) -> Dictionary:
	return BOARDS[board - FIRST]

# Preserve the original IDs while sourcing every Tour field from its board.
static func append_field(legacy: Array, field: String) -> Array:
	for city in BOARDS:
		legacy.append(city.points.size() if field == "crossings" else city[field])
	return legacy
