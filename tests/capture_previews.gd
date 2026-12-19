extends SceneTree
## Authentic screenshots of all four boards.
const OUTPUT := "res://build/release-1.4.0/screenshots"
var game: Node3D
func _initialize() -> void:
	call_deferred("_run")

func _capture(name: String, pause_state: bool = false) -> void:
	await process_frame
	game.window_active = true
	game.suspended = pause_state
	game.set_process(false)
	game.set_physics_process(false)
	game.town.sync(game.model, 1.0, game.reduced_motion)
	game.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUTPUT + "/" + name + ".png"))

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	game = load("res://scenes/main.tscn").instantiate()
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
	game.sound_enabled = false
	game.haptics_enabled = false
	for level in range(4):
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
	game.suspended = true
	game.unlocked_level = 3
	await _capture("05-level-picker", true)
	game.suspended = false
	game.ring_pulses.fill(0.0)
	game.batch_pulse = 0.0
	game.last_batch = 0
	game.run_seed = 1725
	game._reset()
	game.best = 0
	var captured_backup := false
	for i in range(10800):
		if i % 45 == 0:
			game.model.swipe(int(i / 45) % 4)
		game.model.step()
		game.model.take_events()
		game.best = maxi(game.best, game.model.score)
		game.town.sync(game.model, 1.0, true, Traffic.DT)
		if not captured_backup and game.model.blocked_count() == 1:
			await _capture("06-recoverable-backup")
			captured_backup = true
		if game.model.failed_lane >= 0:
			break
	if not captured_backup or game.model.failed_lane < 0:
		push_error("Expected recoverable and terminal gridlock preview states")
		quit(1)
		return
	await _capture("07-gridlock")
	game.queue_free()
	game = null
	await process_frame
	quit()
