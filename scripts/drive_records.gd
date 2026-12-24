class_name DriveRecords
extends RefCounted
## Local progression alongside the existing score arrays.
const SCHEDULE_VERSION := 1
var score_bests_v2: Dictionary = {}
var score_bests: Dictionary = {}
var special_bests: Dictionary = {}
var clears: Dictionary = {}
var nonstop_bests: Dictionary = {}
var days: Dictionary = {}

static func key(level: int, difficulty: int, flow: bool) -> String:
	return "%d/%d/%d" % [level, difficulty, int(flow)]

func load_from(config: ConfigFile) -> void:
	for name in ["clears", "nonstop_bests", "days", "score_bests_v2"]:
		var value: Variant = config.get_value("drives", name, {})
		set(name, value.duplicate(true) if value is Dictionary else {})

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
		elif version == 2:
			score_bests_v2 = stored.duplicate(true)

func previous_best(level: int, difficulty: int, flow: bool) -> int:
	var value: Variant = score_bests_v2.get(key(level, difficulty, flow), 0)
	return maxi(0, value) if value is int else 0

func save_to(config: ConfigFile) -> void:
	config.set_value("drives", "special_version", SpecialShift.RULES_VERSION)
	config.set_value("drives", "special_bests", special_bests)
	config.set_value("drives", "score_version", Traffic.SCORE_VERSION)
	config.set_value("drives", "score_bests", score_bests)
	config.set_value("drives", "score_bests_v2", score_bests_v2)
	config.set_value("drives", "version", 1)
	config.set_value("drives", "clears", clears)
	config.set_value("drives", "nonstop_bests", nonstop_bests)
	config.set_value("drives", "days", days)

func has_clear(level: int) -> bool:
	return clears.get(str(level), false) == true

func nonstop_best(level: int, difficulty: int, flow: bool) -> int:
	var value: Variant = nonstop_bests.get(key(level, difficulty, flow), -1)
	return maxi(-1, value) if value is int else -1

func best(level: int, difficulty: int, flow: bool) -> int:
	var value: Variant = score_bests.get(key(level, difficulty, flow), 0)
	return maxi(0, value) if value is int else 0

func record_score(model: Traffic) -> void:
	if model.completed or model.goal() == 0:
		var record := key(model.level, model.difficulty, model.continuous_flow)
		score_bests[record] = maxi(best(model.level, model.difficulty, model.continuous_flow), model.score)

func record_clear(model: Traffic) -> void:
	clears[str(model.level)] = true
	if model.has_nonstop() or model.nonstop > 0:
		var record := key(model.level, model.difficulty, model.continuous_flow)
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

func daily_best(date: String, flow: bool) -> int:
	var entry: Variant = days.get(date, {})
	var value: Variant = entry.get("flow_score_v3" if flow else "score_v3", 0) if entry is Dictionary else 0
	return maxi(0, value) if value is int else 0

func classic_daily_best(date: String, flow: bool) -> int:
	var entry: Variant = days.get(date, {})
	if not entry is Dictionary:
		return 0
	var value: Variant = entry.get("flow_score_v2" if flow else "score_v2", 0)
	if not value is int or value <= 0:
		value = entry.get("flow_score" if flow else "score", 0)
	return maxi(0, value) if value is int else 0

func daily_cleared(date: String, flow: bool) -> bool:
	var entry: Variant = days.get(date, {})
	return entry is Dictionary and entry.get("flow_clear" if flow else "clear", false) == true

func daily_nonstop(date: String, flow: bool) -> int:
	var entry: Variant = days.get(date, {})
	var value: Variant = entry.get("flow_nonstop" if flow else "nonstop", -1) if entry is Dictionary else -1
	return maxi(-1, value) if value is int else -1

func record_daily(date: String, model: Traffic) -> void:
	var entry: Dictionary = days[date]
	if model.completed:
		entry["flow_score_v3" if model.continuous_flow else "score_v3"] = maxi(daily_best(date, model.continuous_flow), model.score)
		entry["flow_clear" if model.continuous_flow else "clear"] = true
		entry["flow_nonstop" if model.continuous_flow else "nonstop"] = maxi(daily_nonstop(date, model.continuous_flow), model.nonstop)

func stamp_count() -> int:
	var count := 0
	for entry in days.values():
		if entry is Dictionary and (entry.get("clear", false) == true or entry.get("flow_clear", false) == true):
			count += 1
	return count

func special_best(shift_key: String, mode: int) -> int:
	var value: Variant = special_bests.get("%s/%d" % [shift_key, mode], 0)
	return maxi(0, value) if value is int else 0

func record_special(shift: SpecialShift) -> void:
	if shift.completed:
		special_bests["%s/%d" % [shift.key, shift.difficulty]] = maxi(special_best(shift.key, shift.difficulty), shift.score)
