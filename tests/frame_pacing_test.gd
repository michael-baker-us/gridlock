extends SceneTree
## Deterministic motion checks. Live frame intervals are measured separately.
const Budget := preload("res://scripts/render_budget.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _budget() -> void:
	var budget := Budget.new()
	var large := Vector2i(3024, 1964)
	var initial := budget.scale_for(large)
	check(initial < 1 and budget.scale_for(Vector2i(390, 844)) == 1, "Leave small buffers alone")
	var now := 1000000
	budget.sample(now)
	for i in 90:
		now += 33333 if i == 2 else 16667
		budget.sample(now)
	check(budget.tier == 0, "An isolated late frame is harmless")
	for i in 150:
		now += 33333
		budget.sample(now)
	check(budget.tier == 2 and budget.scale_for(large) < initial, "Sustained dropped frames lower the 3D cost")
	budget.reset_sample()
	budget.sample(now + 9000000)
	check(budget.tier == 2, "Pausing does not reset quality or count background time")
	now += 9000000
	for i in 1800:
		now += 16667
		budget.sample(now)
	check(budget.tier == 0, "Sustained smooth playback restores full detail")

func _cadence() -> void:
	var motion := preload("res://scripts/traffic_clock.gd").new()
	var model := Traffic.new(1725, WorldTour.FIRST)
	var last := 0.0
	# Alternate 11 and 22 ms deliveries, as observed in WebKit. A car at
	# cruising speed should move close to one tick on each display refresh.
	for i in 120:
		model.tick = i
		var fraction := 0.7 if i % 2 == 0 else 0.36
		var alpha := motion.sample(model, fraction, Traffic.DT)
		check(alpha >= 0.0 and alpha <= 1.0, "No position past the simulated bumper")
		if i > 40:
			check(absf(i + alpha - last - 1.0) < 0.08, "Steady motion despite uneven frame delivery")
		last = i + alpha
	model.tick += 5
	check(is_equal_approx(motion.sample(model, 0.4, 0.08), 0.4), "Dropped frames resync to the current tick")
	motion.reset()
	check(is_equal_approx(motion.sample(model, 0.1, Traffic.DT), 0.1), "Pause drops old timing history")

func _replay(town: Town) -> void:
	var film := preload("res://scripts/tour_replay.gd").new()
	var model := Traffic.new(1725, WorldTour.FIRST)
	for lane in model.lanes: lane.clear()
	var start := model.stop_for(0) - 1.0
	var car := model._add_vehicle(0, 1, start)
	car.speed = Traffic.CAR_SPEED
	model.tick = 4
	film.capture(model)
	car.front += car.speed * Traffic.DT * 4
	model.tick = 8
	film.capture(model)
	town.clear_vehicles()
	film.begin(model)
	for i in range(1, 5):
		film.update(town, Traffic.DT, false)
		var front := start + car.speed * Traffic.DT * i
		var expected := model.world(0, front - car.length * 0.5) + Vector3.UP * 0.10
		check(expected.distance_to(town.vehicles[car.id].position) < 0.0001, "Replay moves between saved poses")
	check(model.tick == 8 and film.frames.size() == 2, "Replay never steps the recorded model")

func _accessories(town: Town, model: Traffic) -> void:
	town.clear_vehicles()
	var car := model._add_vehicle(0, 1, model.stop_for(0))
	car.role = "fire"
	var engine := town._vehicle(car)
	check(engine.police_marker.visible and engine.police_marker.material_override == engine.solid.material_override, "First beacon uses the vehicle shader")
	town._retire_vehicle(engine)
	car.role = ""
	car.service = 2
	var truck := town._vehicle(car)
	check(truck == engine and not truck.police_marker.visible and truck.tow_marker.visible, "Reused emergency car shows only its tow gear")
	check(truck.tow_marker.material_override == truck.solid.material_override, "Tow gear uses the vehicle shader")
	town._retire_vehicle(truck)
	town.set_conditions(TownConditions.TimeOfDay.NIGHT, TownConditions.Weather.RAIN)
	for marker in [truck.police_marker, truck.tow_marker]:
		check(marker.material_override == town.active_vehicle_material, "Pooled accessories follow night and weather")

func _run() -> void:
	_budget()
	_cadence()
	var game: Node3D = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://frame-test-%d.cfg" % OS.get_process_id()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.window_active = true
	game.sound_enabled = false
	game.reduced_motion = false
	var town: Town = game.town
	var original: Traffic = game.model
	var samples := 0
	for step in 240:
		game._process(Traffic.DT * 0.5)
		var traffic: Traffic = game.preview
		if step % 2 != 0: continue
		# A display refresh between physics steps must show a new position.
		for lane in traffic.lanes:
			for car: Traffic.Vehicle in lane:
				if car.segment < 0 or car.front - car.previous < 0.001: continue
				var middle := (car.front + car.previous - car.length) * 0.5
				var expected := traffic.world(car.lane, middle) + Vector3.UP * 0.10
				check(expected.distance_to(town.vehicles[car.id].position) < 0.0001, "Preview uses fractional car position")
				samples += 1
	check(samples > 30 and game.preview.tick == 120, "Two seconds at 120 Hz advances exactly 120 traffic ticks")
	check(original.tick == 0 and original.commands.is_empty(), "Demo leaves the opening unchanged")
	game._suspend()
	game._process(0.1)
	check(game.preview.tick == 120, "Pause holds demo traffic")
	game._resume()
	game._attempt(Traffic.NORTH, "test")
	check(game.preview == null and game.model == original, "Starting a drive drops the demo")
	for i in 4:
		game.slow_ticks = 36 - i / 2
		check(is_equal_approx(game._traffic_fraction(0.5 * (i % 2)), i * 0.25), "Recovery spans both physics ticks")
	game.slow_ticks = 0
	check(game._traffic_fraction(0.75) == 0.75, "Normal interpolation resumes")
	_replay(town)
	_accessories(town, original)
	if ResourceLoader.exists(Town.VEHICLE_LIBRARY):
		var baked := load(Town.VEHICLE_LIBRARY)
		var library: Dictionary = baked.get_meta("templates")
		var accessories: Dictionary = baked.get_meta("service_meshes", {})
		for tow in [true, false]:
			check(accessories.get(tow) is ArrayMesh, "Export includes batched service equipment")
		for key in library:
			check(not library[key].indices[0].is_empty() and not library[key].indices[3].is_empty(), "Body and brake slots survive export: " + str(key))
		check(library.has("1") and library.has("2") and library.has("2bus"), "Export includes both sizes and local vehicles")
	var save_path: String = game.save_path
	game.queue_free()
	await process_frame
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path + suffix))
	print("Frame pacing: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))
