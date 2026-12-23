extends SceneTree
## Exercise real one-thumb entry, pause, replay, records and return to the suspended road.
const Policy = preload("res://tests/special_policy.gd")
var game: Node3D
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)

func tap(at: Vector2) -> void:
	game._begin(at, 0)
	game._end(0, false, at)

func swipe(direction: int) -> void:
	var at := Vector2(90, 530)
	game._begin(at, 0)
	game._drag(at + game.CARDINALS[direction] * 45, 0)
	game._end(0, false, at + game.CARDINALS[direction] * 45)

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.direct_run = true
	game.save_path = "user://gridlock-special-test-%d.cfg" % OS.get_process_id()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.window_active = true
	game.sound_enabled = false
	game.haptics_enabled = false
	game.time_choice = TownConditions.TimeOfDay.DAY
	game.weather_choice = TownConditions.Weather.CLEAR
	game.model.started = true
	for i in range(120):
		game.model.step()
	var original: Traffic = game.model
	var road_town: Town = game.town
	var road_tick: int = original.tick
	var road_score: int = original.score
	var road_seed: int = original.seed_value
	var road_access: Array = game.available_levels.duplicate()
	game.records.score_bests[DriveRecords.key(0, 0, true)] = 240
	game._suspend()
	for key in SpecialShift.KEYS:
		tap(game.hud.action_rect("leave_daily" if not game.daily_date.is_empty() else "neighborhoods").get_center())
		check(game.menu == "neighborhoods", "Neighborhoods entry")
		tap(game.hud.action_rect("specials").get_center())
		check(game.menu == "specials", "Specials entry")
		tap(game.hud.action_rect("special_" + key).get_center())
		check(game.special != null and game.special.key == key and game.model == original and road_town.get_parent() == null, "Special uses own simulation")
		check(game.special.tick == 0 and game.special.countdown == 180, "Opening countdown")
		swipe(Traffic.NORTH)
		check(game.special.started and game.special.commands.size() == 1, "One swipe commits")
		for i in range(90):
			game._physics_process(1.0 / 60)
		var before: int = game.special.tick
		var commands: int = game.special.commands.size()
		tap(game.hud.pause_rect().get_center())
		for i in range(120):
			game._physics_process(1.0 / 60)
		check(game.special.tick == before and game.special.commands.size() == commands and game.suspended, "Pause freezes dispatch")
		tap(game.hud.action_rect("conditions").get_center())
		tap(game.hud.action_rect("weather_%d" % TownConditions.Weather.SNOW).get_center())
		check(game.special_town.weather == TownConditions.Weather.SNOW and game.special.tick == before, "Conditions apply without simulation reset")
		tap(game.hud.action_rect("back").get_center())
		tap(game.hud.action_rect("special_settings" if game.special != null else "settings").get_center())
		check(game.menu == "special_settings", "Special settings")
		tap(game.hud.action_rect("difficulty_%d" % 1).get_center())
		tap(game.hud.action_rect("special_apply" if game.special != null else "apply").get_center())
		check(game.special.difficulty == 1 and game.special.tick == 0 and game.suspended and game.difficulty == original.difficulty, "Difficulty restart isolated")
		tap(game.hud.action_rect("resume" if game.menu == "pause" else "back").get_center())
		game.special.started = true
		while not game.special.terminal():
			game._physics_process(1.0 / 60)
		check(game.special.failed, "Idle shift expires")
		var seed_value: int = game.special.seed_value
		tap(game.hud.action_rect("same_seed").get_center())
		check(game.special.seed_value == seed_value and game.special.tick == 0 and game.special.commands.is_empty(), "Same seed replay")
		game.special.started = true
		while not game.special.terminal():
			game._physics_process(1.0 / 60)
		swipe(Traffic.NORTH)
		check(game.special.tick == 0 and game.special.seed_value != seed_value and game.special.commands.is_empty(), "Retry consumes upward swipe")
		# Finish a real seeded shift through the same one-thumb input path.
		game.special.started = true
		while not game.special.terminal():
			if game.special.tick % 45 == 0:
				var direction := Policy.choose(game.special, 0)
				if direction >= 0:
					swipe(direction)
			game._physics_process(1.0 / 60)
		var best: int = game.special.score
		check(game.special.completed and game.records.special_best(key, 1) == best, "Completion saves special best")
		tap(game.hud.action_rect("special_return").get_center())
		check(game.special == null and game.suspended and game.model == original and game.town == road_town and game.town.get_parent() == game, "Return to frozen road")
		check(original.tick == road_tick and original.score == road_score and original.seed_value == road_seed and game.available_levels == road_access, "Road state intact")
		check(game.records.best(0, 0, true) == 240, "Road best intact")
		var persisted := DriveRecords.new()
		var config := ConfigFile.new()
		check(config.load(game.save_path) == OK, "Saved profile available")
		persisted.load_from(config)
		check(persisted.special_best(key, 1) == best and persisted.best(0, 0, true) == 240, "Reload both records")
		await process_frame
	var path: String = game.save_path
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Special integration: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
