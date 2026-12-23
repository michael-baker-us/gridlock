extends SceneTree
## Authentic screenshots of all four boards.
const OUTPUT := "res://build/release-1.21.0/screenshots"
var game: Node3D
func _initialize() -> void:
	call_deferred("_run")

func _capture(name: String, pause_state: bool = false) -> void:
	await process_frame
	game.window_active = true
	game.suspended = pause_state
	game.set_process(false)
	game.set_physics_process(false)
	game._update_safe_area()
	game.town.sync(game.model, 1.0, game.reduced_motion)
	game.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUTPUT + "/" + name + ".png"))

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	game = load("res://scenes/main.tscn").instantiate()
	game.direct_run = true
	game.save_path = "user://gridlock-global-preview.cfg"
	root.add_child(game)
	await process_frame
	root.grab_focus()
	await create_timer(0.35).timeout
	game.set_physics_process(false)
	game.set_process(false)
	game.suspended = false
	game.window_active = true
	game.learned_directions = 0
	game.difficulty = ArrivalDirector.Difficulty.NORMAL
	game.continuous_flow = false
	game.sound_enabled = false
	game.haptics_enabled = false
	for level in range(Traffic.LEVEL_COUNT):
		game.level = level
		game.learned_multi = false
		game.learned_roundabout = false
		game._reset()
		game.best = 0
		await _capture("%02d-%s" % [level + 1, Traffic.LEVEL_NAMES[level].to_lower().replace(" ", "-")])
		if level == 1 or level == 3:
			if level == 3:
				game._attempt(Traffic.NORTH, "preview")
				for i in range(240):
					game.model.step()
			game._attempt(Traffic.EAST if level == 1 else Traffic.NORTH, "preview")
			for i in range(20):
				game.model.step()
			await _capture("%02d-global-swipe" % (level + 1))
		if level == 2:
			game.model.due.fill(999999)
			game.model.swipe(Traffic.EAST)
			game.model.swipe(Traffic.SOUTH)
			for i in range(170):
				game.model.step()
				game.town.sync(game.model, 1.0, true, Traffic.DT)
			await _capture("03-roundabout-queue")
			game._attempt(Traffic.EAST, "preview")
			for i in range(65):
				game.model.step()
				game.town.sync(game.model, 1.0, true, Traffic.DT)
			game.ring_pulses.fill(0.0)
			game.batch_pulse = 0.0
			await _capture("03-roundabout-traffic")
		if game.model.gate_kind != 0:
			for i in range(1800):
				if i % 45 == 0:
					game.model.swipe(GapPolicy.choose(game.model))
				game.model.step()
				game.model.take_events()
				game.best = maxi(game.best, game.model.score)
				game.town.sync(game.model, 1.0, true, Traffic.DT)
				if game.model.gate_state == Traffic.CLOSED and game.model.gate_progress() >= 0.50:
					await _capture("%02d-%s-passing" % [level + 1, "boat" if game.model.gate_kind == Traffic.DRAWBRIDGE else "train"])
					break
		if level == 6:
			game.model.due.fill(999999)
			game.model.swipe(Traffic.NORTH)
			for i in range(210):
				game.model.step()
			await _capture("07-hilltop-traffic")
			game.model.swipe(Traffic.WEST)
			for i in range(55):
				game.model.step()
			await _capture("07-rotary-westbound")
			for i in range(300):
				game.model.step()
			game.model.swipe(Traffic.NORTH)
			for i in range(55):
				game.model.step()
			await _capture("07-rotary-northbound")
		if level >= Traffic.ORIGINAL_LEVEL_COUNT:
			game.model.swipe(Traffic.NORTH)
			for i in range(160):
				game.model.step()
			await _capture("%02d-long-route-traffic" % (level + 1))
	game.suspended = true
	for board in range(Traffic.LEVEL_COUNT):
		game._unlock_level(board)
	game._menu_action("neighborhoods")
	for page in range(LevelRoute.CHAPTERS.size()):
		game.menu_page = page
		await _capture("12-chapter-%d" % (page + 1), true)
	game.menu = "pause"
	game.suspended = false
	game.ring_pulses.fill(0.0)
	game.batch_pulse = 0.0
	game.last_batch = 0
	game.level = Traffic.ORIGINAL_LEVEL_COUNT - 1
	game.run_seed = 1726
	game._reset()
	game.best = 0
	var captured_backup := false
	for i in range(10800):
		if i % 36 == 0:
			game.model.swipe(int(i / 36) % 4)
		game.model.step()
		game.model.take_events()
		game.best = maxi(game.best, game.model.score)
		game.town.sync(game.model, 1.0, true, Traffic.DT)
		if not captured_backup and game.model.blocked_count() == 1:
			await _capture("13-recoverable-backup")
			captured_backup = true
		if game.model.failed_lane >= 0:
			break
	if not captured_backup or game.model.failed_lane < 0 or game.model.overloaded:
		push_error("Expected recoverable and terminal gridlock preview states")
		quit(1)
		return
	await _capture("14-gridlock")
	game.difficulty = ArrivalDirector.Difficulty.RUSH_HOUR
	game.level = 3
	game._reset()
	game.best = 0
	await _capture("15-downtown-rush-hour")
	game._menu_action("settings")
	await _capture("16-difficulty-picker", true)
	game.level = 0
	game.difficulty = ArrivalDirector.Difficulty.NORMAL
	game._reset()
	game.best = 0
	var captured_alert := false
	for frame in range(1500):
		game.model.step()
		if not captured_alert and game.model.queue_pressure(0, 0) >= 0.8:
			await _capture("17-queue-warning")
			captured_alert = true
		if game.model.overloaded:
			break
	if not captured_alert or not game.model.overloaded:
		push_error("Expected an actionable warning and an idle overload")
		quit(1)
		return
	await _capture("18-queue-overload")
	game.continuous_flow = true
	game.level = 1
	game.run_seed = 1725
	game._reset()
	game.best = 0
	game._menu_action("settings")
	await _capture("19-continuous-flow-settings", true)
	game.suspended = false
	game._attempt(Traffic.EAST, "preview")
	for frame in range(70):
		game.model.step()
		game.town.sync(game.model, 1.0, true, Traffic.DT)
	await _capture("20-continuous-green-light")
	for frame in range(600):
		game.model.step()
		game.town.sync(game.model, 1.0, true, Traffic.DT)
		if game.model.urgent_queue().x >= 0:
			await _capture("21-continuous-change-light")
			break
	game.level = 1
	game.continuous_flow = false
	game._reset("preview", 1725)
	game.suspended = false
	game.menu = "pause"
	for i in range(9000):
		if i % 45 == 0:
			game._attempt(GapPolicy.choose(game.model), "preview")
		game._physics_process(Traffic.DT)
		if game.model.completed or game.model.failed_lane >= 0:
			break
	if not game.model.completed:
		push_error("Expected true clear")
		quit(1)
		return
	await _capture("22-mastered-park-avenue")
	game._start_daily()
	await _capture("23-daily-drive")
	game._leave_daily()
	game._suspend()
	await _capture("24-pause", true)
	game.continuous_flow = true
	game.level = 3
	game.time_choice = TownConditions.TimeOfDay.DAY
	game.weather_choice = TownConditions.Weather.CLEAR
	game.run_seed = 1725
	game._reset()
	game.suspended = false
	game._attempt(Traffic.NORTH, "preview")
	for i in range(18):
		game.model.step()
	await _capture("25-up-down-green")
	game._attempt(Traffic.EAST, "preview")
	for i in range(18):
		game.model.step()
	await _capture("26-left-right-green")
	game.queue_free()
	game = null
	await process_frame
	quit()
