extends SceneTree
## Visual geometry checks for all street extensions, the river deck and circle.
var game: Node3D
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://gridlock-scenery-test.cfg"
	root.add_child(game)
	await process_frame
	game.sound_enabled = false
	game.haptics_enabled = false
	for resolution in [Vector2i(375, 667), Vector2i(430, 932)]:
		root.size = resolution
		await process_frame
		for level in range(Traffic.LEVEL_COUNT):
			game.level = level
			game._reset()
			game.set_process(false)
			game.set_physics_process(false)
			await process_frame
			game._update_safe_area()
			var town: Town = game.town
			var model: Traffic = game.model
			var view := root.get_visible_rect()
			for units in [1, 2]:
				var tint: Color = Traffic.PALETTE[0]
				var stopped_mesh := town._vehicle_mesh(units, tint, true)
				var moving_mesh := town._vehicle_mesh(units, tint, false)
				check(stopped_mesh.get_surface_count() == 1 and moving_mesh.get_surface_count() == 1 and stopped_mesh != moving_mesh, "Each vehicle palette and brake state has one solid mesh")
				var colors: PackedColorArray = stopped_mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
				var body_color := false
				var brake_color := false
				var marker_present := false
				for color in colors:
					body_color = body_color or color.to_html() == tint.to_html()
					brake_color = brake_color or color.to_html() == Town.BRAKE_ON.to_html()
					marker_present = marker_present or color == Town.BODY_SLOT or color == Town.ROOF_SLOT or color == Town.BRAKE_SLOT
				check(body_color and brake_color and not marker_present, "Car and van palette and brake lights survive mesh combination")
			check(town.vehicle_shadows.multimesh.visible_instance_count == town.vehicles.size(), "One instanced shadow per live vehicle")
			for lane in range(model.lane_count()):
				var limits := town._road_limits(lane)
				var start := town.camera.unproject_position(model.linear_world(lane, limits.x))
				var finish := town.camera.unproject_position(model.linear_world(lane, limits.y))
				check(not view.has_point(start) and not view.has_point(finish), "Road continues beyond both edges on level %d lane %d" % [level + 1, lane])
				check(town.exit_paths[lane].get_baked_length() > 12.0, "Departure path continues beyond gameplay")
				check(not town._clear_of_roads(model.world(lane, limits.x / 2), 1.6), "Extended roadway remains free of scenery")
			if level == 2:
				for i in range(16):
					var angle := i * TAU / 16.0
					var world := Town.ROUNDABOUT_CENTER + Vector3(cos(angle), 0, sin(angle)) * Town.ROUNDABOUT_RADIUS
					check(view.has_point(town.camera.unproject_position(world)), "Entire circle fits the portrait view")
				for lane in [1, 3]:
					var curve := model.roads[lane].turn
					var minimum := INF
					for offset in range(0, ceili(curve.get_baked_length() * 10)):
						minimum = minf(minimum, curve.sample_baked(offset / 10.0, true).distance_to(Town.ROUNDABOUT_CENTER))
					check(minimum > 1.35, "Controlled curve clears raised center island")
			# Genuine scored vehicles keep their visible motion beyond the final
			# model exit and eventually return to the visual pool.
			model.due.fill(999999)
			model.swipe(Traffic.EAST if level != 3 else Traffic.NORTH)
			if level == 2:
				model.swipe(Traffic.SOUTH)
			var saw_departure := false
			for tick in range(720):
				if tick % 30 == 0:
					if level == 3:
						model.swipe(Traffic.NORTH)
					elif level == 2:
						model.swipe(Traffic.EAST)
						model.swipe(Traffic.SOUTH)
				model.step()
				model.take_events()
				town.sync(model, 1.0, true, Traffic.DT)
				saw_departure = saw_departure or not town.departing.is_empty()
			check(saw_departure and town.departing.is_empty(), "Vehicles coast off screen then retire at level %d" % (level + 1))
			check(model.score == model.cleared * 10, "Visual extension does not affect scoring")
			town.clear_vehicles()
			check(town.vehicle_shadows.multimesh.visible_instance_count == 0, "Reset removes every pooled vehicle shadow")
	game.queue_free()
	game = null
	await process_frame
	print("Scenery: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
