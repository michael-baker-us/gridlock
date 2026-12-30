extends SceneTree
## Build the original static neighborhood meshes into compact scene resources.
## Called from the release export snapshot; development keeps procedural art.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(390, 844)
	await process_frame
	var directory := ProjectSettings.globalize_path("res://assets/neighborhoods")
	var error := DirAccess.make_dir_recursive_absolute(directory)
	if error != OK:
		push_error("Unable to create neighborhood asset directory")
		quit(1)
		return
	var layouts := range(Traffic.LEVEL_COUNT)
	for id in Traffic.City.TRIALS:
		var trial := Traffic.new(1701,id,0,true,true,"trial")
		if Town.board_scenery_path(trial) != Town.scenery_path(id):
			layouts.append(id)
	for index in layouts.size():
		var level: int = layouts[index]
		var started := Time.get_ticks_msec()
		var town := Town.new()
		town.board = Traffic.new(1701,level,0,false,true,"trial" if index >= Traffic.LEVEL_COUNT else "")
		town.force_procedural = true
		root.add_child(town)
		if index == 0 and town.bake_vehicle_library() != OK:
			push_error("Unable to bake vehicle templates")
			quit(1)
			return
		if not town.scenery_bounds_errors.is_empty():
			push_error("Level %d scenery footprint errors: %s" % [level + 1, town.scenery_bounds_errors])
			town.queue_free()
			quit(1)
			return
		var scenery := Node3D.new()
		scenery.name = "Neighborhood"
		scenery.set_meta("district_mask", town.district_mask)
		scenery.set_meta("lamp_positions", town.lamp_positions)
		scenery.set_meta("composition", town.scenery_composition)
		scenery.set_meta("sites", town.scenery_sites)
		scenery.set_meta("skipped_sites", town.scenery_skipped)
		scenery.set_meta("access", town.scenery_access)
		scenery.set_meta("supports", town.support_bounds)
		scenery.set_meta("landmarks", town.landmark_bounds)
		for name in ["TownScenery", "TownShadows"]:
			var original := town.get_node(name) as MeshInstance3D
			var copy := MeshInstance3D.new()
			copy.name = original.name
			copy.mesh = original.mesh
			copy.material_override = original.material_override
			copy.cast_shadow = original.cast_shadow
			scenery.add_child(copy)
			copy.owner = scenery
		for original: Label3D in town.find_children("*", "Label3D", true, false):
			var copy := original.duplicate() as Label3D
			scenery.add_child(copy)
			copy.transform = town.global_transform.affine_inverse() * original.global_transform
			copy.owner = scenery
		var packed := PackedScene.new()
		var pack_error := packed.pack(scenery)
		if pack_error == OK:
			pack_error = ResourceSaver.save(packed, Town.board_scenery_path(town.board), ResourceSaver.FLAG_COMPRESS)
		scenery.free()
		town.queue_free()
		await process_frame
		if pack_error != OK:
			push_error("Unable to bake level %d: %s" % [level + 1, error_string(pack_error)])
			quit(1)
			return
		print("Baked level %d in %d ms" % [level + 1, Time.get_ticks_msec() - started])
	for key in SpecialShift.KEYS:
		var special := SpecialTown.new()
		match key:
			"canal": special.shift = CanalShift.new(1701, 0)
			"pine_pass": special.shift = RailShift.new(1701, 0)
			"beacon": special.shift = AirShift.new(1701, 0)
		special.force_procedural = true
		root.add_child(special)
		var original := special.get_node("DispatchScenery") as MeshInstance3D
		var copy := MeshInstance3D.new()
		copy.name = "DispatchScenery"
		copy.mesh = original.mesh
		copy.material_override = original.material_override
		copy.cast_shadow = original.cast_shadow
		copy.set_meta("district_mask",special.district_mask)
		var packed := PackedScene.new()
		var pack_error := packed.pack(copy)
		if pack_error == OK:
			pack_error = ResourceSaver.save(packed, SpecialTown.special_scenery_path(key), ResourceSaver.FLAG_COMPRESS)
		copy.free()
		special.queue_free()
		await process_frame
		if pack_error != OK:
			push_error("Unable to bake special " + key)
			quit(1)
			return
		print("Baked special " + key)
	# Exercise immediate transitions through the saved assets, including
	# prefetched scenes that may still be loading while the next board opens.
	var game: Node3D = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://gridlock-baked-verification.cfg"
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	for level in range(Traffic.LEVEL_COUNT):
		game.level = level
		game._reset()
		var scenery := game.town.get_node_or_null("Neighborhood/TownScenery") as MeshInstance3D
		var shadows := game.town.get_node_or_null("Neighborhood/TownShadows") as MeshInstance3D
		if game.town.district_mask == null or not game.town.baked_scenery or game.town.scenery_composition != NeighborhoodArt.COMPOSITIONS[level] or game.town.scenery_sites.is_empty() or scenery == null or shadows == null or scenery.mesh.surface_get_array_len(0) < 500 or shadows.mesh.surface_get_array_len(0) < 10 or game.ring_pulses.size() != Traffic.CROSSING_COUNTS[level]:
			push_error("Baked scenery verification failed for level %d" % (level + 1))
			game.queue_free()
			await process_frame
			quit(1)
			return
		print("Verified baked level %d (%d solid vertices)" % [level + 1, scenery.mesh.surface_get_array_len(0)])
	for key in SpecialShift.KEYS:
		game._start_special(key, 1701)
		var scenery := game.special_town.get_node_or_null("DispatchScenery") as MeshInstance3D
		if scenery == null or scenery.mesh.surface_get_array_len(0) < 100:
			push_error("Baked special verification failed for " + key)
			quit(1)
			return
		game._end_special()
		print("Verified baked special " + key)
	game.queue_free()
	await process_frame
	quit()
