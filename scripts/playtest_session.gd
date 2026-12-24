class_name PlaytestSession
extends RefCounted
## Explicitly enabled local-only event log. No networking or player identifier.

var file: FileAccess
var path := ""
var run_number := 0
var run_open := false
var ready_ms := 0
var paused_ms := 0
var pause_start_ms := -1
var first_swipe_ms := -1
var accepted := 0
var rejected := 0
var releases := 0
var multi_swipes := 0
var last_release_tick := -1
var released_crossings: Array[int] = []
var previous_outcome := ""
var ended_active_ms := -1
var daily_date := ""
var green_choices := 0
var choice_at := -1

func _init(layout: String, custom_path: String = "", show_mastery: bool = true) -> void:
	var folder := "user://playtests"
	if custom_path.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		var stamp := Time.get_datetime_string_from_system(true).replace(":", "-")
		path = "%s/%s-%s-%d-%d.jsonl" % [folder, stamp, layout, OS.get_process_id(), Time.get_ticks_usec()]
	else:
		path = custom_path
	file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Playtest log unavailable: " + path)
		return
	_write({"type": "session", "layout": layout, "tuning": Traffic.TUNING_VERSION, "schema": 6, "score_version": Traffic.SCORE_VERSION, "mastery_visible": show_mastery})
	print("Playtest log: ", ProjectSettings.globalize_path(path))

func _write(record: Dictionary) -> void:
	if file == null:
		return
	file.store_line(JSON.stringify(record))
	file.flush()

func capture_choice() -> void:
	choice_at = _active_ms()

func begin_run(model: Traffic, reason: String = "launch", date: String = "") -> void:
	var choice_ms := (choice_at if choice_at >= 0 else _active_ms()) - ended_active_ms if ended_active_ms >= 0 else -1
	choice_at = -1
	var last := previous_outcome
	daily_date = date
	run_number += 1
	run_open = true
	ready_ms = Time.get_ticks_msec()
	paused_ms = 0
	pause_start_ms = -1
	first_swipe_ms = -1
	accepted = 0
	rejected = 0
	releases = 0
	last_release_tick = -1
	released_crossings.clear()
	multi_swipes = 0
	green_choices = 0
	previous_outcome = ""
	ended_active_ms = -1
	_record(model, {"type": "run_start", "start_reason": reason, "previous_run": run_number - 1, "previous_outcome": last, "choice_ms": choice_ms})

func _active_ms() -> int:
	var now := Time.get_ticks_msec()
	var current_pause := now - pause_start_ms if pause_start_ms >= 0 else 0
	return maxi(0, now - ready_ms - paused_ms - current_pause)

func _record(model: Traffic, record: Dictionary) -> void:
	record["run"] = run_number
	record["tick"] = model.tick
	record["seed"] = model.seed_value
	record["level"] = model.level + 1
	record["difficulty"] = model.difficulty
	record["continuous_flow"] = model.continuous_flow
	record["queue_overload"] = model.queue_overload
	record["daily_date"] = daily_date
	record["elapsed_ms"] = _active_ms()
	record["wall_ms"] = Time.get_ticks_msec() - ready_ms
	_write(record)

func gesture(model: Traffic, direction: int, outcome: String, source: String, crossings: int = 0, repeated := false) -> void:
	if not run_open:
		return
	if outcome == "accepted":
		accepted += 1
		green_choices += int(crossings == 0)
		multi_swipes += int(crossings > 1)
		if first_swipe_ms < 0:
			first_swipe_ms = _active_ms()
	else:
		rejected += 1
	_record(model, {"type": "gesture", "direction": direction, "outcome": outcome, "source": source, "crossings": crossings,
		"repeat": repeated, "target": model.green_direction, "actual": model.phase.current(model.tick),
		"pending": model.phase.pending, "buffered": model.phase.buffered, "switches": model.phase.switches,
		"amber_ticks": maxi(0, model.green_at - model.tick)})

func event(model: Traffic, value: Dictionary) -> void:
	if not run_open:
		return
	var record := value.duplicate()
	record["type"] = "traffic"
	if value.kind == "release":
		if model.continuous_flow and value.has("requested"):
			record.grant_ticks = value.tick - value.requested
		if not model.multi_lane():
			releases += 1
		else:
			if last_release_tick != model.tick:
				last_release_tick = model.tick
				released_crossings.clear()
			var crossing: int = value.crossing
			if crossing not in released_crossings:
				releases += 1
				released_crossings.append(crossing)
	_record(model, record)

func mark(model: Traffic, kind: String) -> void:
	if kind == "pause" and pause_start_ms < 0:
		pause_start_ms = Time.get_ticks_msec()
	elif kind == "resume" and pause_start_ms >= 0:
		paused_ms += Time.get_ticks_msec() - pause_start_ms
		pause_start_ms = -1
	if run_open:
		_record(model, {"type": kind})

func end_run(model: Traffic, reason: String) -> void:
	if not run_open:
		return
	_record(model, {
		"type": "run_end", "reason": reason, "score": model.score,
		"base_points": model.cleared * Traffic.CLEAR_POINTS, "wait_points": model.wait_points,
		"city_points": model.city.points, "recoveries":model.city.recoveries, "mode":model.city.mode,
		"longest_streak": model.longest_streak, "streak_points": model.streak_points,
		"nonstop_points": model.nonstop_points, "cleared_wait_ticks": model.cleared_wait_ticks,
		"wait_capped": model.wait_capped, "remaining_wait_ticks": model.remaining_wait_ticks(),
		"failed_lane": model.failed_lane, "overloaded": model.overloaded, "cleared": model.cleared, "first_swipe_ms": first_swipe_ms,
		"accepted": accepted, "rejected": rejected, "green_choices": green_choices, "nonstop": model.nonstop, "crossing_releases": releases, "multi_swipes": multi_swipes
	})
	previous_outcome = reason
	ended_active_ms = _active_ms() if reason in ["complete", "loss"] else -1
	run_open = false

func close() -> void:
	if file != null:
		file.close()
		file = null

func special_event(shift: SpecialShift, kind: String, detail: Dictionary) -> void:
	_write({"type": "special_" + kind, "special": shift.key, "rules": SpecialShift.RULES_VERSION,
		"seed": shift.seed_value, "difficulty": shift.difficulty, "tick": shift.tick, "detail": detail})
