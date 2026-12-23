extends SceneTree
## Matched traffic and camera captures for reviewing neighborhood art.
var game: Node3D
var output := "res://build/streetscapes/after"
var sizes: Array[Vector2i] = [Vector2i(375, 667), Vector2i(390, 844), Vector2i(430, 932)]
var levels: Array[int] = []
var extra_conditions := false
var diagnostics := false
var tour := false

func _initialize() -> void:
	call_deferred("_run")

func capture(filename: String, show_hud: bool = true) -> void:
	game.hud.visible = show_hud
	game.window_active = true
	game.suspended = false
	game._update_safe_area()
	game.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output.path_join(filename + ".png")))
	game.hud.visible = true

func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
		elif argument.begins_with("--levels="):
			for value in argument.trim_prefix("--levels=").split(","):
				levels.append(int(value) - 1)
		elif argument == "--conditions":
			extra_conditions = true
		elif argument == "--diagnostics":
			diagnostics = true
		elif argument == "--tour":
			tour = true
		elif argument == "--standard-only":
			sizes = [Vector2i(390, 844)]
	if levels.is_empty():
		for level in range(Traffic.LEVEL_COUNT):
			levels.append(level)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	game = load("res://scenes/main.tscn").instantiate()
	game.direct_run = true
	game.save_path = "user://gridlock-streetscape-capture.cfg"
	root.add_child(game)
	await process_frame
	root.grab_focus()
	game.set_process(false)
	game.set_physics_process(false)
	game.continuous_flow = true
	game.difficulty = ArrivalDirector.Difficulty.NORMAL
	game.sound_enabled = false
	game.haptics_enabled = false
	if tour:
		await capture_terminal_tour()
		game.queue_free()
		await process_frame
		quit()
		return
	for size in sizes:
		root.size = size
		await process_frame
		for level in levels:
			game.level = level
			game.time_choice = TownConditions.TimeOfDay.DAY
			game.weather_choice = TownConditions.Weather.CLEAR
			game.learned_directions = 0
			game.learned_multi = false
			game.learned_roundabout = false
			game._reset("preview", 1725)
			var prefix := "%02d-%dx%d" % [level + 1, size.x, size.y]
			await capture(prefix + "-opening")
			for frame in range(650):
				if frame % 45 == 0:
					game.model.swipe(GapPolicy.choose(game.model))
				game.model.step()
				game.model.take_events()
				game.town.sync(game.model, 1.0, true, Traffic.DT)
			await capture(prefix + "-active")
			if size == Vector2i(390, 844):
				await capture(prefix + "-scenery", false)
				if diagnostics:
					await capture_overhead(prefix)
					await capture_warning(prefix)
				if extra_conditions and not diagnostics:
					for condition in [[TownConditions.TimeOfDay.NIGHT, TownConditions.Weather.RAIN, "night-rain"], [TownConditions.TimeOfDay.MORNING, TownConditions.Weather.SNOW, "morning-snow"], [TownConditions.TimeOfDay.SUNSET, TownConditions.Weather.FOG, "sunset-fog"]]:
						game.time_choice = condition[0]
						game.weather_choice = condition[1]
						game._change_conditions()
						await capture(prefix + "-" + condition[2])
	game.queue_free()
	await process_frame
	quit()

## Review actual placed footprints in the orthographic top view. The debug
## geometry lives outside Town and is never included in a release.
func capture_overhead(prefix: String) -> void:
	var town: Town = game.town
	var camera := town.camera
	var original := camera.transform
	var original_size := camera.size
	var marker := MeshInstance3D.new()
	var outlines := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	outlines.surface_begin(Mesh.PRIMITIVE_LINES, material)
	for site in town.scenery_sites:
		var polygon: PackedVector2Array = site.polygon
		var y: float = site.position.y + site.height + 0.11
		for i in range(polygon.size()):
			for p in [polygon[i], polygon[(i + 1) % polygon.size()]]:
				outlines.surface_set_color(Color("#375b68"))
				outlines.surface_add_vertex(Vector3(p.x, y, p.y))
	for link in town.scenery_access:
		for p: Vector3 in [link.door, link.end]:
			outlines.surface_set_color(Color("#d37f37"))
			outlines.surface_add_vertex(p + Vector3.UP * 0.09)
	outlines.surface_end()
	marker.mesh = outlines
	town.add_child(marker)
	game.hud.visible = false
	camera.position = Vector3(0, 42, 0)
	camera.look_at(Vector3.ZERO, Vector3.FORWARD)
	camera.size = 45
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output.path_join(prefix + "-footprints.png")))
	camera.transform = original
	camera.size = original_size
	marker.queue_free()
	game.hud.visible = true
	await process_frame

func capture_warning(prefix: String) -> void:
	game._reset("preview", 1725)
	for i in range(2200):
		game.model.step()
		game.model.take_events()
		game.town.sync(game.model, 1.0, true, Traffic.DT)
		if game.model.overloaded:
			await capture(prefix + "-overload")
			return

func capture_terminal_tour() -> void:
	root.size = Vector2i(390, 844)
	await process_frame
	game.level = Traffic.RETURN_ROAD
	game.time_choice = TownConditions.TimeOfDay.DAY
	game.weather_choice = TownConditions.Weather.CLEAR
	game._reset("preview", 1725)
	game.window_active = true
	game.suspended = false
	game._update_safe_area()
	var sequence := output.path_join("terminal-tour")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(sequence))
	for tick in range(960):
		if tick % 45 == 0:
			game.model.swipe(GapPolicy.choose(game.model))
		game.model.step()
		game.model.take_events()
		game.town.sync(game.model, 1.0, true, Traffic.DT)
		if tick % 6 == 0:
			game.hud.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path(sequence.path_join("%04d.jpg" % (tick / 6))), 0.92)
