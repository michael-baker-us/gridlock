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
	var gallery := "--gallery" in OS.get_cmdline_user_args()
	var output := ProjectSettings.globalize_path("res://build/world-tour-gallery")
	var sheet: Image
	if gallery:
		if DisplayServer.get_name()=="headless":
			push_error("Gallery capture requires a renderer")
			quit(1)
			return
		DirAccess.make_dir_recursive_absolute(output)
		game.hud.visible = false
		game.time_choice = TownConditions.TimeOfDay.DAY
		game.weather_choice = TownConditions.Weather.CLEAR
		sheet = Image.create(6*198,2*425,false,Image.FORMAT_RGB8)
		sheet.fill(Color("#142e36"))
	var failures := 0
	var seen := {}
	var districts := {}
	var fleets := {}
	var activity_count := 0
	var peak_life := 0
	for board in range(WorldTour.FIRST, Traffic.LEVEL_COUNT):
		game.level = board
		game._reset("test",1725)
		await process_frame
		if gallery:
			await RenderingServer.frame_post_draw
			var index := board - WorldTour.FIRST
			var pic := root.get_texture().get_image()
			pic.save_png(output.path_join("%02d.png" % board))
			pic.resize(195,422,Image.INTERPOLATE_LANCZOS)
			pic.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(pic,Rect2i(0,0,195,422),Vector2i(1+(index%6)*198,1+((index%12)/6)*425))
			if index%12 == 11 or index == WorldTour.COUNT - 1:
				if index%12 < 6:
					sheet.crop(198*(index%6+1),425)
				sheet.save_png(output.path_join("districts-%02d.png" % (1+index/12)))
				sheet.fill(Color("#142e36"))
		var town: Town = game.town
		var city: String = Traffic.LEVEL_NAMES[board]
		var roles := town.scenery_sites.map(func(lot: Dictionary) -> String: return lot.role)
		if not roles.any(func(role: String) -> bool: return role.begins_with("Arrival")):
			push_error("Missing curb activity in "+city)
			failures+=1
		if Town.TourSpan.LINKS.has(city):
			var bridge := town.span_bridge
			if bridge==null or bridge.style in roles or not bridge.channel.has_point(Vector2(bridge.center.x,bridge.center.z)):
				push_error("Missing drivable span or duplicate miniature in "+city)
				failures+=1
			var district := Streetscape.new(town)
			for lot in town.scenery_sites:
				if lot.position.y>=0 and district._bounds(lot.polygon).intersects(bridge.channel):
					push_error("Building in the channel in "+city)
					failures+=1
		for gate in town.board.local_gates:
			if gate.kind!="bridge": continue
			var leaves: Array = town.tour_leaves[gate.crossing]
			for lane in town.board.lane_count():
				var road := town.board.roads[lane]
				var i := road.crossings.find(gate.crossing)
				if i<0: continue
				var axis := town.board.world(lane,road.junction_progress[i])
				var required := absf(axis.x-town.board.centers[gate.crossing].x)+0.72
				for leaf in leaves:
					var deck := leaf.get_child(0) as MeshInstance3D
					if deck==null or deck.get_aabb().size.x*0.5<required:
						push_error("Lifting deck too narrow for lane %d in %s" % [lane,city])
						failures+=1
		var boarding := town.board.city.boarding_lane
		if boarding>=0:
			var stop: Dictionary = town.activity.arrivals.get(boarding,{})
			if stop.is_empty() or stop.position.distance_to(town.board.world(boarding,town.board.stop_for(boarding)-0.51))>2.5:
				push_error("Passenger stop detached in "+city)
				failures+=1
		if city=="New York" and roles.count("BroadwayPlaza")!=2:
			push_error("Both Broadway pedestrian blocks must stay open")
			failures+=1
		if city in ["Victoria Falls","Iguazú","Niagara Falls"] and "Rapids" not in roles:
			push_error("Missing waterfall channel in "+city)
			failures+=1
		for lot in town.scenery_sites.slice(0,2):
			if lot.role not in ["OperaHouse","FerryWharves","Rialto","Junks","BayKarsts","Morro","Dhows","TahitianPeaks","Lagoon"]: continue
			for corner in lot.polygon:
				if corner.y>float(game.model.tour.water) or lot.position.y>=0:
					push_error("Offshore scene moved onto dry land in "+city)
					failures+=1
					break
		var activity := town.scenery_sites.filter(func(record: Dictionary) -> bool: return record.role.begins_with("Walk"))
		var uses := {}
		for spot in activity:
			uses[spot.role] = true
		activity_count+=activity.size()
		if activity.size()<10 or uses.size()<2:
			push_error("Missing street or landscape details in "+city)
			failures+=1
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
		var partner: String = WorldTourArt.District.PLACES[city]
		var lots := town.scenery_sites.filter(func(record: Dictionary) -> bool: return record.role == partner)
		if lots.size() != 1 or districts.has(partner):
			push_error("Expected a second distinct scene in " + city)
			failures += 1
			continue
		districts[partner] = true
		var life := town.activity
		var scene := Traffic.new(1725,board,2,true)
		scene.city.seasonal_color = 0
		scene.tick = 420
		life.sync(town,scene,false)
		peak_life = maxi(peak_life,life.used)
		if life.landmark != partner or life.used >= life.multimesh.instance_count or life.last!=140:
			push_error("Street activity detached or clipped in "+city)
			failures += 1
		life.sync(town,scene,true)
		if life.last!=0:
			push_error("Street motion continues in "+city)
			failures += 1
		var other: Dictionary = lots.front()
		var foot := Vector2(other.position.dot(camera.x),other.position.dot(camera.y))
		if not frame.has_point(foot) or not frame.has_point(foot+Vector2(0,other.height*camera.y.y)) or other.size.x < frame.size.x*0.18 or art._hides_approach(other.position,other.size,other.yaw,other.height):
			push_error("Check secondary scene " + city)
			failures += 1
		var fleet: Array = Town.TourFleet.FLEETS[city]
		if fleets.has(fleet):
			push_error("Duplicate fleet " + city)
			failures += 1
		fleets[fleet] = true
		for units in [1,2]:
			var paint := Town.TourFleet.vehicle(city,units,1)
			var parked := town._vehicle_mesh(units,Color.WHITE,true,paint)
			var moving := town._vehicle_mesh(units,Color.WHITE,false,paint)
			var inks: PackedColorArray = parked.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			var body := false
			var brake := false
			var trim := false
			for ink in inks:
				if ink.to_html()==Color(paint[1]).to_html(): body=true
				if ink.to_html()==Town.BRAKE_ON.to_html(): brake=true
				if ink.to_html()==Color(paint[2]).to_html(): trim=true
			if not (body and brake and trim) or parked==moving or parked.get_aabb().size.z>units*Traffic.UNIT:
				push_error("Fleet paint, length or braking on %s (%d)" % [city,units])
				failures += 1
		if not frame.has_point(center) or not frame.has_point(top) or fraction < 0.30 \
				or art._hides_approach(base,site.size,site.yaw,site.height) or not town.scenery_bounds_errors.is_empty():
			push_error("Check landmark framing and road clearance in " + city)
			failures += 1
	print("Peak street instances sampled: ",peak_life)
	print("Reserved sites along walks and terrain features: ",activity_count)
	print("World tour scenery: %d landmarks, %d companion scenes, %d fleets, %d errors" % [seen.size(),districts.size(),fleets.size(),failures])
	game.queue_free()
	game = null
	Town.shadow_texture = null
	await process_frame
	quit(int(failures>0 or seen.size()!=WorldTour.COUNT))
