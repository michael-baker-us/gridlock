extends SceneTree
## End-to-end synthetic one-thumb acceptance against the normal game scene.
## Can run against the exported PCK with macOS network access denied.

const CADENCE := 45
const CARDINALS := [Vector2.UP, Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]
var game: Node3D
var checks := 0
var failures := 0
var save_path := "user://gridlock-progression-test-%d.cfg" % OS.get_process_id()
var opening_seed := 1725
var completed_scores: Array[int] = []
var roundabout_releases := 0
var concurrent_releases := 0
var total_swipes := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)

func touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = at
	event.pressed = pressed
	game._input(event)

func swipe(direction: int) -> void:
	var size: Vector2 = game.hud.size
	var origin := Vector2(size.x - 65, size.y - 145)
	var end: Vector2 = origin + CARDINALS[direction] * 38.0
	var before: int = game.model.commands.size()
	var previous: Traffic = game.model
	touch(origin, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = end
	game._input(drag)
	touch(end, false)
	if previous == game.model and game.model.commands.size() > before:
		total_swipes += 1
		concurrent_releases += int(game.last_batch > 1)
		if game.model.roundabout >= 0 and game.model.owners[game.model.roundabout] != null and game.model.commands.back().y == direction:
			roundabout_releases += int(game.ring_pulses[game.model.roundabout] > 0.0 and game.ring_kinds[game.model.roundabout] == "release")

func tick() -> void:
	game._physics_process(Traffic.DT)
	game._process(Traffic.DT)

func launch() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = save_path
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.window_active = true
	game.suspended = false

func _run() -> void:
	root.size = Vector2i(390, 844)
	launch()
	await process_frame
	game.run_seed = opening_seed
	game._reset()
	game.set_process(false)
	game.set_physics_process(false)
	game.sound_enabled = false
	game.haptics_enabled = false
	game.reduced_motion = true
	check(game.level == 0 and game.unlocked_level == 0 and not game.model.started, "Fresh profile opens the first level")
	check(game.playtest == null, "Ordinary play does not create playtest logs")
	var started_at := Time.get_ticks_msec()
	for level in range(3):
		check(game.level == level, "Progression reached level %d" % (level + 1))
		var retries := 0
		while not game.model.completed and retries < 3:
			for frame in range(7200):
				if frame % CADENCE == 0:
					var direction := GapPolicy.choose(game.model)
					if direction >= 0:
						swipe(direction)
				tick()
				if game.model.completed or game.model.failed_lane >= 0:
					break
			if game.model.completed:
				break
			if game.model.failed_lane < 0:
				break
			retries += 1
			swipe(Traffic.NORTH)
		check(game.model.completed and game.model.cleared >= game.model.goal(), "Level %d genuinely completed by directional touch events" % (level + 1))
		if not game.model.completed:
			break
		check(game.unlocked_level >= level + 1 and game.level_bests[level] == game.model.score, "Completion saved level %d progress" % (level + 1))
		completed_scores.append(game.model.score)
		print("Completed level %d: %d cars, %.2f simulated seconds, %d retries" % [level + 1, game.model.cleared, game.model.tick * Traffic.DT, retries])
		swipe(Traffic.NORTH)
		check(game.level == level + 1 and game.model.started and game.model.commands.size() == 1, "One up swipe advances into the next neighborhood and releases traffic")
	check(completed_scores.size() == 3 and game.level == 3, "Reached the endless city through normal unlocks")
	check(game.learned_multi and game.learned_roundabout and concurrent_releases > 0 and roundabout_releases > 0, "Shared releases and controlled roundabout were exercised")
	if game.level == 3:
		for frame in range(1500):
			if frame % CADENCE == 0:
				var direction := GapPolicy.choose(game.model)
				if direction >= 0:
					swipe(direction)
			tick()
			if game.model.failed_lane >= 0:
				break
		check(game.model.score >= 100 and game.model.goal() == 0, "Endless city can score without a finite cap")
		var was_paused := false
		# Let a real queue fill. Interrupt its congestion and verify that the
		# ordinary resume control consumes the tap and discards stale input.
		for frame in range(1600):
			if game.model.failed_lane >= 0:
				break
			tick()
			if not was_paused:
				for warning in game.model.warning:
					if warning.max() > 0:
						var before: int = game.model.tick
						var snapshot: Array = game.model.warning.duplicate(true)
						var finger := Vector2(65, game.hud.size.y * 0.6)
						touch(finger, true)
						game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
						for idle in range(180):
							game._physics_process(Traffic.DT)
						check(game.model.tick == before and game.model.warning == snapshot and game.suspended, "Backgrounding freezes real queue congestion")
						game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
						game.set_process(false)
						game.set_physics_process(false)
						var resume: Vector2 = game.hud.resume_rect().get_center()
						var commands: int = game.model.commands.size()
						touch(resume, true)
						touch(resume, false)
						check(not game.suspended and game.model.commands.size() == commands and game.finger == -2, "Resume consumes its tap and discards interrupted input")
						was_paused = true
						break
		check(was_paused, "A visible queue warning interruption was exercised")
		check(game.model.failed_lane < 0, "Waiting with full queues does not cause gridlock")
		# Reset to a repeatable careless swipe trace in the unlocked city.
		game.run_seed = 1725
		game._reset()
		for frame in range(10800):
			if frame % CADENCE == 0:
				swipe(int(frame / CADENCE) % 4)
			tick()
			if game.model.failed_lane >= 0:
				break
		check(game.model.failed_lane >= 0 and game.model.blocked_count() == game.model.crossing_count(), "A genuine network deadlock follows ordinary touch commands")
		var finished_score: int = game.model.score
		var frozen: int = game.model.tick
		for idle in range(60):
			tick()
		check(game.model.tick == frozen and game.model.score == finished_score, "Gridlock freezes score and simulation")
		var seed_before: int = game.model.seed_value
		swipe(Traffic.NORTH)
		check(game.model.failed_lane < 0 and game.model.started and game.model.seed_value != seed_before and game.model.score == 0 and game.level == 3, "One up swipe retries the same level immediately")
		check(game.level_bests[3] >= finished_score, "Retry preserves the endless best")
	var expected_bests: Array[int] = game.level_bests.duplicate()
	game._suspend()
	game.queue_free()
	await process_frame
	launch()
	await process_frame
	check(game.level == 3 and game.unlocked_level == 3 and game.level_bests == expected_bests, "Relaunch preserves all unlocks and per-level records")
	check(not game.sound_enabled and not game.haptics_enabled and game.reduced_motion, "Offline settings persist across relaunch")
	check(not game.model.started and game.model.score == 0, "Relaunch starts a fresh still board")
	check(game.learned_roundabout and game.learned_multi, "Learned swipe cues persist across relaunch")
	print("Progression: %d checks, %d failures, %d accepted directional swipes, %d multi-crossing swipes, %d ms execution" % [checks, failures, total_swipes, concurrent_releases, Time.get_ticks_msec() - started_at])
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	quit(1 if failures else 0)
