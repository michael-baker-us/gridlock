class_name DriveRecords
extends RefCounted
## Local progression alongside the existing score arrays.
const SCHEDULE_VERSION := 1
const Passport = preload("res://scripts/passport.gd")
var book := Passport.new()
var queue_overload := true
var score_bests_v3 := {}
var score_bests_v2: Dictionary = {}
var score_bests: Dictionary = {}
var special_bests: Dictionary = {}
var clears: Dictionary = {}
var nonstop_bests: Dictionary = {}
var days: Dictionary = {}
var skills: Dictionary = {}
var efficiency: Dictionary = {}

static func goal_text(board: int, progress := -1) -> String:
	var data := WorldTour.data(board)
	var count := str(data.target) if progress < 0 else "%d/%d" % [progress, data.target]
	match data.skill:
		"nonstop": return "%s Nonstop trips" % count
		"longest_streak": return "%s quick trips in a row" % count
		"wave_quick": return "%s quick trips on wave roads" % count
		"safe_closures": return "%s closures without red queues" % count
	return "%s trips under 2s stopped" % count

static func skill_met(model: Traffic) -> bool:
	return not model.tour.is_empty() and model.get(model.tour.skill) >= model.tour.target

static func gold(board: int, mode: int, flow: bool) -> int:
	return WorldTour.data(board).gold[mode + 3 * int(flow)]

func marks(board: int, mode: int, flow: bool) -> Array[bool]:
	return [has_clear(board), skills.get(str(board), false) == true,
		best(board, mode, flow) >= gold(board, mode, flow), best(board, 2, true) > 0 or best(board, 2, false) > 0]

func next_task(board: int, mode: int, flow: bool, unvisited: bool) -> int:
	var nearest := -1
	var distance := INF
	var origin: Vector2 = WorldTour.data(board).location
	for i in range(WorldTour.FIRST, Traffic.LEVEL_COUNT):
		if board == i: continue
		var collected := marks(i, mode, flow)
		if collected[0] and (unvisited or (collected[1] and collected[2])): continue
		var point: Vector2 = WorldTour.data(i).location
		var arc := sin(deg_to_rad(point.y)) * sin(deg_to_rad(origin.y)) + cos(deg_to_rad(point.y)) * cos(deg_to_rad(origin.y)) * cos(deg_to_rad(point.x-origin.x))
		if -arc < distance:
			distance = -arc
			nearest = i
	return nearest

static func key(level: int, difficulty: int, flow: bool) -> String:
	return "%d/%d/%d" % [level, difficulty, int(flow)]

func scoped(level: int, difficulty: int, flow: bool) -> String:
	return key(level,difficulty,flow) + ("" if queue_overload else "/grid")

func daily_field(field: String, flow: bool) -> String:
	return ("flow_" if flow else "") + field + ("" if queue_overload else "_grid")

func load_from(config: ConfigFile) -> void:
	for name in ["clears", "nonstop_bests", "days", "score_bests_v3", "score_bests_v2", "skills", "efficiency"]:
		var value: Variant = config.get_value("drives", name, {})
		set(name, value.duplicate(true) if value is Dictionary else {})

	book.load_from(config,clears)
	special_bests.clear()
	if config.get_value("drives", "special_version", 0) == SpecialShift.RULES_VERSION:
		var special_records: Variant = config.get_value("drives", "special_bests", {})
		if special_records is Dictionary:
			special_bests = special_records.duplicate(true)
	score_bests.clear()
	var version: Variant = config.get_value("drives", "score_version", 1)
	var stored: Variant = config.get_value("drives", "score_bests", {})
	if stored is Dictionary:
		if version == Traffic.SCORE_VERSION:
			score_bests = stored.duplicate(true)
		elif version == 3:
			score_bests_v3 = stored.duplicate(true)
		elif version == 2:
			score_bests_v2 = stored.duplicate(true)

func previous_best(level: int, difficulty: int, flow: bool) -> int:
	var old := key(level,difficulty,flow)
	var value: Variant = score_bests_v3.get(old,score_bests_v2.get(old,0))
	return maxi(0, value) if value is int else 0

func save_to(config: ConfigFile) -> void:
	book.save_to(config)
	config.set_value("drives","score_bests_v3",score_bests_v3)
	config.set_value("drives", "special_version", SpecialShift.RULES_VERSION)
	config.set_value("drives", "special_bests", special_bests)
	config.set_value("drives", "score_version", Traffic.SCORE_VERSION)
	config.set_value("drives", "score_bests", score_bests)
	config.set_value("drives", "score_bests_v2", score_bests_v2)
	config.set_value("drives", "version", 1)
	config.set_value("drives", "clears", clears)
	config.set_value("drives", "nonstop_bests", nonstop_bests)
	config.set_value("drives", "days", days)
	config.set_value("drives", "skills", skills)
	config.set_value("drives", "efficiency", efficiency)

func has_clear(level: int) -> bool:
	return clears.get(str(level), false) == true

func nonstop_best(level: int, difficulty: int, flow: bool) -> int:
	var value: Variant = nonstop_bests.get(scoped(level, difficulty, flow), -1)
	return maxi(-1, value) if value is int else -1

func best(level: int, difficulty: int, flow: bool) -> int:
	var value: Variant = score_bests.get(scoped(level, difficulty, flow), 0)
	return maxi(0, value) if value is int else 0

