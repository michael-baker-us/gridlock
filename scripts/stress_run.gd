class_name StressRun
extends RefCounted
## Explicit release-build benchmark. No regular game or playtest data is used.

const WARMUP_MS := 3000
var duration_ms: int
var report_path: String
var start_ms := 0
var last_frame_us := 0
var first_frame_ms := -1
var scene_setup_ms := 0
var next_report_ms := 60000
var intervals := PackedFloat64Array()
var cooldown := 0
var retry_wait := 0
var losses := 0
var releases := 0
var total_score := 0
var peak_draw_calls := 0
var peak_objects := 0
var peak_video_memory := 0
var measured_physics_ticks := 0
var finished := false

func _init(seconds: int, path: String) -> void:
	duration_ms = seconds * 1000
	report_path = path
	start_ms = Time.get_ticks_msec()
	print("Stress run: %d seconds after %dms warm-up" % [seconds, WARMUP_MS])

func board_ready(setup_ms: int) -> void:
	scene_setup_ms = setup_ms
	start_ms = Time.get_ticks_msec()

func command(model: Traffic) -> int:
	if Time.get_ticks_msec() - start_ms >= WARMUP_MS:
		measured_physics_ticks += 1
	if model.failed_lane >= 0 or model.completed:
		retry_wait += 1
		if retry_wait >= 30:
			retry_wait = 0
			cooldown = 15
			return Traffic.NORTH
		return -1
	cooldown -= 1
	if cooldown > 0:
		return -1
	cooldown = 15
	return GapPolicy.choose(model)

func record_event(model: Traffic, value: Dictionary) -> void:
	if value.kind == "release":
		releases += 1
	elif value.kind == "loss" or value.kind == "complete":
		losses += int(value.kind == "loss")
		total_score += model.score

func frame(model: Traffic, viewport: Viewport) -> bool:
	if finished:
		return false
	var now_us := Time.get_ticks_usec()
	if first_frame_ms < 0:
		first_frame_ms = Time.get_ticks_msec()
	var elapsed := Time.get_ticks_msec() - start_ms - WARMUP_MS
	if elapsed >= 0:
		if last_frame_us > 0:
			intervals.append((now_us - last_frame_us) / 1000.0)
		peak_draw_calls = maxi(peak_draw_calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		peak_objects = maxi(peak_objects, int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
		peak_video_memory = maxi(peak_video_memory, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)))
		if elapsed >= next_report_ms:
			print("Stress progress: %ds, %d frames, %d jams, %d crossing releases" % [elapsed / 1000, intervals.size(), losses, releases])
			_write_report(model, viewport, elapsed, false)
			next_report_ms += 60000
		last_frame_us = now_us
	if elapsed < duration_ms:
		return false
	finished = true
	_write_report(model, viewport, elapsed, true)
	return true

func _write_report(model: Traffic, viewport: Viewport, elapsed: int, completed: bool) -> void:
	var ordered := intervals.duplicate()
	ordered.sort()
	var fast := 0
	for interval in ordered:
		if interval < 18.0:
			fast += 1
	var report := {
		"completed": completed,
		"duration_seconds": elapsed / 1000.0,
		"first_process_ms_since_engine_start": first_frame_ms,
		"scene_setup_ms": scene_setup_ms,
		"frames": ordered.size(),
		"median_frame_ms": _percentile(ordered, 0.5),
		"p95_frame_ms": _percentile(ordered, 0.95),
		"p99_frame_ms": _percentile(ordered, 0.99),
		"max_frame_ms": ordered[ordered.size() - 1] if not ordered.is_empty() else 0.0,
		"percent_below_18_ms": fast * 100.0 / maxf(ordered.size(), 1),
		"physics_ticks": measured_physics_ticks,
		"losses": losses,
		"crossing_releases": releases,
		"cleared_score": total_score + (model.score if model.failed_lane < 0 and not model.completed else 0),
		"peak_draw_calls": peak_draw_calls,
		"peak_objects": peak_objects,
		"peak_video_memory_bytes": peak_video_memory,
		"renderer": RenderingServer.get_current_rendering_method(),
		"platform": OS.get_name(),
		"cpu": OS.get_processor_name(),
		"viewport": str(viewport.get_visible_rect().size),
		"tuning": Traffic.TUNING_VERSION,
		"difficulty": model.difficulty,
		"continuous_flow": model.continuous_flow
	}
	var json := JSON.stringify(report, "\t")
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file != null:
		file.store_string(json)
		file.close()
	if completed:
		print("Stress report: ", report_path, "\n", json)

func finish_partial(model: Traffic, viewport: Viewport) -> void:
	if not finished:
		_write_report(model, viewport, maxi(0, Time.get_ticks_msec() - start_ms - WARMUP_MS), false)
		finished = true

func _percentile(ordered: PackedFloat64Array, fraction: float) -> float:
	if ordered.is_empty():
		return 0.0
	return ordered[clampi(ceili(ordered.size() * fraction) - 1, 0, ordered.size() - 1)]
