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
	for level in range(Traffic.LEVEL_COUNT):
		var started := Time.get_ticks_msec()
		var town := Town.new()
		town.board = Traffic.new(1701, level)
		town.force_procedural = true
		root.add_child(town)
		var scenery := Node3D.new()
		scenery.name = "Neighborhood"
		scenery.set_meta("lamp_positions", town.lamp_positions)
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
			pack_error = ResourceSaver.save(packed, Town.scenery_path(level), ResourceSaver.FLAG_COMPRESS)
		scenery.free()
		town.queue_free()
		await process_frame
		if pack_error != OK:
			push_error("Unable to bake level %d: %s" % [level + 1, error_string(pack_error)])
			quit(1)
			return
		print("Baked level %d in %d ms" % [level + 1, Time.get_ticks_msec() - started])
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
		if not game.town.baked_scenery or scenery == null or shadows == null or scenery.mesh.surface_get_array_len(0) < 500 or shadows.mesh.surface_get_array_len(0) < 10 or game.ring_pulses.size() != Traffic.CROSSING_COUNTS[level]:
			push_error("Baked scenery verification failed for level %d" % (level + 1))
			game.queue_free()
			await process_frame
			quit(1)
			return
		print("Verified baked level %d (%d solid vertices)" % [level + 1, scenery.mesh.surface_get_array_len(0)])
	game.queue_free()
	await process_frame
	quit()