func record_score(model: Traffic) -> void:
	if model.completed or model.goal() == 0:
		queue_overload = model.queue_overload
		var record := scoped(model.level, model.difficulty, model.continuous_flow)
		score_bests[record] = maxi(best(model.level, model.difficulty, model.continuous_flow), model.score)

func record_clear(model: Traffic) -> void:
	clears[str(model.level)] = true
	if model.completed and skill_met(model): skills[str(model.level)] = true
	if model.has_nonstop() or model.nonstop > 0:
		queue_overload = model.queue_overload
		var record := scoped(model.level, model.difficulty, model.continuous_flow)
		nonstop_bests[record] = maxi(nonstop_best(model.level, model.difficulty, model.continuous_flow), model.nonstop)

func day(date: String, park_available: bool, bakery_available: bool) -> Dictionary:
	if not park_available:
		return {}
	var existing: Variant = days.get(date)
	if existing is Dictionary:
		var board: Variant = existing.get("level")
		var seed: Variant = existing.get("seed")
		if board is int and board in [1, 2] and (board == 1 or bakery_available) and seed is int and seed >= 0:
			return existing
	# Use the local calendar day with a pinned schedule. A previously
	# chosen day stays fixed even if another neighborhood is unlocked.
	var midnight := Time.get_unix_time_from_datetime_string(date + "T00:00:00")
	var ordinal := floori(float(midnight) / 86400.0)
	var entry := {"version": SCHEDULE_VERSION, "level": 1 + posmod(ordinal, 2) if bakery_available else 1,
		"seed": 1 + posmod(ordinal * 104729 + SCHEDULE_VERSION * 7919, 2147483646)}
	days[date] = entry
	return entry

func tour_day(date: String) -> Dictionary:
	var stamp := "tour/" + date
	var prior: Variant = days.get(stamp)
	if prior is Dictionary and prior.get("level") is int and WorldTour.contains(prior.level) and prior.get("seed") is int and prior.seed > 0:
		return prior
	var ordinal := floori(Time.get_unix_time_from_datetime_string(date + "T00:00:00") / 86400.0)
	# Coprime step visits each city once per complete rotation.
	var entry := {"version": 1, "level": WorldTour.FIRST + posmod(ordinal * 17, WorldTour.COUNT),
		"seed": 1 + posmod(ordinal * 104729 + 3769, 2147483646)}
	days[stamp] = entry
	return entry

func tour_week(date: String) -> Array[bool]:
	var midnight := Time.get_unix_time_from_datetime_string(date + "T00:00:00")
	var week: Array[bool] = []
	for ago in range(6, -1, -1):
		var stamp := "tour/" + Time.get_date_string_from_unix_time(midnight - 86400 * ago)
		week.append(daily_cleared(stamp, true) or daily_cleared(stamp, false))
	return week

func daily_best(date: String, flow: bool) -> int:
	var entry: Variant = days.get(date, {})
	var value: Variant = entry.get(daily_field("score_v4",flow), 0) if entry is Dictionary else 0
	return maxi(0, value) if value is int else 0

func classic_daily_best(date: String, flow: bool) -> int:
	var entry: Variant = days.get(date, {})
	if not entry is Dictionary:
		return 0
	var value: Variant = entry.get("flow_score_v3" if flow else "score_v3",entry.get("flow_score_v2" if flow else "score_v2",0))
	if not value is int or value <= 0:
		value = entry.get("flow_score" if flow else "score", 0)
	return maxi(0, value) if value is int else 0

func daily_cleared(date: String, flow: bool) -> bool:
	var entry: Variant = days.get(date, {})
	return entry is Dictionary and entry.get(daily_field("clear",flow), false) == true

func daily_nonstop(date: String, flow: bool) -> int:
	var entry: Variant = days.get(date, {})
	var value: Variant = entry.get(daily_field("nonstop",flow), -1) if entry is Dictionary else -1
	return maxi(-1, value) if value is int else -1

func record_daily(date: String, model: Traffic) -> void:
	queue_overload = model.queue_overload
	var entry: Dictionary = days[date]
	if model.completed:
		if skill_met(model): entry["skill"] = true
		entry[daily_field("score_v4",model.continuous_flow)] = maxi(daily_best(date, model.continuous_flow), model.score)
		entry[daily_field("clear",model.continuous_flow)] = true
		entry[daily_field("nonstop",model.continuous_flow)] = maxi(daily_nonstop(date, model.continuous_flow), model.nonstop)

func stamp_count() -> int:
	var count := 0
	for stamp in days:
		if str(stamp).begins_with("tour/"): continue
		var entry: Variant = days[stamp]
		if entry is Dictionary and (entry.get("clear", false) == true or entry.get("flow_clear", false) == true or entry.get("clear_grid",false)==true or entry.get("flow_clear_grid",false)==true):
			count += 1
	return count

func special_best(shift_key: String, mode: int) -> int:
	var value: Variant = special_bests.get("%s/%d" % [shift_key, mode], 0)
	return maxi(0, value) if value is int else 0

func record_special(shift: SpecialShift) -> void:
	if shift.completed:
		if shift.efficient(): efficiency["%s/%d" % [shift.key, shift.difficulty]] = true
		special_bests["%s/%d" % [shift.key, shift.difficulty]] = maxi(special_best(shift.key, shift.difficulty), shift.score)
