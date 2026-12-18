extends SceneTree
## Authentic screenshots of all four boards.
const OUTPUT := "res://build/release-1.1.1/screenshots"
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
	for level in range(4):
		game.level = level
		game._reset()
		game.best = 0
		await _capture("%02d-%s" % [level + 1, Traffic.LEVEL_NAMES[level].to_lower().replace(" ", "-")])
		if level == 1 or level == 3:
			game._attempt(Traffic.EAST if level == 1 else Traffic.NORTH, "preview")
			for i in range(20):
				game.model.step()
			await _capture("%02d-global-swipe" % (level + 1))
	game.suspended = true
	game.unlocked_level = 3
	await _capture("05-level-picker", true)
	game.suspended = false
	for i in range(1000):
		game.model.step()
		if game.model.failed_lane >= 0:
			break
	await _capture("06-gridlock")
	game.queue_free()
	game = null
	await process_frame
	quit()
