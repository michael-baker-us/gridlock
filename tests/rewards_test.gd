extends SceneTree
## Exercise the player-facing paths using real input and isolated saves.

# Record the labels and road marks the HUD actually draws.
class RecordingHUD extends StreetHUD:
	var labels: Array[String] = []
	var hatches := 0
	var correction := false

	func direction_arrow(at: Vector2, direction: Vector2, color: Color, scale_factor: float = 1.0) -> void:
		if color == AMBER and readout_rect.has_point(at):
			correction = true
		super.direction_arrow(at,direction,color,scale_factor)

	func _curb_joint(path: PackedVector2Array, fraction: float, radius: float, color: Color, width: float, slanted := false) -> void:
		if slanted: hatches += 1
		super._curb_joint(path,fraction,radius,color,width,slanted)

	func _draw() -> void:
		labels.clear()
		hatches = 0
		correction = false
		super._draw()

	func label(at: Vector2, value: String, size_px: int, color: Color = INK, centered: bool = false, heavy: bool = false) -> void:
		labels.append(value)
		super.label(at, value, size_px, color, centered, heavy)

var game: Node3D
var checks := 0
var failures := 0
var save_path := "user://gridlock-rewards-test-%d.cfg" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func touch(at: Vector2, pressed: bool, id: int = 0, cancelled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = at
	event.pressed = pressed
	event.canceled = cancelled
	game._input(event)

func tap(at: Vector2) -> void:
	touch(at, true)
	touch(at, false)

func swipe(at: Vector2, movement: Vector2) -> void:
	touch(at, true)
	var event := InputEventScreenDrag.new()
	event.position = at + movement
	game._input(event)
	touch(event.position, false)

func run_to_end() -> void:
	for i in range(9000):
		if i % 45 == 0:
			game._attempt(GapPolicy.choose(game.model), "test")
		game._physics_process(Traffic.DT)
		game._process(Traffic.DT)
		if game.model.completed or game.model.failed_lane >= 0:
			break

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.direct_run = true
	game.save_path = save_path
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.set_process(false)
	game.window_active = true
	game.sound_enabled = false
	game.haptics_enabled = false
	game.reduced_motion = true
	check(game.continuous_flow and game.model.continuous_flow, "Fresh profile defaults to Continuous Flow")
	game.continuous_flow = false
	game._unlock_level(1)
	game._unlock_level(2)
	game.level = 1
	game._reset("launch", 1725)
	game._attempt(Traffic.EAST, "test")
	check(game.last_batch == 2, "Shared swipe releases two crossings")
	var snapshot: Traffic = game.model
	game._suspend()
	tap(game.hud.action_rect("special_settings" if game.special != null else "settings").get_center())
	tap(game.hud.action_rect("continuous").get_center())
	tap(game.hud.action_rect("difficulty_%d" % 2).get_center())
	check(game.settings_changed() and game.model == snapshot, "Settings edits are staged")
	tap(game.hud.action_rect("run_tab").get_center())
	tap(game.hud.action_rect("resume").get_center())
	check(not game.suspended and game.model == snapshot and not game.continuous_flow and game.difficulty == 0, "Cancel and resume preserve live run")
	game._suspend()
	tap(game.hud.action_rect("leave_daily" if not game.daily_date.is_empty() else "neighborhoods").get_center())
	tap(game.hud.action_rect("level_%d" % 1).get_center())
	check(not game.suspended and game.model == snapshot, "Selecting current neighborhood resumes")
	game._reset("launch", 1725)
	game._resume()
	run_to_end()
	check(game.model.completed and game.model.nonstop > 0 and game.records.has_clear(1), "Real clear earns mastery and landmark")
	var first_score: int = game.model.score
	var first_nonstop: int = game.model.nonstop
	var tick: int = game.model.tick
	var commands: Array[Vector2i] = game.model.commands.duplicate()
	var next_seed: int = game.run_seed
	var same: Vector2 = game.hud.action_rect("same_seed").get_center()
	touch(same, true)
	touch(same, true, 1)
	touch(same, false)
	touch(same, false, 1)
	check(game.model.completed, "Multitouch cancels replay tap")
	touch(same, true)
	touch(same, false, 0, true)
	check(game.model.completed, "Canceled replay leaves result")
	tap(same)
	check(game.replay_result.get("score", 0) == first_score and game.model.seed_value == 1725 and game.run_seed == next_seed and not game.model.started and game.starting_nonstop == first_nonstop, "Replay restores same seed and prior mastery")
	game.mastery_enabled = false
	run_to_end()
	check(game.model.completed and game.model.score == first_score and game.model.nonstop == first_nonstop and game.model.tick == tick and game.model.commands == commands, "Hidden feedback changes no simulation outcome")
	game.mastery_enabled = true
	var before: Dictionary = game.records.score_bests.duplicate()
	var ordinary_seed: int = game.model.seed_value
	tap(game.hud.action_rect("neighborhoods").get_center())
	tap(game.hud.action_rect("daily").get_center())
	check(not game.daily_date.is_empty() and game.difficulty == 0 and game.run_seed == next_seed, "Daily starts separately")
	var date: String = game.daily_date
	var daily_seed: int = game.model.seed_value
	var unfinished := Traffic.new(daily_seed, game.level, 0, false)
	unfinished.cleared = unfinished.goal() - 1
	unfinished.score = unfinished.cleared * 25
	game.records.record_daily(date, unfinished)
	check(game.records.daily_best(date, false) == 0 and not game.records.daily_cleared(date, false), "Unfinished daily cannot set a best or earn a stamp")
	run_to_end()
	check(game.model.completed and game.records.daily_cleared(date, false) and game.records.daily_best(date, false) > 0 and game.records.daily_nonstop(date, false) >= 0, "Daily completion earns date and mastery records")
	check(game.records.score_bests == before and game.level_available(2) and not game.level_available(5) and game.records.daily_best(date, true) == 0, "Daily records and flow scores stay independent")
	var expected_stamps: int = game.records.stamp_count()
	swipe(game.hud.action_rect("same_seed").get_center(), Vector2.UP * 40)
	check(game.model.seed_value == daily_seed and game.model.commands.size() == 1 and not game.daily_date.is_empty(), "Up swipe on daily replay starts exactly once")
	game._suspend()
	tap(game.hud.action_rect("leave_daily" if not game.daily_date.is_empty() else "neighborhoods").get_center())
	check(game.daily_date.is_empty() and game.level == 1 and game.model.seed_value == ordinary_seed and game.run_seed == next_seed, "Leaving daily restores ordinary seed and level")
	game._load()
	check(game.records.stamp_count() == expected_stamps and game.records.daily_cleared(date, false) and game.records.nonstop_best(1, 0, false) == first_nonstop, "Records survive reload")
	var calendar := DriveRecords.new()
	var old := calendar.day("2026-12-20", true, false).duplicate()
	check(calendar.day("2026-12-20", true, true) == old, "Unlock cannot change a selected day")
	check(calendar.day("2026-12-21", true, true).seed != old.seed, "Next date uses a new seed")
	check(calendar.day("2026-12-20", true, true) == old, "Earlier date is preserved")
	game.difficulty = ArrivalDirector.Difficulty.RUSH_HOUR
	game._reset("difficulty_change", 842)
	game._suspend()
	tap(game.hud.action_rect("neighborhoods").get_center())
	tap(game.hud.action_rect("daily").get_center())
	check(game.difficulty == ArrivalDirector.Difficulty.NORMAL and game.ordinary_difficulty == ArrivalDirector.Difficulty.RUSH_HOUR, "Daily uses Normal while storing the selected difficulty")
	var stored := ConfigFile.new()
	check(stored.load(game.save_path) == OK and stored.get_value("settings", "difficulty") == ArrivalDirector.Difficulty.RUSH_HOUR and stored.get_value("player", "selected_level") == 1, "Daily saves preserve ordinary selection")
	game._suspend()
	tap(game.hud.action_rect("leave_daily" if not game.daily_date.is_empty() else "neighborhoods").get_center())
	check(game.difficulty == ArrivalDirector.Difficulty.RUSH_HOUR and game.model.seed_value == 842, "Leaving daily restores the actual selected difficulty")
	game.difficulty = ArrivalDirector.Difficulty.NORMAL
	game.level = 4
	game._reset("test", 1725)
	game._attempt(Traffic.SOUTH, "test")
	check(game.feedback_warning and game.feedback_text == "No road that way", "Opening countdown preserves rejected swipe feedback")
	game.suspended = false
	game.at_title = false
	var hud := RecordingHUD.new()
	hud.game = game
	game.hud.get_parent().add_child(hud)
	await process_frame
	await process_frame
	check(hud.correction and not hud.notice_rect.has_area() and not hud.labels.has("No road that way"), "Rejected opening swipe highlights the alternative in the header without a popup")
	for level in [4, 5, Traffic.TRAM, 23]:
		game.level = level
		game._reset("test", 1725)
		var model: Traffic = game.model
		model.started = true
		for state in [Traffic.OPEN, Traffic.DRAINING, Traffic.CLOSED]:
			if model.gate_kind != 0:
				model.tick = model.gate_due - 120
				model.gate_state = state
				model.gate_started = model.tick
				if state == Traffic.CLOSED:
					model.pressure[0][1] = ceili(model.pressure_limit(0, 1) * Traffic.CRITICAL_FRACTION)
					check(model.urgent_queue() == Vector2i(0, 1), "Closed gate retains a critical queue")
			else:
				var gate := model.local_gates[0]
				model.tick = gate.due - 120
				gate.state = state
				gate.started = model.tick
				gate.deadline = gate.started + gate.duration
			hud.queue_redraw()
			await process_frame
			var expected := ["0/%d" % model.goal(), "0", "pts", "1×"]
			var critical: bool = model.gate_kind != 0 and state == Traffic.CLOSED
			check(hud.hatches == (3 if critical else 0), "Only the critical curb gets three diagonal marks")
			check(hud.labels == expected, "Level %d gate %d keeps the scoreboard and critical marker without announcements, got %s" % [level, state, hud.labels])
	game._save()
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("Rewards: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
