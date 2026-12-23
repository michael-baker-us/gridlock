extends SceneTree
var game: Node3D
var checks := 0
var failures := 0
var save_path := "user://gridlock-ui-navigation-%d.cfg" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func tap(action: String) -> void:
	var rect: Rect2 = game.hud.action_rect(action)
	check(rect.has_area(), "Visible action: " + action)
	if not rect.has_area():
		return
	game._begin(rect.get_center(), 0)
	game._end(0, false, rect.get_center())

func swipe(at: Vector2, direction: Vector2) -> void:
	game._begin(at, 0)
	game._drag(at + direction * 45, 0)
	game._end(0, false, at + direction * 45)

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = save_path
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	game.window_active = true
	game.sound_enabled = false
	game.haptics_enabled = false
	check(game.at_title and not game.model.started, "Cold launch waits for input")
	var seed: int = game.model.seed_value
	var delay: int = game.model.start_delay
	var camera_size: float = game.town.camera.size
	var camera_position: Vector3 = game.town.camera.position
	for i in range(3600):
		game._physics_process(Traffic.DT)
	check(game.model.tick == 0 and game.model.start_delay == delay and game.model.commands.is_empty(), "Idle title never enters traffic")
	tap("settings")
	tap("conditions")
	tap("time_4")
	tap("weather_4")
	check(game.town.time_of_day == TownConditions.TimeOfDay.NIGHT and game.town.weather == TownConditions.Weather.SNOW, "Conditions update the prepared scene")
	tap("back")
	tap("back")
	check(game.at_title and not game.suspended and game.model.seed_value == seed, "Back returns to same title")
	check(game.town.camera.size == camera_size and game.town.camera.position == camera_position, "Title menus do not change camera fit")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(game.at_title and not game.suspended, "Focus return preserves title")
	game.set_physics_process(false)
	game.set_process(false)
	var play: Vector2 = game.hud.action_rect("play").get_center()
	swipe(play, Vector2.UP)
	check(not game.at_title and game.model.commands.size() == 1 and game.model.started, "First swipe on title commits exactly once")
	var pause: Vector2 = game.hud.pause_rect().get_center()
	swipe(pause, Vector2.LEFT)
	check(not game.suspended and game.model.commands.size() == 2, "Swipe starting on Pause operates traffic")
	var old_tick: int = game.model.tick
	tap("pause")
	check(game.suspended, "Confirmed Pause")
	check(game.town.camera.size == camera_size and game.town.camera.position == camera_position, "Pause keeps camera fit")
	var before: int = game.model.commands.size()
	tap("sound")
	check(game.sound_enabled and game.model.commands.size() == before, "Mute preference changes without traffic")
	tap("sound")
	tap("settings")
	tap("single")
	tap("conditions")
	tap("weather_2")
	tap("back")
	check(not game.pending_flow and game.continuous_flow, "Back from conditions keeps staged edits")
	tap("back")
	check(game.continuous_flow and game.menu == "pause", "Back discards staged edits")
	tap("help")
	tap("back")
	tap("resume")
	check(not game.suspended and game.model.tick == old_tick, "Resume preserves tick")
	game._unlock_level(1)
	tap("pause")
	tap("neighborhoods")
	var browsed: String = game.browsed_date
	tap("specials")
	tap("special_mode_2")
	tap("special_pine_pass")
	check(game.special != null and game.special.difficulty == 2 and game.difficulty == 0, "Special picker has independent difficulty")
	tap("pause")
	tap("special_return")
	check(game.special == null and game.suspended and game.model.tick == old_tick, "Return restores frozen road")
	check(game.town.camera.size == camera_size and game.town.camera.position == camera_position, "Returning from a shift restores the road fit")
	tap("neighborhoods")
	game.browsed_date = "2026-12-20"
	game.today_drive(game.browsed_date)
	tap("daily")
	check(game.daily_date == "2026-12-20" and game.daily_date != browsed, "Daily launch respects browsed date")
	tap("pause")
	tap("leave_daily")
	check(game.daily_date.is_empty() and game.level == 0, "Leave daily")
	game.model.failed_lane = 0
	game.model.failed_segment = 0
	game.model.overloaded = true
	tap("inspect")
	check(game.inspect_result, "Show frozen cause")
	tap("show_result")
	tap("breakdown")
	tap("back")
	check(game.is_terminal() and not game.suspended, "Details return to result")
	var retry_seed: int = game.model.seed_value
	tap("same_seed")
	check(not game.is_terminal() and game.model.seed_value == retry_seed and game.model.commands.is_empty(), "Replay keeps seed")
	game.model.failed_lane = 0
	game.model.failed_segment = 0
	tap("advance")
	check(not game.is_terminal() and game.model.commands.size() == 1, "Retry tap matches swipe")
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("UI navigation: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
