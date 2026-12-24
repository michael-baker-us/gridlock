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
	game.direct_run = true
	game.save_path = "user://gridlock-scenery-test.cfg"
	root.add_child(game)
	await process_frame
	game.sound_enabled = false
	game.haptics_enabled = false
	var reference_sites: Dictionary = {}
	for resolution in [Vector2i(320, 568), Vector2i(320, 693), Vector2i(375, 667), Vector2i(390, 844), Vector2i(430, 932)]:
		root.size = resolution
		await process_frame
		for level in (range(WorldTour.FIRST, Traffic.LEVEL_COUNT) if "--world-only" in OS.get_cmdline_user_args() else range(Traffic.LEVEL_COUNT)):
			game.level = level
			game._reset("test",1725)
			game.set_process(false)
			game.set_physics_process(false)
			await process_frame
			game._update_safe_area()
			var town: Town = game.town
			var model: Traffic = game.model
			var view := root.get_visible_rect()
			var hud: StreetHUD = game.hud
			var play_area := Rect2(Vector2(0, hud.safe_top + 105), hud.size - Vector2(0, hud.safe_top + 105 + hud.safe_bottom + 76))
			# Each scene carries the actual authored groups through the bake.
			check(town.scenery_composition == NeighborhoodArt.COMPOSITIONS[level], "Level %d has its own streetscape composition" % (level + 1))
			check(town.scenery_sites.size() >= 10 and town.scenery_bounds_errors.is_empty(), "Authored solid geometry fits its registered footprints")
			var art := Streetscape.new(town)
			var ids: Dictionary = {}
			var roles: Array[String] = []
			var site_signature: Array = []
			var extension_role: String = "Outer" + NeighborhoodArt.EDGE_USES[level].capitalize()
			for site in town.scenery_sites:
				check(not ids.has(site.id), "Every scenic group has a stable unique ID")
				ids[site.id] = true
				roles.append(site.role)
				site_signature.append([site.id, site.position, site.size, site.height, site.yaw])
				if site.role in [extension_role, "OuterCourtyard"]:
					check(not art._hides_approach(site.position, site.size, site.yaw, site.height), "Extension preserves the visible drive-through approach")
				check(art._road_clear(site.position, site.size, site.yaw, site.height), "Scenic footprint %s clears the swept road" % site.id)
				check(not art._occludes_queue(site.position, site.size, site.yaw, site.height), "Scenic footprint %s preserves waiting car sightlines" % site.id)
				var bounds := art._bounds(site.polygon)
				for support in town.support_bounds:
					check(not bounds.intersects(support), "New scenery clears existing pier bases")
			if reference_sites.has(level):
				check(reference_sites[level] == site_signature, "The same property lots survive every portrait viewport")
			else:
				reference_sites[level] = site_signature
			var anchors := ["ProduceStall", "RiversideHomes0", "BakersRow", "TransitEntrance", "FishAuction", "FreightAnnex", "LodgeHillside", "BeachCourtPool", "WestCourtyard", "StadiumPlanting", "ReflectingPool", "ArrivalsHall", "DistributionBay", "ParkingOffice", "MotorwayCut", "TramShelter", "TowDepot", "FuelCanopy", "RearHillside", "MapleGrocer", "StationHall"]
			if WorldTour.contains(level):
				check(roles.any(func(role: String) -> bool: return not role.begins_with("Outer") and not role.begins_with("Tree")), "Tour level %d has an authored feature" % (level + 1))
			else:
				check(anchors[level] in roles, "Level %d has its defining authored feature" % (level + 1))
			if level == Traffic.SPIRAL:
				check("EastHillside" in roles and "TerracePavilion" in roles and "TerraceReflectingPool" in roles, "Spiral has real raised terrain and a lower garden court")
			if level == Traffic.RETURN_ROAD:
				check("RainGarden" in roles and "StaffParking" in roles and "ArrivalsAnnex" in roles, "Terminal has connected arrivals and service areas")
			for link in town.scenery_access:
				check(ids.has(link.id) and link.door.distance_to(link.end) > 0.25 and is_equal_approx(link.door.y, link.end.y), "Door link belongs to a real building and has a walk")
			check(town.scenery_skipped.size() == town.scenery_rejected.size(), "Rejected placements preserve their audit record")
			for record in town.scenery_skipped:
				check(not record.reasons.is_empty(), "Every rejected footprint has a reason")
			if level == 3:
				check(town.landmark_bounds.has("skyline-podium") and town.landmark_bounds.has("skyline-2"), "Downtown has connected massing and the highest tower")
				if town.landmark_bounds.has("skyline-2"):
					check(town.landmark_bounds["skyline-2"].size.x >= 3.3, "Tower shaft lot preserves the larger scale")
			elif level == 9:
				check(town.landmark_bounds["sports-stadium"].get_area() >= 57.0, "The stadium grounds dominate a house plot")
				check("TrainingGoal" in roles and "StadiumVisitors" in roles, "Garden Bend has secondary training and spectator access")
			var labels: Dictionary = {}
			for sign_node: Label3D in town.find_children("*", "Label3D", true, false):
				if sign_node.is_queued_for_deletion():
					continue
				check(not labels.has(sign_node.text), "Decorative roof words have a single intentional location")
				labels[sign_node.text] = true
			check(labels.size() <= 2, "Landmarks rely on shape with at most two dedicated signs")
			# Authored scenery has reserved lots independent of traffic. Every
			# landmark stays off the driving surfaces and extended approaches.
			if not town.baked_scenery:
				var expected := {0: "farm-barn", 1: "suburban-playground", 3: "skyline-0", 4: "harbor-crane", 5: "freight-depot", 6: "alpine-lodge", 7: "beach", 8: "clock-tower", 9: "sports-stadium", 10: "conservatory"}
				if expected.has(level):
					check(town.landmark_bounds.has(expected[level]), "Level %d has its authored scenery landmark" % (level + 1))
				for name in town.landmark_bounds.keys():
					var bounds: Rect2 = town.landmark_bounds[name]
					var clear := true
					for x in [0.0, 0.5, 1.0]:
						for z in [0.0, 0.5, 1.0]:
							var at := bounds.position + bounds.size * Vector2(x, z)
							clear = clear and town._clear_of_roads(Vector3(at.x, 0, at.y), 1.05)
					if name == "garage":
						check(bounds.has_point(Vector2(model.world(Traffic.GARAGE_LANE, model.entry_for(Traffic.GARAGE_LANE)).x, model.world(Traffic.GARAGE_LANE, model.entry_for(Traffic.GARAGE_LANE)).z)), "Garage entrance begins inside its structure")
					else:
						check(clear, "Landmark %s stays clear of roads" % name)
			# Keep the closer camera while fitting the entire playable board.
			var scale_per_width := view.size.y / town.camera.size * 390.0 / view.size.x
			if level < 4:
				check(scale_per_width >= [40.0, 27.0, 26.0, 19.0][level], "Level %d retains close portrait framing" % (level + 1))
			for crossing in range(model.crossing_count()):
				check(play_area.has_point(hud.junction(crossing)), "Each intersection fits between the HUD panels")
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
				var entry := model.entry_for(lane)
				var garage_source := model.level == Traffic.GARAGE and lane == Traffic.GARAGE_LANE
				var receiver := model.is_receiver(lane)
				var feeder := model.is_feeder(lane)
				if not garage_source and not receiver:
					check(not view.grow(12).has_point(hud.screen(lane, entry)), "Incoming vehicle starts offscreen on board %d lane %d at %s" % [level,lane,resolution])
				var limits := town._road_limits(lane)
				if not receiver:
					check(entry - (2 * Traffic.UNIT - Traffic.GAP) >= limits.x, "An entire incoming van fits on the extended street")
				var start := town.camera.unproject_position(model.linear_world(lane, limits.x))
				var finish := town.camera.unproject_position(model.linear_world(lane, limits.y))
				check((receiver or not view.has_point(start)) and (feeder or not view.has_point(finish)), "Road reaches its connected street or continues offscreen on level %d lane %d" % [level + 1, lane])
				if not feeder:
					check(town.exit_paths[lane].get_baked_length() > 12.0, "Departure path continues beyond gameplay")
				check(not town._clear_of_roads(model.world(lane, limits.x / 2), 1.6), "Extended roadway remains free of scenery")
			if model.roundabout >= 0:
				for i in range(16):
					var angle := i * TAU / 16.0
					var world := model.centers[model.roundabout] + Vector3(cos(angle), 0, sin(angle)) * Town.ROUNDABOUT_RADIUS
					check(play_area.has_point(town.camera.unproject_position(world)), "Entire circle fits the portrait view")
				for lane in range(model.lane_count()):
					var curve := model.roads[lane].turn
					if curve == null:
						continue
					var minimum := INF
					for offset in range(0, ceili(curve.get_baked_length() * 10)):
						minimum = minf(minimum, curve.sample_baked(offset / 10.0, true).distance_to(model.centers[model.roundabout]))
					check(minimum > 1.35, "Controlled curve clears raised center island")
			# Genuine scored vehicles keep their visible motion beyond the final
			# model exit and eventually return to the visual pool.
			# Isolate this fixed cohort. A later city departure can still be
			# coasting at tick 1500 even after every test van has retired.
			model.due.fill(999999)
			model.city.surge_due = 999999
			var entering: Array[Traffic.Vehicle] = []
			var seen: Dictionary = {}
			for lane in range(model.lane_count()):
				if model.is_receiver(lane) or not model.lane_enabled(lane):
					continue
				check(model._spawn_incoming(lane, 2), "An approaching van spawns on the extended street")
				var car: Traffic.Vehicle = model.lanes[lane].back()
				entering.append(car)
			town.sync(model, 1.0, true)
			for car in entering:
				if model.level != Traffic.GARAGE or car.lane != Traffic.GARAGE_LANE:
					check(not view.has_point(town.camera.unproject_position(town.vehicles[car.id].position)), "Incoming mesh starts offscreen on board %d lane %d at %s" % [level,car.lane,resolution])
			var saw_departure := false
			for tick in range(1500):
				if tick % 30 == 0:
					model.swipe(GapPolicy.choose(model))
				model.step()
				model.take_events()
				town.sync(model, 1.0, true, Traffic.DT)
				for car in entering:
					if town.vehicles.has(car.id) and view.has_point(town.camera.unproject_position(town.vehicles[car.id].position)):
						seen[car.id] = true
				saw_departure = saw_departure or not town.departing.is_empty()
			check(seen.size() == entering.size(), "Every spawned van drives through the visible street")
			check((saw_departure or model.multi_lane()) and town.departing.is_empty(), "Vehicles coast off screen then retire at level %d" % (level + 1))
			check(model.score == model.cleared * 10 + model.wait_points + model.nonstop_points + model.streak_points + model.city.points, "Visual extension does not affect scoring")
			town.clear_vehicles()
			check(town.vehicle_shadows.multimesh.visible_instance_count == 0, "Reset removes every pooled vehicle shadow")
	# Finish the last asynchronous neighborhood load and allow the renderer
	# to retire its lighting map before the headless server shuts down.
	game.free()
	game = null
	Town.shadow_texture = null
	await process_frame
	await process_frame
	print("Scenery: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
