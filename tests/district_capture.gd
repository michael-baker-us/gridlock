extends SceneTree
## Reproduce the district lighting studies from source or an exported pack.
## Keep the traffic and camera identical across versions and renderers.
const CASES := ["21","22","23-4-3","57-4-1","7","1","32","53","37-3-1","41",
	"6-3-4","30-1-1","4","0","61","16","24","2","51","25",
	"31","75","42","62","23","84","86","119","31-4-3","75-3-1","92-2-4","33"]
const FIRST_ROW := 96
var game: Node3D

func _initialize() -> void:
	call_deferred("run")

func measure(frame: Image) -> Vector2:
	var white := 0
	var clipped := 0
	for y in range(FIRST_ROW,frame.get_height()):
		for x in frame.get_width():
			var c := frame.get_pixel(x,y)
			if minf(c.r,minf(c.g,c.b)) >= 250.0/255.0: white += 1
			if maxf(c.r,maxf(c.g,c.b)) >= 1.0: clipped += 1
	return Vector2(white,clipped) * (100.0/(frame.get_width()*(frame.get_height()-FIRST_ROW)))

func run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Run the visual study with a 3D renderer")
		quit(1)
		return
	root.size = Vector2i(390,844)
	# Let the OS finish the previous renderer's focus transition before
	# attaching the game, which pauses on an application focus loss.
	root.grab_focus()
	for i in 5: await process_frame
	var folder := "user://district-study/%s-%s" % [ProjectSettings.get_setting("application/config/version"),RenderingServer.get_current_rendering_method()]
	folder = ProjectSettings.globalize_path(folder)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_error("Could not create " + folder)
		quit(1)
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://district-study-%d.cfg" % OS.get_process_id()
	root.add_child(game)
	game.sound_enabled = false
	game.haptics_enabled = false
	game.set_process(false)
	game.set_physics_process(false)
	var results := PackedStringArray(["scene,white,clipped_channel"])
	for key: String in CASES:
		var spec := key.split("-")
		game.level = int(spec[0])
		game.time_choice = int(spec[1]) if spec.size()>1 else TownConditions.TimeOfDay.DAY
		game.weather_choice = int(spec[2]) if spec.size()>2 else TownConditions.Weather.CLEAR
		game.window_active = true
		game.at_title = false
		game._reset("view",1725)
		await process_frame
		game.window_active = true
		game.set_process(false)
		game.set_physics_process(false)
		game.suspended = false
		for tick in 399:
			if tick%45 == 0:
				var heading := GapPolicy.choose(game.model)
				if heading>=0: game._attempt(heading,"test")
			game._physics_process(Traffic.DT)
			game._process(Traffic.DT)
		game.hud.queue_redraw()
		for i in 5: await process_frame
		RenderingServer.force_draw(false)
		var frame := root.get_texture().get_image()
		if game.suspended or frame.get_size()!=root.size or frame.save_png(folder.path_join(key+".png")) != OK:
			push_error("Failed to capture "+key+" at 390 × 844. Keep the game in the foreground.")
			quit(1)
			return
		var stats := measure(frame)
		results.append("%s,%.3f,%.3f" % [key,stats.x,stats.y])
	var report := FileAccess.open(folder.path_join("highlights.csv"),FileAccess.WRITE)
	if not report:
		quit(1)
		return
	report.store_string("\n".join(results)+"\n")
	report.close()
	print("District study saved %d scenes to %s" % [CASES.size(),folder])
	game.queue_free()
	await process_frame
	quit()
