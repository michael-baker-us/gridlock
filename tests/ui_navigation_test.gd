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

func touch(at: Vector2, pressed: bool, id: int = 0, cancelled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.index = id
	event.pressed = pressed
	event.canceled = cancelled
	game._input(event)

func drag(at: Vector2, id: int = 0) -> void:
	var event := InputEventScreenDrag.new()
	event.position = at
	event.index = id
	game._input(event)

func tap_at(at: Vector2) -> void:
	touch(at, true)
	touch(at, false)

func tap(action: String) -> void:
	var rect: Rect2 = game.hud.action_rect(action)
	check(rect.has_area(), "Visible action: " + action)
	if rect.has_area():
		tap_at(rect.get_center())

func swipe(at: Vector2, direction: Vector2, distance: float = 90) -> void:
	touch(at, true)
	drag(at + direction * distance)
	touch(at + direction * distance, false)

func sheet() -> Rect2:
	game.hud.menus.layout()
	return game.hud.menus.box

func scrim() -> Vector2:
	return Vector2(game.hud.size.x / 2.0, (game.hud.safe_top + sheet().position.y) / 2.0)

func run() -> void:
	root.size = Vector2i(390, 844)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = save_path
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	game.window_active = true
	game.sound_enabled = false
	game.haptics_enabled = false
	check(game.at_title and game.level==WorldTour.FIRST and not game.model.started, "Cold launch waits in Barcelona")
	var seed: int = game.model.seed_value
	var delay: int = game.model.start_delay
	var camera_size: float = game.town.camera.size
	var camera_position: Vector3 = game.town.camera.position
	for i in range(3600):
		game._physics_process(Traffic.DT)
	check(game.model.tick == 0 and game.model.start_delay == delay and game.model.commands.is_empty(), "Idle title never enters traffic")
	tap("settings")
	var sheet_bounds := sheet()
	var tabs: Array[Rect2] = game.hud.menus.tab_bounds.duplicate()
	tap("conditions")
	check(sheet() == sheet_bounds and game.hud.menus.tab_bounds == tabs, "Weather shares the same sheet and tab positions")
	tap("time_4")
	tap("weather_4")
	check(game.town.time_of_day == TownConditions.TimeOfDay.NIGHT and game.town.weather == TownConditions.Weather.SNOW, "Conditions update the prepared scene")
	tap("settings")
	check(sheet() == sheet_bounds, "Settings tab returns without a shift")
	tap_at(scrim())
	check(game.at_title and not game.suspended and game.model.seed_value == seed, "Touching outside returns to same title")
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
	await process_frame
	tap("sound")
	await process_frame
	tap("settings")
	tap("single")
	tap("conditions")
	tap("weather_2")
	tap("settings")
	check(not game.pending_flow and game.continuous_flow, "Switching tabs retains staged edits")
	check(sheet() == sheet_bounds and game.hud.menus.tab_bounds == tabs, "Same overlay and tab bounds across title and pause")
	# A short drag, second finger or canceled event must leave the sheet open.
	var at: Vector2 = game.hud.action_rect("sound").get_center()
	swipe(at, Vector2.DOWN, 18)
	check(game.suspended and game.menu == "settings", "Short drag cancels the tap without dismissal")
	touch(at, true)
	drag(at + Vector2.DOWN * 90)
	check(game.menu_drag_offset > 0, "Sheet follows the finger during dismissal")
	touch(at + Vector2.DOWN * 90, false, 0, true)
	check(game.suspended and game.menu_drag_offset == 0, "Canceled drag snaps back")
	touch(at, true)
	touch(at + Vector2.RIGHT * 10, true, 1)
	drag(at + Vector2.DOWN * 90)
	touch(at + Vector2.DOWN * 90, false)
	touch(at, false, 1)
	check(game.suspended and game.model.commands.size() == before, "Two fingers cancel dismissal")
	swipe(at, Vector2.DOWN)
	check(not game.suspended and game.continuous_flow and game.pending_flow, "Downward swipe closes the whole sheet and discards staged traffic edits")
	check(game.model.tick == old_tick and game.model.commands.size() == before, "Dismissal sends no traffic")
	tap("pause")
	tap("neighborhoods")
	var page: int = game.menu_page
	tap("page_%d" % (page + 1))
	var second_page: int = game.menu_page
	tap("specials")
	check(sheet() == sheet_bounds and game.hud.menus.tab_bounds == tabs, "Specials shares identical overlay and tabs")
	tap("neighborhoods")
	check(game.menu_page == second_page, "Chapter stays selected across tabs")
	tap("run_tab")
	check(sheet() == sheet_bounds, "Run tab returns in one tap")
	tap("resume")
	check(not game.suspended and game.model.tick == old_tick, "Resume preserves tick")
	tap("pause")
	tap("settings")
	tap("motion")
	check(game.reduced_motion, "Reduced motion selectable")
	var motion_at: Vector2 = sheet().position + Vector2(120, 12)
	touch(motion_at, true)
	drag(motion_at + Vector2.DOWN * 90)
	check(game.menu_drag_offset == 0, "Reduced motion keeps the sheet stationary during a drag")
	touch(motion_at + Vector2.DOWN * 90, false)
	check(not game.suspended and game.model.commands.size() == before, "Reduced motion still allows swipe dismissal")
	game.reduced_motion = false
	game._unlock_level(1)
	tap("pause")
	tap("neighborhoods")
	var browsed: String = game.browsed_date
	tap("specials")
	tap("special_mode_2")
	tap("special_pine_pass")
	check(game.special != null and game.special.difficulty == 2 and game.difficulty == 0, "Special picker has independent difficulty")
	tap("pause")
	tap("special_settings")
	var shift_tick: int = game.special.tick
	tap_at(scrim())
	check(not game.suspended and game.special.tick == shift_tick and game.special.commands.is_empty(), "Outside touch resumes a special without dispatch")
	tap("pause")
	tap("special_return")
	check(game.special == null and game.suspended and game.model.tick == old_tick, "Return restores frozen road")
	check(game.town.camera.size == camera_size and game.town.camera.position == camera_position, "Returning from a shift restores the road fit")
	tap("neighborhoods")
	game.browsed_date = "2026-12-20"
	game.today_drive(game.browsed_date)
	var parked: Traffic = game.model
	tap("daily")
	check(game.daily_date == "2026-12-20" and game.daily_date != browsed, "Daily launch respects browsed date")
	tap("pause")
	tap("leave_daily")
	check(game.daily_date.is_empty() and game.level == WorldTour.FIRST, "Leave daily")
	check(game.suspended and game.model == parked and game.model.tick == old_tick, "Daily restores the same paused road")
	tap("resume")
	for t in range(6000):
		if t % 45 == 0: game._attempt(GapPolicy.choose(game.model), "test")
		game._physics_process(1.0 / 60)
		if game.model.streak_points > 0 and game.model.nonstop_points > 0: break
	for t in range(6000):
		if game.is_terminal(): break
		game._physics_process(1.0 / 60)
	check(game.model.overloaded and game.model.streak_points > 0, "Real scored overload")
	game._process(0.5)
	tap_at(scrim())
	check(game.inspect_result and game.is_terminal(), "Outside touch shows frozen cause")
	tap("show_result")
	check(sheet() == sheet_bounds, "Results use the same sheet")
	tap("neighborhoods")
	tap("run_tab")
	check(game.is_terminal() and game.suspended, "Result tab reachable directly")
	swipe(game.hud.menus.box.position + Vector2(80, 12), Vector2.DOWN)
	check(game.inspect_result and not game.suspended and game.is_terminal(), "Downward result swipe inspects without retry")
	tap("show_result")
	var result_at: Vector2 = sheet().position + Vector2(80, 12)
	touch(result_at, true)
	drag(result_at + Vector2.DOWN * 40)
	drag(result_at + Vector2.UP * 45)
	touch(result_at + Vector2.UP * 45, false)
	check(game.is_terminal() and not game.inspect_result, "Reversing a downward drag never retries")
	game.hud.menus.layout()
	var m: Traffic = game.model
	var parts := [["BASE", str(m.cleared * Traffic.CLEAR_POINTS)], ["LOW WAIT", str(m.wait_points)], ["NONSTOP", str(m.nonstop_points)], ["STREAK", str(m.streak_points)]]
	if m.city.points>0: parts.append(["CITY",str(m.city.points)])
	var shown: Array = []
	for row in game.hud.menus.rows:
		for data in row.items:
			if data.style == "breakdown": shown = data.values
	check(shown == parts, "All score components match the simulation")
	var total := 0
	for pair in shown: total += int(pair[1])
	check(total > 0 and total == m.score, "Inline awards sum to the score")
	var retry_seed: int = game.model.seed_value
	tap("same_seed")
	check(not game.is_terminal() and game.model.seed_value == retry_seed and game.model.commands.is_empty() and game.replay_result.get("score") == m.score, "Replay keeps seed")
	game.model.failed_lane = 0
	game.model.failed_segment = 0
	tap("advance")
	check(not game.is_terminal() and game.model.commands.size() == 1, "Retry tap matches swipe")
	var original: Traffic = game.model
	tap("pause")
	tap("settings")
	tap("queue_overload")
	check(original.queue_overload and not game.pending_overload and game.settings_changed(), "Overload changes wait for Apply")
	tap_at(scrim())
	check(game.model == original and game.pending_overload, "Dismiss discards the staged change")
	tap("pause")
	tap("settings")
	tap("queue_overload")
	tap("apply")
	check(game.model != original and not game.model.queue_overload and not game.queue_overload, "Applying starts a gridlock-only drive")
	game.queue_overload = true
	game._load()
	check(not game.queue_overload, "Gridlock only survives reloading settings")
	game._reset("same_seed", game.model.seed_value)
	check(not game.model.queue_overload, "Same seed keeps the loss rule")
	game._start_daily(true)
	check(not game.model.queue_overload, "Daily uses the saved loss rule")
	game._leave_daily()
	check(not game.model.queue_overload, "Returning restores the parked rule")
	tap("settings")
	tap("queue_overload")
	tap("apply")
	check(game.queue_overload and game.model.queue_overload, "Players can restore overload")
	# Allow the headless audio mixer to release playback before shutdown.
	game.audio.stop_all()
	await create_timer(0.1).timeout
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("UI navigation: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
