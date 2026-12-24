extends RefCounted
## Calendar challenges, local high scores and geographic collections.
const REGIONS := {
	"Europe":[21,29,32,34,37,41,44,63,64,65,68, 69, 76, 77, 78, 87, 88, 89, 90, 91, 92, 105, 117],
	"Africa":[24,30,42,46,49,54,59,60, 99, 100, 101, 102, 103, 104],
	"Asia":[23,35,36,40,43,48,50,61,67, 70, 71, 74, 81, 82, 83, 84, 85, 86, 107, 108, 109, 118, 119],
	"Oceania":[26,27,38,51,55,58, 75, 110, 116],
	"North America":[25,31,33,45,53,56,57,66, 72, 79, 80, 93, 94, 95, 96, 97, 98, 106, 120],
	"South America":[22,28,39,47,52,62, 73, 111, 112, 113, 114, 115],
}
const RIDES := ["Rally coupe","Safari wagon","City taxi","Surf wagon","Mountain 4×4","Festival cab"]
const LIVERIES := [["sport","ee4943","ffda35"],["safari","e5c783","804735"],["cab","ffc532","303949"],["wagon","3dbdaa","fff0b1"],["trail","157fc9","f2f7fb"],["cab","ab5ec7","f5dc59"]]
var stamps := {}
var legacy_rides := {}
var ranks := {}
var personal := {}
var badges := {}
var medals := {}
var ghosts := {}
var themes := {}
var theme := -1
const PAINTS := ["Frost", "Blossom", "Citrus", "Copper"]
const COLORS := [Color("#92e3ff"),Color("#f697ba"),Color("#ffd354"),Color("#ed8751")]

static func clock(ticks: int) -> String:
	return "%d:%02d.%d" % [ticks/3600, ticks/60%60, ticks/6%10]

static func rally_stop(first: int, leg: int) -> int:
	return WorldTour.FIRST + posmod(first-WorldTour.FIRST + leg*19, WorldTour.COUNT)

static func season_index(date: String) -> int:
	return (int(date.substr(5,2))%12)/3

func next_theme() -> void:
	for step in 5:
		theme = (theme+2)%5 - 1
		if theme == -1 or themes.has(str(theme)): break

func award(m: Traffic) -> void:
	if not m.completed or m.tour.is_empty(): return
	var key := str(m.level)
	stamps[key] = true
	# A medal can be earned on a different visit from the other two.
	var earned := int(m.longest_streak >= 6) | (int(m.quick_trips*5 >= m.cleared*3) << 1) | (int(m.city.priority > 0) << 2)
	medals[key] = int(medals.get(key,0)) | earned

func medal_count(level: int) -> int:
	var bits := int(medals.get(str(level),0))
	return (bits&1) + ((bits>>1)&1) + ((bits>>2)&1)


static func region(board: int) -> int:
	for i in REGIONS.size():
		if board in REGIONS.values()[i]: return i
	return -1

func collected(index: int) -> int:
	var count := 0
	for board in REGIONS.values()[index]:
		count += int(stamps.has(str(board)))
	return count

func ride(board: int) -> String:
	var index := region(board)
	return RIDES[index] if index >= 0 and unlocked(index) else ""

func unlocked(index: int) -> bool:
	return legacy_rides.has(RIDES[index]) or collected(index) == REGIONS.values()[index].size()

# Each page is identified by its first board, even in a long region.
static func pages() -> Array[int]:
	var starts: Array[int] = []
	for region_boards in REGIONS.values():
		for offset in range(0, region_boards.size(), 4):
			starts.append(region_boards[offset])
	return starts

static func page_for(board: int) -> int:
	var index := region(board)
	if index < 0: return WorldTour.FIRST
	var ids: Array = REGIONS.values()[index]
	return ids[ids.find(board) / 4 * 4]

static func challenge(date: String, kind: String) -> Dictionary:
	var day := floori(Time.get_unix_time_from_datetime_string(date+"T00:00:00")/86400.0)
	var week := floori((day+3)/7.0)
	var stamp := kind + "/" + str(week)
	var board := WorldTour.FIRST + posmod(week * 17, WorldTour.COUNT)
	var title := "Weekly rally"
	if kind == "week": stamp = "rally/" + str(week)
	if kind == "season":
		var month := int(date.substr(5,2))%12
		var year := int(date.left(4))+int(date.substr(5,2)=="12")
		var season := month/3
		title = ["Winter relay","Spring service","Summer surge","Autumn rush"][season]
		stamp = kind + "/%d/%d" % [year,season]
		board = [[53,43,37],[23,32,64],[22,51,58],[57,45,25]][season][year%3]
	return {"kind":kind,"level":board,"title":title,"id":stamp,"seed":1+posmod(stamp.hash(),2147483646)}

