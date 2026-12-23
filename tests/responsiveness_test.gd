extends SceneTree
## Render-callback latency with synthetic input on a desktop window.
## This intentionally does not claim physical touch-to-photon latency.

var game: Node3D
var down_times := PackedFloat64Array()
var grant_times := PackedFloat64Array()
var retry_times := PackedFloat64Array()
var failures := 0
var save_path := "user://gridlock-responsiveness-%d.cfg" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("_run")

func touch(position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = root.get_stretch_transform() * position
	event.pressed = pressed
	Input.parse_input_event(event)

func swipe_to(position: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = root.get_stretch_transform() * position
	Input.parse_input_event(event)

func p95(samples: PackedFloat64Array) -> float:
	if samples.is_empty():
		return 0.0
	samples.sort()
	return samples[ceili(samples.size() * 0.95) - 1]

func restore_fixture_focus() -> void:
	# A desktop focus change suspends the app intentionally. Restore the test
	# window's active state before sampling synthetic gameplay input.
	game.window_active = true
	game.set_process(true)
	game.set_physics_process(true)
	if game.suspended:
		game._resume()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Responsiveness test needs a rendered window")
		quit(1)
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.direct_run = true
	game.save_path = save_path
	root.add_child(game)
	root.grab_focus()
	await create_timer(0.5).timeout
	game.window_active = true
	if game.suspended:
		game._resume()
	game.sound_enabled = false
	game.haptics_enabled = false
	for trial in range(50):
		restore_fixture_focus()
		game._reset()
		var size: Vector2 = game.hud.size
		var x := 65.0 if trial % 2 == 0 else size.x - 65.0
		var start := Vector2(x, size.y - game.hud.safe_bottom - 110)
		await RenderingServer.frame_post_draw
		restore_fixture_focus()
		var down_at := Time.get_ticks_usec()
		touch(start, true)
		await RenderingServer.frame_post_draw
		if game.finger != 0 or game.suspended:
			failures += 1
		else:
			down_times.append((Time.get_ticks_usec() - down_at) / 1000.0)
		var grant_at := Time.get_ticks_usec()
		var forward := Vector2.UP * 36
		swipe_to(start + forward)
		await RenderingServer.frame_post_draw
		if not game.model.started:
			failures += 1
		else:
			grant_times.append((Time.get_ticks_usec() - grant_at) / 1000.0)
		touch(start + forward, false)
		await process_frame
	# Model loss fixture exercises the genuine retry gesture and first motion.
	for trial in range(10):
		restore_fixture_focus()
		game.model.failed_lane = 1
		game.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		restore_fixture_focus()
		var start: Vector2 = game.hud.action_rect("advance").get_center()
		touch(start, true)
		await RenderingServer.frame_post_draw
		var pressed_at := Time.get_ticks_usec()
		swipe_to(start + Vector2.UP * 36)
		var moved := false
		for frame in range(12):
			await RenderingServer.frame_post_draw
			if game.model.started and game.model.failed_lane < 0 and not game.model.lanes[Traffic.NORTH].is_empty():
				if game.model.lanes[Traffic.NORTH].front().front > game.model.stop_for(0) + 0.0001:
					moved = true
					break
		if moved:
			retry_times.append((Time.get_ticks_usec() - pressed_at) / 1000.0)
		else:
			failures += 1
		touch(start + Vector2.UP * 36, false)
		await process_frame
	var report := {
		"synthetic_down_samples": down_times.size(),
		"synthetic_grant_samples": grant_times.size(),
		"retry_samples": retry_times.size(),
		"down_to_frame_p95_ms": p95(down_times),
		"grant_to_frame_p95_ms": p95(grant_times),
		"retry_to_motion_p95_ms": p95(retry_times),
		"failures": failures,
		"viewport": str(root.get_visible_rect().size),
		"note": "Synthetic events to renderer callback on macOS, excluding hardware touch and screen scanout."
	}
	var directory := ProjectSettings.globalize_path("res://build/release-%s/verification" % ProjectSettings.get_setting("application/config/version"))
	DirAccess.make_dir_recursive_absolute(directory)
	var path := directory.path_join("responsiveness.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	print("Responsiveness: ", JSON.stringify(report))
	game.queue_free()
	game = null
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	call_deferred("quit", 1 if failures else 0)
