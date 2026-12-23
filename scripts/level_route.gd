class_name LevelRoute
extends RefCounted
## Campaign order uses stable board IDs. Traffic, scenery and scores use those IDs.

const PAGES := [
	[0, 1, 8, 9],
	[Traffic.MAPLE, Traffic.STATION, Traffic.GARAGE],
	[Traffic.HIGHWAY, Traffic.EXPRESS, Traffic.SKYWAY, Traffic.SPIRAL],
	[2, Traffic.TRAM, Traffic.RETURN_ROAD],
	[Traffic.INCIDENT, 5, 10, 4],
	[6, 3, 7],
]
const ORDER := [0, 1, 8, 9, Traffic.MAPLE, Traffic.STATION, Traffic.GARAGE,
	Traffic.HIGHWAY, Traffic.EXPRESS, Traffic.SKYWAY, Traffic.SPIRAL,
	2, Traffic.TRAM, Traffic.RETURN_ROAD, Traffic.INCIDENT, 5, 10, 4, 6, 3, 7]
const CHAPTERS := ["Basics", "Lanes", "Roads", "Timing", "Pressure", "Finals"]
const SAVE_VERSION := 1
const LESSONS := {
	0: "Learn the green phases",
	Traffic.MAPLE: "Opposing traffic shares a green",
	Traffic.STATION: "Make room for both turns",
	1: "Two crossings, one swipe",
	8: "Three linked crossings",
	9: "A sweeping road",
	Traffic.GARAGE: "Prepare for garage waves",
	Traffic.HIGHWAY: "Make room for the merge",
	Traffic.EXPRESS: "Watch the exit-bound cars",
	Traffic.SKYWAY: "Traffic above and below",
	Traffic.SPIRAL: "Two decks, one climbing route",
	2: "Your first roundabout",
	Traffic.TRAM: "Staggered tram crossings",
	Traffic.RETURN_ROAD: "Follow the turning convoy",
	Traffic.INCIDENT: "Clear a route for the tow",
	5: "Two synchronized rail gates",
	10: "Long curves into a rotary",
	4: "A lifting bridge",
	6: "Keep the tight circle moving",
	3: "The connected city grid",
	7: "Endless traffic",
}

static func page_count() -> int:
	return CHAPTERS.size() + WorldTour.SETS.size() * 2

static func page_of(board: int) -> int:
	if WorldTour.contains(board):
		return CHAPTERS.size() + (board - WorldTour.FIRST) / 3
	for page in range(PAGES.size()):
		if board in PAGES[page]:
			return page
	return 0

static func page_levels(page: int) -> Array:
	if page >= CHAPTERS.size():
		var start := WorldTour.FIRST + (page - CHAPTERS.size()) * 3
		return range(start, mini(start + 3, Traffic.LEVEL_COUNT))
	return PAGES[clampi(page, 0, PAGES.size() - 1)]

static func next_board(board: int) -> int:
	if WorldTour.contains(board):
		return board + 1 if board + 1 < Traffic.LEVEL_COUNT else -1
	var position := ORDER.find(board)
	return ORDER[position + 1] if position >= 0 and position + 1 < ORDER.size() else -1

static func track(board: int) -> int:
	if board < Traffic.ORIGINAL_LEVEL_COUNT:
		return 0
	if board < Traffic.CLASSIC_LEVEL_COUNT:
		return 1
	return -1

static func track_neighbor(board: int, direction: int) -> int:
	var group := track(board)
	if group < 0:
		return -1
	var position := ORDER.find(board) + direction
	while position >= 0 and position < ORDER.size():
		var candidate: int = ORDER[position]
		if track(candidate) == group:
			return candidate
		position += direction
	return -1

static func initial_access() -> Array[int]:
	var boards: Array[int] = [0, Traffic.ORIGINAL_LEVEL_COUNT]
	for board in range(Traffic.CLASSIC_LEVEL_COUNT, Traffic.LEVEL_COUNT):
		boards.append(board)
	return boards
