extends RefCounted
## Calendar challenges, local high scores and geographic collections.
const REGIONS := {
	"Europe":[21,29,32,34,37,41,44,63,64,65,68],
	"Africa":[24,30,42,46,49,54,59,60],
	"Asia":[23,35,36,40,43,48,50,61,67],
	"Oceania":[26,27,38,51,55,58],
	"North America":[25,31,33,45,53,56,57,66],
	"South America":[22,28,39,47,52,62],
}
const RIDES := ["Rally coupe","Safari wagon","City taxi","Surf wagon","Mountain 4×4","Festival cab"]
const LIVERIES := [["sport","ee4943","ffda35"],["safari","e5c783","804735"],["cab","ffc532","303949"],["wagon","3dbdaa","fff0b1"],["trail","157fc9","f2f7fb"],["cab","ab5ec7","f5dc59"]]
var stamps := {}
var ranks := {}
var personal := {}
var badges := {}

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
	return RIDES[index] if index >= 0 and collected(index) == REGIONS.values()[index].size() else ""

static func challenge(date: String, kind: String) -> Dictionary:
	var day := floori(Time.get_unix_time_from_datetime_string(date+"T00:00:00")/86400.0)
	var week := floori((day+3)/7.0)
	var stamp := kind + "/" + str(week)
	var board := 21+posmod(week*17,48)
	var title := "Weekly"
	if kind == "season":
		var month := int(date.substr(5,2))%12
		var year := int(date.left(4))+int(date.substr(5,2)=="12")
		var season := month/3
		title = ["Winter relay","Spring service","Summer surge","Autumn rush"][season]
		stamp = kind + "/%d/%d" % [year,season]
		board = [[53,43,37],[23,32,64],[22,51,58],[57,45,25]][season][year%3]
	return {"kind":kind,"level":board,"title":title,"id":stamp,"seed":1+posmod(stamp.hash(),2147483646)}

static func destination(seed_value: int, leg: int) -> int:
	# Shuffle all 47 remaining destinations before returning to Barcelona.
	var slot := leg%48
	if slot == 0: return 21
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value+leg/48*7919
	var deck := range(22,69)
	for i in range(deck.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var temp: int = deck[i]
		deck[i] = deck[j]
		deck[j] = temp
	return deck[slot-1]

func load_from(config: ConfigFile, clears: Dictionary) -> void:
	for field in ["stamps","ranks","personal","badges"]:
		var source: Variant = config.get_value("passport",field,{})
		set(field,source.duplicate(true) if source is Dictionary else {})
	for board in range(21,69):
		if clears.get(str(board),false) == true: stamps[str(board)] = true

func save_to(config: ConfigFile) -> void:
	for field in ["stamps","ranks","personal","badges"]:
		config.set_value("passport",field,get(field))

static func rules(m: Traffic) -> String:
	return "%d/%d/%d" % [m.difficulty,int(m.continuous_flow),int(m.queue_overload)]

static func ladder(m: Traffic, contest: String) -> String:
	return rules(m)+"/"+("road/%d"%m.level if contest.is_empty() else contest)

func finish(m: Traffic, contest: String, total: int, cars: int, recovery: int, date: String) -> void:
	if not m.tour.is_empty() and m.completed:
		stamps[str(m.level)] = true
		if not contest.is_empty(): badges[ladder(m,contest)] = true
	var bucket := rules(m)
	var stats: Array = personal.get(bucket,[0,0,0])
	personal[bucket] = [maxi(stats[0],m.longest_streak),maxi(stats[1],recovery),maxi(stats[2],cars)]
	if total <= 0 or (not m.completed and m.city.mode != "endless" and m.goal() != 0): return
	if m.city.mode == "mission" and not m.completed: return
	var key := ladder(m,contest)
	var board: Array = ranks.get(key,[])
	board.append([total,cars,date])
	board.sort_custom(func(a,b): return a[0]>b[0])
	if board.size()>5: board.resize(5)
	ranks[key] = board
