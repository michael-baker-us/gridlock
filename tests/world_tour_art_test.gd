extends SceneTree
## Verify authored parcels and board selection for every destination.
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
	for board in range(WorldTour.FIRST, Traffic.LEVEL_COUNT):
		game.level = board
		game._reset("test",1725)
		await process_frame
		var town: Town = game.town
		var roles: Array = town.scenery_sites.map(func(record): return record.role)
		var anchors: Array = roles.filter(func(role): return not role.begins_with("Outer") and not role.begins_with("Tree"))
		print("%d %s: %d parcels, %s; %d bounds errors" % [board,Traffic.LEVEL_NAMES[board],roles.size(),str(anchors),town.scenery_bounds_errors.size()])
		for error in town.scenery_bounds_errors:
			print(error)
		failures += int(anchors.is_empty() or not town.scenery_bounds_errors.is_empty())
	print("World tour scenery: %d boards with errors" % failures)
	quit(int(failures>0))
