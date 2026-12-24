extends SceneTree
## Check the asphalt actually shipped to players, independent of the paths
## used to generate it. Includes the elevated and double-circle variants.
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func asphalt(town: Town) -> TriangleMesh:
	var solid: MeshInstance3D = town.town_solids.front()
	var arrays := solid.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var faces := PackedVector3Array()
	for i in range(0, indices.size(), 3):
		if uv[indices[i]].x == TownConditions.Surface.ASPHALT:
			for j in 3:
				faces.append(vertices[indices[i + j]])
	var mesh := TriangleMesh.new()
	check(mesh.create_from_faces(faces), "Asphalt triangles present")
	return mesh

func paved(mesh: TriangleMesh, at: Vector3) -> bool:
	# Exclude ground-level roads underneath an elevated exit.
	return not mesh.intersect_segment(at + Vector3.UP * 0.18, at - Vector3.UP * 0.02).is_empty()

func check_lane(m: Traffic, lane: int, mesh: TriangleMesh) -> void:
	var road := m.roads[lane]
	var label := "Level %d %s lane %d" % [m.level, m.city.mode, lane]

	for edge in [road.turn_start, road.turn_end]:
		var direction := -1.0 if edge == road.turn_start else 1.0
		# From under the rim to well beyond the old straight/arc mismatch.
		for i in range(-7, 61):
			var delta := i * 0.08 * direction
			var at := m.world(lane, edge + delta) if i >= 0 else m.world(lane, edge) + road.turn_heading * delta
			var heading := m.heading_at(lane, edge + delta) if i > 0 else road.turn_heading
			var side := heading.cross(Vector3.UP).normalized()
			for offset in [-0.69, 0.0, 0.69]:
				if not paved(mesh, at + side * offset):
					check(false, "%s missing asphalt at %s, offset %.2f" % [label, at, offset])
					return
		check(true, label + " has a full-width mouth")
	for i in 101:
		var progress := lerpf(road.turn_start, road.turn_end, i / 100.0)
		var normal := m.heading_at(lane, progress).cross(Vector3.UP).normalized()
		for offset in [-0.34, 0.0, 0.34]:
			if not paved(mesh, m.world(lane, progress) + normal * offset):
				check(false, "%s leaves asphalt at sample %d" % [label, i])
				return
	check(true, label + " stays on pavement")

func congested_exit(flow: bool) -> void:
	var m := Traffic.new(1725, 32, 0, flow, false)
	for lane in m.lanes:
		lane.clear()
	m.due.fill(999999)
	# Two other junctions stay congested throughout a Paris eastbound grant.
	for segment in [1, 0]:
		var waiting := m._add_vehicle(0, 1, m.stop_for(0, segment))
		waiting.segment = segment
		m.pressure[0][segment] = m.pressure_limit(0, segment)
	m.started = true
	m.step()
	check(m.spillback, "District congestion is active")
	var lane := 2
	var road := m.roads[lane]
	var van := m._add_vehicle(lane, 2, road.turn_start)
	var next := m._add_vehicle(lane, 1, van.rear - Traffic.GAP)
	m.swipe(Traffic.EAST)
	check(van.granted and not next.granted, "Only the van fits beyond the circle")
	var released := false
	var inside_stall := false
	var early_score := false
	for i in 600:
		m.step()
		if not flow and van.front > m.outlet_for(lane) and not next.granted and not next.scored:
			m.swipe(Traffic.EAST)
		if van.front <= m.outlet_for(lane) and van.scored:
			released = m.owners[m.roundabout] == null and not next.granted
			inside_stall = inside_stall or van.front <= van.previous
		for car: Traffic.Vehicle in [van, next]:
			if car.rear < road.turn_end:
				inside_stall = inside_stall or (car.front > road.turn_start and car.stalled)
				early_score = early_score or car.scored
	check(released, "The van frees the ring while still using both spaces in the exit pocket")
	check(not inside_stall and not early_score, "Neither vehicle stops inside or scores early")
	check(m.cleared == 2 and m.owners[m.roundabout] == null, "Both trips finish exactly once")

func _run() -> void:
	root.size = Vector2i(390, 844)
	await process_frame
	var layouts := [[2, ""], [6, ""], [10, ""], [10, "trial"], [24, ""], [32, ""], [68, ""], [68, "trial"]]
	for board in range(69,Traffic.LEVEL_COUNT):
		if WorldTour.data(board).circle >= 0:
			layouts.append([board,""])
	for layout in layouts:
		var town := Town.new()
		var m := Traffic.new(23069, layout[0], 0, true, true, layout[1])
		town.board = m
		root.add_child(town)
		var mesh := asphalt(town)
		var approaches := 0
		for lane in m.lane_count():
			if m.roads[lane].turn != null:
				approaches += 1
				check_lane(m, lane, mesh)
		check(approaches == (4 if m.second_circle >= 0 else 2), "Every rotary has two approaches")
		town.queue_free()
		await process_frame
	var twin := Traffic.new(23069, 68, 0, true, true, "trial")
	var regular := Traffic.new(23069, 68, 0, true)
	var saw_van := false
	for i in 64:
		twin._schedule(3)
		regular._schedule(3)
		check(twin.upcoming[3] <= twin.capacity_for(3, 2), "Southbound vehicles fit the short link")
		saw_van = saw_van or regular.upcoming[3] == 2
	check(saw_van, "Ordinary Swindon still receives vans")
	congested_exit(true)
	congested_exit(false)
	print("Rotaries: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))
