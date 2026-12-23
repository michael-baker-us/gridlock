extends SceneTree
## Verify the actual feature for each destination, including baked exports.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(390,844)
	var game = load("res://scenes/main.tscn").instantiate()
	game.direct_run = true
	game.save_path = "user://world-tour-art-%d.cfg" % OS.get_process_id()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	var failures := 0
	var seen := {}
	for board in range(WorldTour.FIRST, Traffic.LEVEL_COUNT):
		game.level = board
		game._reset("test",1725)
		await process_frame
		var town: Town = game.town
		var city: String = Traffic.LEVEL_NAMES[board]
		var model: String = TourLandmarks.MODELS[city][0]
		var sites := town.scenery_sites.filter(func(record: Dictionary) -> bool: return record.role == model)
		if sites.size()!=1 or seen.has(model):
			push_error("%s requires its own %s" % [city,model])
			failures += 1
			continue
		seen[model] = true
		var site: Dictionary = sites.front()
		var frame := town.scenery_focus
		var camera := town.camera.global_basis
		var base: Vector3 = site.position
		var center := Vector2(base.dot(camera.x),base.dot(camera.y))
		var top := center + Vector2(0, float(site.height) * camera.y.y)
		var fraction: float = site.size.x / frame.size.x
		print("%s %s %.1f%% width, %d bounds errors" % [city,model,100*fraction,town.scenery_bounds_errors.size()])
		for error in town.scenery_bounds_errors:
			print(error)
		var art := Streetscape.new(town)
		if not frame.has_point(center) or not frame.has_point(top) or fraction < 0.30 \
				or art._hides_approach(base,site.size,site.yaw,site.height) or not town.scenery_bounds_errors.is_empty():
			push_error("Check landmark framing and road clearance in " + city)
			failures += 1
	print("World tour scenery: %d distinct landmarks, %d boards with errors" % [seen.size(),failures])
	quit(int(failures>0 or seen.size()!=WorldTour.COUNT))
