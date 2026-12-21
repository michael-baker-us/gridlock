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

func _init(layout: String, custom_path: String = "") -> void:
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
	_write({"type": "session", "layout": layout, "tuning": Traffic.TUNING_VERSION, "schema": 4})
	print("Playtest log: ", ProjectSettings.globalize_path(path))

func _write(record: Dictionary) -> void:
	if file == null:
		return
	file.store_line(JSON.stringify(record))
	file.flush()

func begin_run(model: Traffic) -> void:
	run_number += 1
	run_open = true
	ready_ms = Time.get_ticks_msec()
	paused_ms = 0
	pause_start_ms = -1
	first_swipe_ms = -1
	accepted = 0
	rejected = 0
	releases = 0
	multi_swipes = 0
	_record(model, {"type": "run_start"})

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
	record["elapsed_ms"] = _active_ms()
	record["wall_ms"] = Time.get_ticks_msec() - ready_ms
	_write(record)

func gesture(model: Traffic, direction: int, outcome: String, source: String, crossings: int = 0) -> void:
	if not run_open:
		return
	if outcome == "accepted":
		accepted += 1
		multi_swipes += int(crossings > 1)
		if first_swipe_ms < 0:
			first_swipe_ms = _active_ms()
	else:
		rejected += 1
	_record(model, {"type": "gesture", "direction": direction, "outcome": outcome, "source": source, "crossings": crossings})

func event(model: Traffic, value: Dictionary) -> void:
	if not run_open:
		return
	var record := value.duplicate()
	record["type"] = "traffic"
	if value.kind == "release":
		releases += 1
	_record(model, record)

func mark(model: Traffic, kind: String) -> void:
	if not run_open:
		return
	if kind == "pause" and pause_start_ms < 0:
		pause_start_ms = Time.get_ticks_msec()
	elif kind == "resume" and pause_start_ms >= 0:
		paused_ms += Time.get_ticks_msec() - pause_start_ms
		pause_start_ms = -1
	_record(model, {"type": kind})

func end_run(model: Traffic, reason: String) -> void:
	if not run_open:
		return
	_record(model, {
		"type": "run_end", "reason": reason, "score": model.score,
		"failed_lane": model.failed_lane, "overloaded": model.overloaded, "cleared": model.cleared, "first_swipe_ms": first_swipe_ms,
		"accepted": accepted, "rejected": rejected, "crossing_releases": releases, "multi_swipes": multi_swipes
	})
	run_open = false

func close() -> void:
	if file != null:
		file.close()
		file = null
