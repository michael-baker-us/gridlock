extends SceneTree
## Input through the window event path and screenshots of every board.
var game: Node3D
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func foreground() -> void:
	if not game.window_active:
		game.window_active = true
		game.set_process(true)
		game.set_physics_process(true)
	if game.suspended:
		game._resume()

func swipe(at: Vector2, direction: Vector2) -> void:
	foreground()
	var transform := root.get_stretch_transform()
	var down := InputEventScreenTouch.new()
	down.pressed = true
	down.position = transform * at
	Input.parse_input_event(down)
	await process_frame
	var drag := InputEventScreenDrag.new()
	drag.position = transform * (at + direction * 36)
	Input.parse_input_event(drag)
	await process_frame
	var up := InputEventScreenTouch.new()
	up.position = drag.position
	Input.parse_input_event(up)
	await process_frame

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.direct_run = true
	var path := "user://gridlock-smoke-%d.cfg" % OS.get_process_id()
	game.save_path = path
	root.add_child(game)
	await process_frame
	root.grab_focus()
	await create_timer(0.45).timeout
	foreground()
	game.sound_enabled = false
	game.haptics_enabled = false
	for level in range(Traffic.LEVEL_COUNT):
		game.level = level
		game._reset()
		await process_frame
		foreground()
		var size: Vector2 = game.hud.size
		var x := 65.0 if OS.get_cmdline_user_args().has("--left-thumb") else size.x - 65.0
		var at := Vector2(x, size.y - game.hud.safe_bottom - 110)
		var visible := Rect2(Vector2(2, game.hud.safe_top + StreetLayout.top_margin(root) - 12), size - Vector2(4, game.hud.safe_top + StreetLayout.top_margin(root) - 12 + game.hud.safe_bottom + StreetLayout.bottom_margin() - 12))
		for lane in range(game.model.lane_count()):
			for segment in range(game.model.segment_count(lane)):
				var progress: float = game.model.stop_for(lane, segment) - game.model.capacity_for(lane, segment) * Traffic.UNIT
				var tail: Vector2 = game.hud.screen(lane, progress)
				var normal: Vector2 = game.hud.road_normal(lane, progress)
				var shoulder: float = game.hud.road_offset(lane, progress)
				check(visible.has_point(tail + normal * shoulder) and visible.has_point(tail - normal * shoulder), "Level %d approach fits view" % (level + 1))
		var heading := -1
		# Receiver lanes can start empty and rotated streets can start on
		# either axis. Track a lead car eligible for the gesture we send.
		var lead: Traffic.Vehicle
		var order := [Traffic.NORTH, Traffic.EAST, Traffic.SOUTH, Traffic.WEST]
		if level == 1:
			order = [Traffic.EAST, Traffic.NORTH, Traffic.SOUTH, Traffic.WEST]
		for candidate in order:
			for crossing in range(game.model.crossing_count()):
				var cars: Array = game.model.swipe_candidates(crossing, candidate)
				if not cars.is_empty():
					heading = candidate
					lead = cars.front()
					break
			if lead != null:
				break
		check(lead != null, "Level %d has a playable opening" % (level + 1))
		if lead == null:
			continue
		var stop: float = game.model.stop_for(lead.lane, lead.segment)
		var direction: Vector2 = game.hud.travel_direction(heading) if OS.get_cmdline_user_args().has("--projected-smoke") else game.CARDINALS[heading]
		await swipe(at, direction)
		check(game.model.started and game.model.commands.size() == 1, "Swipe starts level %d" % (level + 1))
		if level == 1:
			check(game.last_batch == 2, "Global swipe releases two junctions")
		for i in range(45):
			foreground()
			await physics_frame
		check(lead.front > stop, "Traffic visibly moves on level %d" % (level + 1))
		game._suspend()
		var before: int = game.model.tick
		for i in range(8):
			await physics_frame
		check(game.model.tick == before, "Pause freezes time")
		game._resume()
		game.model.failed_lane = 0
		game.model.failed_segment = 0
		await swipe(at, Vector2.UP)
		check(game.model.failed_lane < 0 and game.model.started and game.model.commands.size() == 1, "Swipe retries level %d" % (level + 1))
	game.queue_free()
	game = null
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Playable smoke: %d failures" % failures)
	call_deferred("quit", 1 if failures else 0)
