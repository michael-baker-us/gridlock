extends SceneTree
## Every weather/time combination on each authored board, including baked
## meshes, active traffic, saves and the actual pause-menu input path.

var game: Node3D
var checks := 0
var failures := 0
var save_path := "user://gridlock-conditions-test-%d.cfg" % OS.get_process_id()
const OUTPUT := "res://build/release-1.21.0/screenshots"

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func tap(at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = at
		event.pressed = pressed
		game._input(event)

func capture(name: String, level: int, time_of_day: int, weather: int) -> void:
	game.level = level
	game.time_choice = time_of_day
	game.weather_choice = weather
	game._reset("preview", 1725)
	game.suspended = false
	game.window_active = true
	game._attempt(Traffic.NORTH, "preview")
	for i in range(32):
		game._physics_process(Traffic.DT)
		game._process(Traffic.DT)
	game.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUTPUT + "/" + name + ".png"))

func check_skyline() -> void:
	var light := Town.DistrictLight.new()
	var bounds := AABB(Vector3(-1,0,-1),Vector3(2,2,2))
	var elevated := Transform3D(Basis.IDENTITY,Vector3.UP*4.0)
	var center := (Town.DistrictLight.SIZE*Town.DistrictLight.SIZE/2+Town.DistrictLight.SIZE/2)*4
	light.stamp(bounds,elevated,TownConditions.Surface.UPLIT,Color.WHITE)
	check(light.pixels[center]==0 and light.pixels[center+3]==191, "A high beam contributes height without ground mass")
	light.stamp(bounds,Transform3D.IDENTITY,TownConditions.Surface.SCENERY,Color.WHITE)
	light.stamp(bounds,Transform3D.IDENTITY,TownConditions.Surface.LAMP,Color.WHITE)
	light.stamp(bounds,Transform3D.IDENTITY,TownConditions.Surface.DISPLAY,Color.BLUE)
	for i in 3:
		check(light.pixels[center+i]==255,"The ground, warm and cool channels remain independent")
	check(light.pixels[center+3]==191 and light.pixels[3]==0,"Shorter overlaps preserve the skyline and leave the open sky clear")