static func destination(seed_value: int, leg: int) -> int:
	# Shuffle the remaining destinations before returning to Barcelona.
	var slot := leg % WorldTour.COUNT
	if slot == 0: return 21
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value+leg / WorldTour.COUNT*7919
	var deck := range(WorldTour.FIRST + 1, Traffic.LEVEL_COUNT)
	for i in range(deck.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var temp: int = deck[i]
		deck[i] = deck[j]
		deck[j] = temp
	return deck[slot-1]

func load_from(config: ConfigFile, clears: Dictionary) -> void:
	for field in ["stamps","ranks","personal","badges","medals","ghosts","themes"]:
		var source: Variant = config.get_value("passport",field,{})
		set(field,source.duplicate(true) if source is Dictionary else {})
	for key in ghosts.keys():
		var samples: Variant = ghosts[key]
		if not samples is Array or samples.size() > 600 or not samples.all(func(value): return value is int and value >= 0):
			ghosts.erase(key)
	for key in medals.keys():
		if not medals[key] is int or medals[key] not in range(8):
			medals.erase(key)
	for key in themes.keys():
		if not themes[key] is bool or not themes[key]: themes.erase(key)
	var stored: Variant = config.get_value("passport","theme",-1)
	theme = stored if stored is int and stored in range(4) and themes.has(str(stored)) else -1
	for board in range(WorldTour.FIRST, Traffic.LEVEL_COUNT):
		if clears.get(str(board),false) == true: stamps[str(board)] = true

	# Keep vehicles earned before the regions expanded. Never infer a legacy
	# unlock from a partial collection saved by a new player.
	legacy_rides = {}
	if not config.has_section_key("passport","legacy_rides"):
		for i in REGIONS.size():
			var earned := true
			for board in REGIONS.values()[i]:
				if board < 69 and not stamps.has(str(board)): earned = false
			if earned: legacy_rides[RIDES[i]] = true
	else:
		var saved: Variant = config.get_value("passport","legacy_rides")
		if saved is Dictionary: legacy_rides = saved.duplicate()

func save_to(config: ConfigFile) -> void:
	config.set_value("passport","legacy_rides",legacy_rides)
	config.set_value("passport","theme",theme)
	for field in ["stamps","ranks","personal","badges","medals","ghosts","themes"]:
		config.set_value("passport",field,get(field))

static func rules(m: Traffic) -> String:
	return "%d/%d/%d" % [m.difficulty,int(m.continuous_flow),int(m.queue_overload)]

static func ladder(m: Traffic, contest: String) -> String:
	return rules(m)+"/"+("road/%d"%m.level if contest.is_empty() else contest)

func finish(m: Traffic, contest: String, total: int, cars: int, recovery: int, date: String) -> void:
	award(m)
	if m.completed and not contest.is_empty():
		badges[ladder(m,contest)] = true
		if m.city.mode == "season":
			var index := int(contest.get_slice("/",2))
			if not themes.has(str(index)):
				themes[str(index)] = true
				theme = index
	var bucket := rules(m)
	var stats: Array = personal.get(bucket,[0,0,0])
	personal[bucket] = [maxi(stats[0],m.longest_streak),maxi(stats[1],recovery),maxi(stats[2],cars)]
	var survival := m.city.mode == "survival"
	if not survival and total <= 0: return
	if not m.completed and m.city.mode != "endless" and not survival and (m.goal() != 0 or m.city.mode in ["mission","trial"]): return
	var key := ladder(m,contest)
	var board: Array = ranks.get(key,[])
	if contest.is_empty() and not m.tour.is_empty() and (board.is_empty() or total > board[0][0]):
		ghosts[key] = m.city.splits.duplicate()
	if survival:
		board.append([m.tick,cars,date,total])
		board.sort_custom(func(a,b): return a[0]>b[0] or (a[0]==b[0] and a[3]>b[3]))
	else:
		board.append([total,cars,date])
		board.sort_custom(func(a,b): return a[0]>b[0])
	if board.size()>5: board.resize(5)
	ranks[key] = board
