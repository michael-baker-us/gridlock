extends SceneTree
## Render a square app icon from the original in-game geometry.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game: Node3D = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://gridlock-icon-preview.cfg"
	root.add_child(game)
	root.grab_focus()
	await create_timer(0.35).timeout
	game.set_process(false)
	game.set_physics_process(false)
	game.hud.hide()
	var model: Traffic = game.model
	model.due.fill(999999)
	model.swipe(Traffic.NORTH)
	for i in range(34):
		model.step()
	game.town.sync(model, 1.0, true)
	var camera: Camera3D = game.town.camera
	camera.position = camera.global_basis.z * 36.0
	camera.size = 5.7
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/release/screenshots/icon-candidate.png"))
	game.queue_free()
	await process_frame
	call_deferred("quit")