func _run() -> void:
	check_skyline()
	game = load("res://scenes/main.tscn").instantiate()
	game.direct_run = true
	game.save_path = save_path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.window_active = true
	game.sound_enabled = false
	game.haptics_enabled = false
	game.reduced_motion = false
	game.suspended = false
	for level in range(Traffic.LEVEL_COUNT):
		game.level = level
		game.time_choice = TownConditions.TimeOfDay.DAY
		game.weather_choice = TownConditions.Weather.CLEAR
		game._reset("preview", 1725)
		var town: Town = game.town
		var model: Traffic = game.model
		var solid: MeshInstance3D = town.town_solids.front()
		var mesh := solid.mesh
		var uv: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		check(uv.size() == mesh.surface_get_array_len(0), "Scenery includes weather surface data")
		check(Array(uv).any(func(value): return value.x == TownConditions.Surface.ASPHALT), "Asphalt has its own weather treatment")
		var district := town.district_mask
		check(district != null and district.get_width() == Town.DistrictLight.SIZE, "The board provides a district lighting texture")
		check(town.atmosphere_material.get_shader_parameter("skyline_height") == Town.DistrictLight.HEIGHT, "Shader and baker share the height range")
		if town.span_bridge:
			var cut := town.span_bridge.channel
			check(town.atmosphere_material.get_shader_parameter("channel").is_equal_approx(Vector4(cut.position.x,cut.position.y,cut.end.x,cut.end.y)), "The water follows both banks")
			check(Array(uv).any(func(value): return value.x == TownConditions.Surface.UPLIT), "The bridge has structural lighting")
		if not model.tour.is_empty():
			var edges := 0
			for v in uv:
				if not is_zero_approx(v.y):
					edges += 1
					if v.x != TownConditions.Surface.ASPHALT or absf(v.y) > 1.0:
						edges = -1
						break
			check(edges > 0, "Only World Tour asphalt carries bounded gutter coordinates")
		var camera_transform := town.camera.transform
		var original_vehicle: Town.CarVisual = town.vehicles.values().front()
		var original_position := original_vehicle.position
		var original_mesh := original_vehicle.solid.mesh
		for time in range(1, TownConditions.TIME_NAMES.size()):
			for weather in range(1, TownConditions.WEATHER_NAMES.size()):
				game.time_choice = time
				game.weather_choice = weather
				game._change_conditions()
				check(game.town == town and game.model == model and model.tick == 0 and model.commands.is_empty(), "Condition applied with no simulation reset")
				check(town.district_mask == district and town.atmosphere_material.get_shader_parameter("district") == district, "Changing conditions reuses the district lighting texture")
				check(town.time_of_day == time and town.weather == weather and solid.mesh == mesh and town.camera.transform == camera_transform, "Runtime combination preserves authored geometry and framing")
				check(original_vehicle.position == original_position and original_vehicle.solid.mesh == original_mesh and original_vehicle.solid.material_override == town.active_vehicle_material, "Existing cars receive lighting without replacement")
				check(game.precipitation.visible == (weather in [3, 4, 5]) and town.headlights.multimesh.visible_instance_count == (town.vehicles.size() if town.lights_on else 0), "Effects match conditions")
	# Real touch path from a live run. Auto resolves consistently for replay.
	game.level = 1
	game.time_choice = TownConditions.TimeOfDay.AUTO
	game.weather_choice = TownConditions.Weather.AUTO
	game._reset("preview", 1725)
	var original_time: int = game.town.time_of_day
	var original_weather: int = game.town.weather
	game._reset("same_seed", 1725)
	check(game.town.time_of_day == original_time and game.town.weather == original_weather, "Automatic conditions repeat an identical seed")
	game._attempt(Traffic.NORTH, "test")
	for i in range(60):
		game._physics_process(Traffic.DT)
	var model: Traffic = game.model
	var tick: int = model.tick
	var commands := model.commands.duplicate()
	var pressure := model.pressure.duplicate(true)
	game._suspend()
	tap(game.hud.action_rect("conditions").get_center())
	check(game.menu == "conditions", "Conditions accessible from pause")
	tap(game.hud.action_rect("time_%d" % TownConditions.TimeOfDay.NIGHT).get_center())
	tap(game.hud.action_rect("weather_%d" % TownConditions.Weather.SNOW).get_center())
	check(game.town.time_of_day == TownConditions.TimeOfDay.NIGHT and game.town.weather == TownConditions.Weather.SNOW, "Menu applies both independently")
	check(game.model == model and model.tick == tick and model.commands == commands and model.pressure == pressure, "Weather preview preserves run exactly")
	var elapsed: float = game.weather_clock
	game._process(1.0)
	check(game.weather_clock == elapsed, "Pause freezes particles")
	tap(game.hud.action_rect("dismiss").get_center())
	check(not game.suspended and game.model == model, "Resume preserves the original traffic")
	game.reduced_motion = true
	game._process(0.1)
	check(game.weather_clock == elapsed, "Reduced motion freezes precipitation")
	game.reduced_motion = false
	game._process(0.1)
	check(game.weather_clock > elapsed, "Normal precipitation animates")
	game.time_choice = TownConditions.TimeOfDay.AUTO
	game.weather_choice = TownConditions.Weather.AUTO
	game._load()
	check(game.time_choice == TownConditions.TimeOfDay.NIGHT and game.weather_choice == TownConditions.Weather.SNOW, "Manual preferences survive saving and loading")
	game.level = 3
	game._reset("level_select")
	check(game.town.time_of_day == TownConditions.TimeOfDay.NIGHT and game.town.weather == TownConditions.Weather.SNOW, "Manual choices follow neighborhood transitions")
	var combos: Dictionary = {}
	for seed_value in range(100):
		combos[Vector2i(TownConditions.time_for(0, seed_value), TownConditions.weather_for(0, seed_value))] = true
	check(combos.size() == 20, "Automatic conditions provide every concrete combination")
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
		await capture("weather-01-day-clear", 0, 2, 1)
		await capture("weather-02-morning-clear", 0, 1, 1)
		await capture("weather-03-sunset-clear", 0, 3, 1)
		await capture("weather-04-night-clear", 0, 4, 1)
		await capture("weather-05-overcast", 0, 2, 2)
		await capture("weather-06-rain", 0, 2, 3)
		await capture("weather-07-snow", 0, 2, 4)
		await capture("weather-08-fog", 0, 2, 5)
		await capture("weather-09-city-night-rain", 3, 4, 3)
		await capture("weather-10-hilltop-snow", 6, 1, 4)
		await capture("weather-11-coast-fog", 7, 3, 5)
		await capture("weather-12-crescent-night-snow", 10, 4, 4)
		game._suspend()
		tap(game.hud.action_rect("conditions").get_center())
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUTPUT + "/weather-13-picker.png"))
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("Conditions: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
