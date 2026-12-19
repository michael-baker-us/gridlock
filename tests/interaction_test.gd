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

func fresh(level: int) -> void:
	game.level = level
	game._reset()
	game.model.due.fill(999999)

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://gridlock-global-interaction-test.cfg"
	root.add_child(game)
	await process_frame
	game.sound_enabled = false
	game.haptics_enabled = false
	game.window_active = true
	game.suspended = false
	fresh(2)
	for resolution in [Vector2i(375, 667), Vector2i(430, 932)]:
		root.size = resolution
		await process_frame
		game._update_safe_area()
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
	check(game.model.completed and game.unlocked_level >= 1, "Completion unlocks next level")
	swipe(a, Vector2.UP * 40)
	check(game.level == 1 and game.model.crossing_count() == 2 and game.model.started, "Swipe advances into next level and sends")
	game._suspend()
	game._select_level(0)
	check(game.level == 0 and not game.suspended and not game.model.started, "Unlocked level can replay from pause")
	var config := ConfigFile.new()
	config.set_value("player", "best", 510)
	config.set_value("settings", "sound", false)
	config.set_value("settings", "haptics", "invalid")
	config.save(game.save_path)
	game.level_bests.fill(0)
	game._load()
	check(not game.sound_enabled and game.haptics_enabled and game.level == 0, "Old and invalid settings load safely")
	game.level_bests[0] = 120
	game.unlocked_level = 2
	game.level = 2
	game.learned_directions = 15
	game.learned_multi = true
	game.learned_roundabout = true
	game._save()
	var loaded := ConfigFile.new()
	check(loaded.load(game.save_path) == OK and loaded.get_value("player", "level_bests")[0] == 120 and loaded.get_value("player", "unlocked_level") == 2 and loaded.get_value("player", "selected_level") == 2 and loaded.get_value("player", "best") == 510 and loaded.get_value("player", "learned_multi") == true and loaded.get_value("player", "learned_roundabout") == true, "Atomic save preserves progress and legacy record")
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
	check(game.level_bests.size() == Traffic.LEVEL_COUNT and game.level_bests.slice(0, 4) == [120, 220, 350, 1340] and game.unlocked_level == 4, "Legacy Downtown record unlocks new progression without losing records")
	game._reset()
	game._suspend()
	var harbor: Vector2 = game.hud.level_rect(4).get_center()
	touch(harbor, 0, true)
	touch(harbor, 0, false)
	check(game.level == 4 and game.model.gate_kind == Traffic.DRAWBRIDGE and not game.suspended, "Second-row level picker opens the unlocked drawbridge")
	game._suspend()
	var old_town_button: Vector2 = game.hud.level_rect(Traffic.ORIGINAL_LEVEL_COUNT).get_center()
	touch(old_town_button, 0, true)
	touch(old_town_button, 0, false)
	check(game.level == Traffic.ORIGINAL_LEVEL_COUNT and game.unlocked_level == 4 and game.level_available(8) and not game.level_available(9), "New neighborhoods are accessible without modifying existing unlocks")
	print("Interaction: %d checks, %d failures" % [checks, failures])
	game.queue_free()
	game = null
	await process_frame
	call_deferred("quit", 1 if failures else 0)
