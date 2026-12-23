extends SceneTree
## All four cardinal and projected directions, left/right thumb origins,
## global release, level transitions and saved unlocks.
var game: Node3D
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)

func touch(at: Vector2, id: int, pressed: bool, cancelled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.index = id
	event.pressed = pressed
	event.canceled = cancelled
	game._input(event)

func drag(at: Vector2, id: int) -> void:
	var event := InputEventScreenDrag.new()
	event.position = at
	event.index = id
	game._input(event)

func swipe(at: Vector2, movement: Vector2) -> void:
	touch(at, 0, true)
	drag(at + movement, 0)
	touch(at + movement, 0, false)

func tap(at: Vector2) -> void:
	touch(at, 0, true)
	touch(at, 0, false)

func settings() -> void:
	tap(game.hud.action_rect("special_settings" if game.special != null else "settings").get_center())
	check(game.menu == "settings", "Settings is reachable from pause")

func apply_settings() -> void:
	var action := "special_apply" if game.special != null else "apply"
	if not game.hud.action_rect(action).has_area():
		action = "dismiss"
	tap(game.hud.action_rect(action).get_center())

func neighborhoods(page: int) -> void:
	tap(game.hud.action_rect("leave_daily" if not game.daily_date.is_empty() else "neighborhoods").get_center())
	if page >= LevelRoute.CHAPTERS.size():
		if not game.hud.menus.map_visible():
			tap(game.hud.action_rect("world_map").get_center())
		tap(game.hud.action_rect("world_list").get_center())
	elif game.menu_page >= LevelRoute.CHAPTERS.size():
		tap(game.hud.action_rect("page_0").get_center())
	for step in range(LevelRoute.page_count()):
		if game.menu_page == page: return
		var next: int = game.menu_page + (1 if page > game.menu_page else -1)
		var button: Rect2 = game.hud.action_rect("page_%d" % next)
		if not button.has_area(): break
		tap(button.get_center())
	check(false, "Could not reach level page %d from %d" % [page, game.menu_page])

func fresh(level: int) -> void:
	game.level = level
	game._reset()
	game.model.due.fill(999999)

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.direct_run = true
	game.save_path = "user://gridlock-global-interaction-test-%d.cfg" % OS.get_process_id()
	root.add_child(game)
	await process_frame
	game.sound_enabled = false
	game.haptics_enabled = false
	game.window_active = true
	game.suspended = false
	game.difficulty = ArrivalDirector.Difficulty.NORMAL
	game.continuous_flow = false
	fresh(2)
	for resolution in [Vector2i(375, 667), Vector2i(430, 932)]:
		root.size = resolution
		await process_frame
		game._update_safe_area()
		fresh(2)
		var pause_button: Vector2 = game.hud.pause_rect().get_center()
		touch(pause_button, 0, true)
		touch(pause_button, 0, false)
		check(game.suspended and game.model.commands.is_empty(), "Pause is a confirmed tap")
		var sound_button: Vector2 = game.hud.action_rect("sound").get_center()
		touch(sound_button, 0, true)
		drag(sound_button + Vector2.RIGHT * 40, 0)
		touch(sound_button, 0, false)
		check(not game.sound_enabled and game.model.commands.is_empty() and game.suspended, "Dragging a pause control does not toggle or release")
		tap(sound_button)
		check(game.sound_enabled, "Pause sound control enables sound")
		tap(sound_button)
		check(not game.sound_enabled and game.audio.voices.all(func(voice): return voice.stream == null), "Sound control immediately stops all active cues")
		var sound_config := ConfigFile.new()
		check(sound_config.load(game.save_path) == OK and sound_config.get_value("settings", "sound") == false, "Mute preference persists immediately")
		game._suspend()
		settings()
		var setting: Vector2 = game.hud.action_rect("sound").get_center()
		touch(setting, 0, true)
		touch(setting, 0, false)
		check(game.sound_enabled, "Pause menu shares speaker button setting")
		touch(setting, 0, true)
		touch(setting, 0, false)
		game._resume()
		check(not game.sound_enabled, "Sound stays muted after resuming")
		game._suspend()
		settings()
		var flow_toggle: Vector2 = game.hud.action_rect("continuous").get_center()
		check(not game.hud.action_rect("continuous").intersects(game.hud.action_rect("sound")) and game.hud.action_rect("dismiss").end.y < game.hud.size.y, "All pause controls fit the portrait viewport")
		touch(flow_toggle, 0, true)
		touch(flow_toggle, 0, false)
		check(not game.continuous_flow and game.pending_flow, "Flow setting is staged")
		apply_settings()
		check(game.continuous_flow and game.model.continuous_flow and game.model.green_direction < 0 and game.suspended, "Flow toggle starts a fresh paused board")
		game._resume()
		swipe(Vector2(65, game.hud.size.y * 0.6), Vector2.RIGHT * 40)
		check(game.model.green_direction == Traffic.EAST and game.model.commands.size() == 1, "Thumb swipe selects the green light")
		game.model.started = true
		game.model.cleared = game.model.goal()
		game.model.score = game.model.cleared * 20
		game._physics_process(Traffic.DT)
		game._suspend()
		var flow_score: int = game.records.best(2, 0, true)
		var previous_light: int = game.model.green_direction
		var previous_tick: int = game.model.tick
		for frame in range(60):
			game._physics_process(Traffic.DT)
		check(game.model.tick == previous_tick and game.model.green_direction == previous_light, "Pause freezes the selected light and traffic")
		game.continuous_flow = false
		game.records.score_bests.clear()
		game._load()
		check(game.continuous_flow and game.records.best(2, 0, true) == flow_score, "Flow mode and its best scores persist")
		settings()
		tap(game.hud.action_rect("single").get_center())
		apply_settings()
		check(not game.continuous_flow and not game.model.continuous_flow and game.model.green_direction < 0 and game.best == game.records.best(2, 0, false), "Turning off continuous flow restores the separate single-release record")
		game._resume()
		game._unlock_level(2)
		game.records.score_bests[DriveRecords.key(2, 0, false)] = 700
		game.records.score_bests[DriveRecords.key(2, 1, false)] = 1060
		game.records.score_bests[DriveRecords.key(2, 2, false)] = 1400
		fresh(2)
		swipe(Vector2(65, game.hud.size.y * 0.6), Vector2.RIGHT * 40)
		game._suspend()
		settings()
		var busy: Vector2 = game.hud.action_rect("difficulty_%d" % ArrivalDirector.Difficulty.BUSY).get_center()
		touch(busy, 0, true)
		touch(busy, 0, false)
		apply_settings()
		check(game.difficulty == ArrivalDirector.Difficulty.BUSY and game.model.difficulty == game.difficulty and game.suspended and not game.model.started and game.model.commands.is_empty(), "Changing traffic difficulty restarts the same board while paused")
		check(game.best == 1060 and game.model.goal() == 53, "Busy has its own best and higher target")
		var current_seed: int = game.model.seed_value
		settings()
		touch(busy, 0, true)
		touch(busy, 0, false)
		apply_settings()
		check(game.model.seed_value == current_seed, "Selecting the current difficulty keeps the run")
		game._resume()
		game.model.started = true
		game.model.score = 1100
		game.model.cleared = 52
		game._physics_process(Traffic.DT)
		check(game.records.best(2, 1, false) == 1060, "Unfinished finite drive cannot replace a completed record")
		game.model.cleared = game.model.goal()
		game.model.score = 1110
		game._physics_process(Traffic.DT)
		check(game.records.best(2, 1, false) == 1110 and game.records.best(2, 0, false) == 700, "Completed best is stored within its difficulty")
		game._suspend()
		settings()
		var rush: Vector2 = game.hud.action_rect("difficulty_%d" % ArrivalDirector.Difficulty.RUSH_HOUR).get_center()
		touch(rush, 0, true)
		touch(rush, 0, false)
		apply_settings()
		check(game.model.goal() == 70 and game.best == 1400 and game.suspended, "Rush Hour doubles the finite target and has its own record")
		game.difficulty = ArrivalDirector.Difficulty.NORMAL
		game.records.score_bests.clear()
		game._load()
		check(game.difficulty == ArrivalDirector.Difficulty.RUSH_HOUR and game.records.best(2, 1, false) == 1110 and game.records.best(2, 0, false) == 700 and game.records.best(2, 2, false) == 1400, "Difficulty and separate best scores survive loading")
		settings()
		var normal: Vector2 = game.hud.action_rect("difficulty_%d" % ArrivalDirector.Difficulty.NORMAL).get_center()
		touch(normal, 0, true)
		touch(normal, 0, false)
		apply_settings()
		check(game.model.difficulty == ArrivalDirector.Difficulty.NORMAL and game.best == 700 and game.model.goal() == 35, "Returning to Normal restores its target and record")
		game._resume()
		for heading in range(4):
			for index in range(100):
				fresh(2)
				var size: Vector2 = game.hud.size
				var x := 65.0 if index % 2 == 0 else size.x - 65.0
				var at := Vector2(x, size.y * (0.47 + (index % 4) * 0.10))
				if index % 10 == 0:
					at = game.hud.junction(index % 3)
				var direction: Vector2 = game.hud.travel_direction(heading) if index % 3 == 0 else game.CARDINALS[heading]
				var movement := direction.rotated(deg_to_rad(-8.0 + index % 17)) * (28 + index % 10)
				swipe(at, movement)
				check(game.model.commands.size() == 1 and game.model.commands.back().y == heading, "Anywhere direction %d at %s stroke %d" % [heading, resolution, index])
	# Real swipes in default Flow mode should highlight both opposing
	# approaches while a single gesture reserves both disjoint crossings.
	game.continuous_flow = true
	for heading in range(Traffic.DIRECTIONS.size()):
		fresh(3)
		var at := Vector2(65, game.hud.size.y * 0.6)
		swipe(at, game.CARDINALS[heading] * 40)
		check(game.model.continuous_flow and game.model.is_green(heading) and game.model.is_green(Traffic.OPPOSITE[heading]), "Either swipe selects its entire phase")
		check(game.last_batch == 2 and game.model.commands.size() == 1 and game.ring_pulses.count(1.0) == 2, "Two parallel approaches move with one swipe and both pulse")
		for lane in range(game.model.lane_count()):
			var should_move := Traffic.same_phase(heading, game.model.roads[lane].direction)
			check(game.model.lanes[lane].front().granted == should_move, "Only the two green directions are released")
	game.continuous_flow = false
	# Staggered geometry keeps the familiar four swipe directions, even
	# when a player follows the painted axis of an angled approach.
	for level in [8, 9, 10]:
		fresh(level)
		for lane in range(game.model.lane_count()):
			for segment in range(game.model.segment_count(lane)):
				var progress: float = game.model.stop_for(lane, segment)
				var projected: Vector2 = game.hud.road_direction(lane, progress)
				check(game._direction_for_swipe(projected) == game.model.roads[lane].direction, "Skewed road retains its intended global swipe")
	fresh(1)
	game.learned_multi = false
	check(game.hud._multi_hint() == Vector2i(Traffic.EAST, 2), "Opening tutorial identifies the available shared right swipe")
	var size: Vector2 = game.hud.size
	var a := Vector2(size.x - 65, size.y - 125)
	var b := Vector2(65, size.y * 0.55)
	swipe(a, Vector2.RIGHT * 40)
	check(game.model.commands.size() == 1 and game.last_batch == 2 and game.ring_pulses[0] > 0 and game.ring_pulses[1] > 0, "One thumb releases both crossings with independent feedback")
	check(game.learned_multi and game.hud._multi_hint().x < 0, "Shared swipe completes the tutorial cue")
	# Use the same comfortable screen origin to feed and release a curved
	# intersection, including a global swipe through two linked crossings.
	fresh(2)
	game.learned_roundabout = false
	swipe(a, Vector2.RIGHT * 40)
	for i in range(170):
		game.model.step()
	game.model._admit(1, 1, true)
	swipe(a, Vector2.RIGHT * 40)
	check(game.last_batch == 2 and game.model.owners[game.model.roundabout].lane == 1, "Global right swipe releases the controlled circle and upstream traffic")
	check(game.learned_roundabout and game.ring_pulses[game.model.roundabout] > 0, "Roundabout tutorial records the first true release")
	fresh(3)
	touch(a, 0, true)
	touch(b, 1, true)
	drag(b + Vector2.UP * 40, 1)
	check(game.model.commands.is_empty(), "Second finger cannot grant")
	drag(a + Vector2.UP * 40, 0)
	drag(game.hud.junction(2), 0)
	touch(b, 1, false)
	touch(b, 0, false)
	check(game.model.commands.size() == 1 and game.last_batch == 1, "One long swipe releases northbound Downtown traffic exactly once")
	fresh(0)
	swipe(a, Vector2.UP * 12)
	touch(a, 0, true)
	touch(a, 0, false)
	touch(a, 0, true)
	touch(a + Vector2.UP * 40, 0, false, true)
	check(game.model.commands.is_empty(), "Short, tap and canceled gestures do not send")
	touch(a, 0, true)
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var before: int = game.model.tick
	for i in range(180):
		game._physics_process(Traffic.DT)
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game._resume()
	drag(a + Vector2.UP * 40, 0)
	check(game.model.tick == before and game.model.commands.is_empty(), "Interruption freezes time and discards stale touch")
	game.model.failed_lane = 1
	game.model.failed_segment = 0
	swipe(a, Vector2.UP * 40)
	check(game.model.failed_lane < 0 and game.model.started and game.model.commands.size() == 1, "Swipe up retries current level")
	game.model.cleared = game.model.goal()
	game.model.score = game.model.cleared * 10
	game._physics_process(Traffic.DT)
	check(game.model.completed and game.level_available(1), "Completion unlocks next level")
	swipe(a, Vector2.UP * 40)
	check(game.level == 1 and game.model.crossing_count() == 2 and game.model.started, "Swipe advances into next level and sends")
	game._suspend()
	game._select_level(0)
	check(game.level == 0 and not game.suspended and not game.model.started, "Unlocked level can replay from pause")
	game._suspend()
	settings()
	var rush_button: Vector2 = game.hud.action_rect("difficulty_%d" % ArrivalDirector.Difficulty.RUSH_HOUR).get_center()
	touch(rush_button, 0, true)
	touch(rush_button, 0, false)
	apply_settings()
	game.available_levels = LevelRoute.initial_access()
	game._resume()
	swipe(a, Vector2.UP * 40)
	game.model.cleared = game.model.goal()
	game.model.score = game.model.cleared * 10
	game._physics_process(Traffic.DT)
	check(game.model.completed and game.level_available(1) and not game.level_available(2) and game.records.best(0, 2, game.continuous_flow) >= 240, "Rush Hour completion unlocks the next original level and saves its record")
	swipe(a, Vector2.UP * 40)
	check(game.level == 1 and game.model.difficulty == ArrivalDirector.Difficulty.RUSH_HOUR and game.model.goal() == 44, "Next level keeps the selected difficulty")
	var config := ConfigFile.new()
	config.set_value("player", "best", 510)
	config.set_value("settings", "sound", false)
	config.set_value("settings", "haptics", "invalid")
	config.save(game.save_path)
	game.level_bests.fill(0)
	game._load()
	check(not game.sound_enabled and game.haptics_enabled and game.level == 0 and game.difficulty == ArrivalDirector.Difficulty.NORMAL and game.continuous_flow, "Old saves without a control setting default to Continuous Flow")
	game.level_bests[0] = 120
	game._unlock_level(1)
	game._unlock_level(2)
	game.level = 2
	game.learned_directions = 15
	game.learned_multi = true
	game.learned_roundabout = true
	game._save()
	var loaded := ConfigFile.new()
	check(loaded.load(game.save_path) == OK and loaded.get_value("player", "level_bests")[0] == 120 and 2 in loaded.get_value("player", "available_levels") and loaded.get_value("player", "selected_level") == 2 and loaded.get_value("player", "best") == 510 and loaded.get_value("player", "learned_multi") == true and loaded.get_value("player", "learned_roundabout") == true, "Atomic save preserves progress and legacy record")
	check(not FileAccess.file_exists(game.save_path + ".%d.tmp" % OS.get_process_id()), "No partial save left")
	# Existing four-level saves retain their original records. A Downtown
	# high score that satisfies the new target unlocks Harbor Drawbridge.
	var prior := ConfigFile.new()
	prior.set_value("player", "level_bests", [120, 220, 350, 1340])
	prior.set_value("player", "unlocked_level", 3)
	prior.set_value("player", "selected_level", 3)
	prior.save(game.save_path)
	game.level_bests.fill(0)
	game._load()
	check(game.level_bests.size() == Traffic.LEVEL_COUNT and game.level_bests.slice(0, 4) == [120, 220, 350, 1340] and game.level_available(4), "Legacy Downtown record unlocks new progression without losing records")
	game._reset()
	game._suspend()
	neighborhoods(LevelRoute.page_of(4))
	var harbor: Vector2 = game.hud.action_rect("level_%d" % 4).get_center()
	touch(harbor, 0, true)
	touch(harbor, 0, false)
	check(game.level == 4 and game.model.gate_kind == Traffic.DRAWBRIDGE and not game.suspended, "Second-row level picker opens the unlocked drawbridge")
	game._suspend()
	neighborhoods(LevelRoute.page_of(8))
	var old_town_button: Vector2 = game.hud.action_rect("level_%d" % Traffic.ORIGINAL_LEVEL_COUNT).get_center()
	touch(old_town_button, 0, true)
	touch(old_town_button, 0, false)
	check(game.level == Traffic.ORIGINAL_LEVEL_COUNT and game.level_available(4) and game.level_available(8) and not game.level_available(9), "New neighborhoods are accessible without modifying existing unlocks")
	var previous_access: Array[int] = game.available_levels.duplicate()
	for index in range(Traffic.CLASSIC_LEVEL_COUNT, Traffic.LEVEL_COUNT):
		game._suspend()
		neighborhoods(LevelRoute.page_of(index))
		var at: Vector2 = game.hud.action_rect("level_%d" % index).get_center()
		touch(at, 0, true)
		touch(at, 0, false)
		check(game.level == index and not game.suspended and game.model.level == index, "Open route is selectable with ordinary touch input")
		check(game.available_levels == previous_access, "Open route selection preserves existing unlocks")
	game._save()
	game._load()
	check(game.level == Traffic.LEVEL_COUNT - 1, "Selected open route survives relaunch")
	print("Interaction: %d checks, %d failures" % [checks, failures])
	game.queue_free()
	game = null
	await process_frame
	call_deferred("quit", 1 if failures else 0)
