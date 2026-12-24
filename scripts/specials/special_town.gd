class_name SpecialTown
extends Town
## Original isometric scenery and vehicle silhouettes for the dispatch shifts.
var shift: SpecialShift
var rigs: Dictionary = {}
var rig_solids: Array[MeshInstance3D] = []
var shadows_by_id: Dictionary = {}
var water: Node3D
var lock_gates: Array[Node3D] = []
var signal_lamps: Array[MeshInstance3D] = []
var wake_marks: Node3D

func _ready() -> void:
	ground_color = Color("#94bd83")
	_make_shadow_material()
	vertex_material = StandardMaterial3D.new()
	vertex_material.vertex_color_use_as_albedo = true
	vertex_material.vertex_color_is_srgb = true
	vertex_material.roughness = 0.8
	var world_environment := WorldEnvironment.new()
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_environment.environment = environment
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	add_child(sun)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(-34, 30, 13) if shift.key == "pine_pass" else Vector3(-16, 31, 33)
	add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	if not force_procedural and ResourceLoader.exists(special_scenery_path(shift.key)):
		var packed := load(special_scenery_path(shift.key)) as PackedScene
		var baked := packed.instantiate() as MeshInstance3D
		add_child(baked)
		baked.material_override = vertex_material
		district_mask = baked.get_meta("district_mask")
	else:
		_build_scene()
		var pieces: Array[MeshInstance3D] = []
		for piece in find_children("*", "MeshInstance3D", true, false):
			pieces.append(piece)
		_colored_batch(self, pieces, true).name = "DispatchScenery"
	_build_moving_parts()
	_make_atmosphere()
	set_special_conditions(time_of_day, weather)
	sync_shift(0)

static func special_scenery_path(key: String) -> String:
	return "res://assets/neighborhoods/special-%s.scn" % key

func fit_special(viewport: Vector2, top: float, bottom: float) -> void:
	var right := camera.global_basis.x
	var up := camera.global_basis.y
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	var points: Array[Vector3] = []
	match shift.key:
		"canal":
			for z in [-9.0, -3.1, 3.1, 9.0]:
				for x in [-3.2, 3.2]:
					points.append(Vector3(x, 1.3 if z < 0 else 0, z))
			points.append(Vector3(-3.2, 1.6, -3.1))
			points.append(Vector3(3.2, 1.6, 3.1))
		"pine_pass":
			for x in [-9.8, 9.8]:
				for z in [0.0, 2.1]:
					points.append(Vector3(x, 0.7, z))
			for x in [-2.3, 2.3]:
				points.append(Vector3(x, 0.8, -3.3))
		"beacon":
			for point in [Vector3(-2.0, 0, -9.0), Vector3(2.0, 0, -9.0), Vector3(-7.7, 0.7, 5.4),
				Vector3(2.0, 0.5, 5.4), Vector3(0, 3.1, 11.5), Vector3(5.6, 2.3, 8.2), Vector3(5.6, 2.3, -4.0)]:
				points.append(point)
	for point in points:
		var projected := Vector2(point.dot(right), point.dot(up))
		minimum = minimum.min(projected)
		maximum = maximum.max(projected)
	var span := maximum - minimum
	camera.size = maxf(span.x * viewport.y / maxf(1.0, viewport.x - 20), span.y * viewport.y / maxf(1.0, viewport.y - top - bottom))
	var center := (minimum + maximum) * 0.5
	var offset := (top - bottom) * 0.5 * camera.size / viewport.y
	camera.position = right * center.x + up * (center.y + offset) + camera.global_basis.z * 36.0

func _build_scene() -> void:
	box(self, Vector3(0, -0.32, 0), Vector3(85, 0.5, 85), ground_color)
	match shift.key:
		"canal": build_canal()
		"pine_pass": build_rail()
		"beacon": build_airport()

func shadow(at: Vector3, dimensions: Vector3, color: Color = Color("#68886d")) -> void:
	box(self, at + Vector3(0.28, -0.015, 0.28), Vector3(dimensions.x, 0.025, dimensions.z), color)

func building(at: Vector3, dimensions: Vector3, wall: Color, roof: Color) -> void:
	shadow(at, dimensions + Vector3(0.5, 0, 0.5))
	rounded(self, at + Vector3.UP * dimensions.y / 2, dimensions, wall, 0.09)
	rounded(self, at + Vector3.UP * (dimensions.y + 0.10), Vector3(dimensions.x + 0.18, 0.23, dimensions.z + 0.18), roof)
	for i in range(2):
		box(self, at + Vector3((i - 0.5) * dimensions.x * 0.45, dimensions.y * 0.57, dimensions.z / 2 + 0.02), Vector3(dimensions.x * 0.22, 0.36, 0.05), Color("#31565d"))

func pine(at: Vector3, scale_factor: float) -> void:
	box(self, at + Vector3.UP * 0.35 * scale_factor, Vector3(0.20, 0.7, 0.20) * scale_factor, Color("#7a6250"))
	for i in range(3):
		rounded(self, at + Vector3.UP * (0.65 + i * 0.47) * scale_factor, Vector3(1.0 - i * 0.25, 0.68, 1.0 - i * 0.25) * scale_factor, Color("#427c61").lightened(i * 0.10), 0.09)

func build_canal() -> void:
	var water_color := Color("#72becd")
	var stone := Color("#b6a68c")
	box(self, Vector3(0, -0.06, 23.1), Vector3(7.8, 0.14, 40), water_color)
	box(self, Vector3(0, 1.24, -23.1), Vector3(7.8, 0.14, 40), Color("#62b0c3"))
	for side in [-1, 1]:
		box(self, Vector3(side * 2.45, 0.72, 0), Vector3(0.75, 1.5, 6.2), stone)
		box(self, Vector3(side * 2.45, 1.51, 0), Vector3(0.85, 0.14, 6.4), Color("#e5d4b7"))
		for i in range(3):
			box(self, Vector3(side * 2.35, 1.7, -2.1 + i * 2.1), Vector3(0.19, 0.28, 0.19), Color("#354e50"))
		for i in range(2):
			var z := -8.5 if i == 0 else 8.5
			var h := 1.3 if i == 0 else 0.0
			box(self, Vector3(side * 4.5, h - 0.12, z), Vector3(1.2, 0.28, 11.0), stone)
			for j in range(6):
				box(self, Vector3(side * 4.0, h + 0.14, z - 4.5 + j * 1.8), Vector3(0.22, 0.4, 0.22), Color("#6c5848"))
	for i in range(3):
		var z := -7.5 + i * 5.0
		var h := 1.3 if z < -3.1 else 0.0
		var at := Vector3(-6.5, h, z)
		box(self, at - Vector3.UP * (h / 2 + 0.045), Vector3(2.85, h + 0.09, 3.5), stone)
		building(at, Vector3(2.5, 1.25 + i * 0.17, 3.0), Color("#d8ad80"), Color("#6c827c"))

	building(Vector3(6.0, 0, -2.3), Vector3(1.9, 1.2, 2.1), Color("#eac898"), Color("#b66c51"))
	for z in [-12.8, -8.0, 4.8, 8.2, 12.5]:
		pine(Vector3(9.1 if z < 0 else 6.7, 0, z), 0.82)
		pine(Vector3(8.8, 0, z + 1.4), 1.1)
	# Terraced banks and mooring platforms, with paths through the village.
	for side in [-1, 1]:
		box(self, Vector3(side * 6.0, -0.055, 0), Vector3(3.8, 0.06, 36), Color("#b9c99c"))
		for z in [-9.5, -4.5, 5.8, 11.2]:
			box(self, Vector3(side * 6.0, 0, z), Vector3(3.4, 0.05, 0.48), Color("#d4bfa0"))
			box(self, Vector3(side * 3.6, 1.3 if z < 0 else 0.0, z), Vector3(0.8, 0.11, 1.5), Color("#9e7956"))
		for z in [-13.4, -8.6, 7.6, 13.5]:
			building(Vector3(side * 10.0, 0, z), Vector3(2.4, 1.35, 2.8), Color("#d5c49c"), Color("#b7785b"))
	# Subtle surface bands carry the canal out of the visible board.
	for z in range(-18, 19, 3):
		if absi(z) > 3:
			box(self, Vector3(0.8, 1.32 if z < 0 else 0.025, z), Vector3(1.1, 0.014, 0.07), Color("#a9dbe0"))
	# A vertical gauge against the lock wall.
	box(self, Vector3(2.03, 0.67, 0), Vector3(0.08, 1.35, 0.34), Color("#fff1ca"))
	for i in range(5):
		box(self, Vector3(1.97, 0.14 + i * 0.29, 0), Vector3(0.03, 0.045, 0.34), Color("#35585a"))

	# Stone towpaths, raised upper bank and an inhabited lower-bank quay.
	for side in [-1, 1]:
		box(self, Vector3(side * 6.2, 0.61, -12.6), Vector3(4.1, 1.28, 19.0), stone)
		box(self, Vector3(side * 5.0, 1.28, -12.6), Vector3(0.82, 0.06, 19.0), Color("#d9c6a2"))
		box(self, Vector3(side * 5.1, 0.025, 10.0), Vector3(0.76, 0.05, 14.0), Color("#ddceb0"))
		for z in [-6.8,-10.2,5.1,10.8]:
			var h := 1.3 if z < 0 else 0.0
			box(self, Vector3(side * 5.24, h + 0.16, z), Vector3(0.43, 0.30, 0.76), Color("#957c5f"))
			box(self, Vector3(side * 5.24, h + 0.34, z), Vector3(0.45, 0.06, 0.78), Color("#c4a879"))
			Streetscape.person(self, self, Vector3(side * 4.94, h, z + 0.66), Color("#a48e79"))
		for z in [-1.5, -0.9, -0.3]:
			box(self, Vector3(side * 4.65, 0.26 + (-z - 0.3) * 0.40, z), Vector3(0.68, 0.52 + (-z - 0.3) * 0.8, 0.6), stone)
	building(Vector3(6.6, 1.3, -11.0), Vector3(2.65, 1.30, 3.4), Color("#d8c4a9"), Color("#b66c51"))
	building(Vector3(6.6, 0, 2.3), Vector3(2.5, 1.12, 2.65), Color("#d8c4a9"), Color("#7c928a"))

	# Back streets of the canal village remain visible along its cropped
	# banks. The bank and towpath are continuous, with doors facing them.
	for side in [-1, 1]:
		box(self, Vector3(side * 8.7, -0.025, 0), Vector3(0.85, 0.07, 32.0), Color("#d8c7a6"))
		for z in [-15.9, -5.6, 5.0, 10.5, 16.6]:
			var x: float = side * 11.6
			building(Vector3(x, 0, z), Vector3(2.3, 1.18 + 0.14 * (int(absf(z)) % 3), 2.65), Color("#d5c4a3"), Color("#7d928a"))
			box(self, Vector3(side * 9.65, 0.021, z), Vector3(1.0, 0.05, 0.62), Color("#d8c7a6"))
		for z in [5.5, 10.0, 14.5]:
			box(self, Vector3(side * 7.05, 0.08, z), Vector3(1.1, 0.14, 2.1), Color("#8fa879"))
			for offset in [-0.62, 0.15]:
				box(self, Vector3(side * 7.05, 0.25, z + offset), Vector3(0.75, 0.24, 0.48), Color("#6f966d"))

func track_line(points: PackedVector3Array) -> void:
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var distance := a.distance_to(b)
		var angle := atan2(b.x - a.x, b.z - a.z)
		var bed := box(self, (a + b) / 2 + Vector3.UP * 0.015, Vector3(1.04, 0.10, distance + 0.05), Color("#aaa08c"))
		bed.rotation.y = angle
		for side in [-1, 1]:
			var rail := box(self, (a + b) / 2 + Vector3.UP * 0.13 + Vector3(cos(angle), 0, -sin(angle)) * side * 0.32, Vector3(0.08, 0.12, distance + 0.04), Color("#52616b"))
			rail.rotation.y = angle
		var sleeper := box(self, (a + b) / 2 + Vector3.UP * 0.08, Vector3(0.95, 0.08, 0.19), Color("#795b4b"))
		sleeper.rotation.y = angle

func build_rail() -> void:
	var main := PackedVector3Array()
	for i in range(65):
		main.append(Vector3(-16 + i * 0.5, 0, 0))
	track_line(main)
	var siding := PackedVector3Array()
	for i in range(22):
		var x := -5.25 + i * 0.5
		siding.append(Vector3(x, 0, shift.siding_z(x)))
	track_line(siding)
	for side in [-1, 1]:
		var approach := PackedVector3Array()
		for i in range(23):
			var x: float = side * (5.2 + i * 0.5)
			approach.append(Vector3(x, 0, shift.incoming_z(x, -float(side))))
		track_line(approach)
	box(self, Vector3(0, -0.08, -2.8), Vector3(5, 0.04, 2), Color("#c8c3a6"))
	for x in [-5.2, 5.2]:
		for z in [-0.85, 0.85]:
			box(self, Vector3(x, 0.14, z), Vector3(0.16, 0.32, 0.16), Color("#f7dfad"))
	building(Vector3(-2.2, 0, -5.1), Vector3(2.7, 1.1, 1.8), Color("#e3c29b"), Color("#ac694e"))
	box(self, Vector3(-2, 0.14, -4.25), Vector3(4.7, 0.22, 0.8), Color("#c8b69c"))
	for i in range(6):
		pine(Vector3(-9 + i * 3.5, 0, -6.8 + sin(i) * 0.9), 1.2 + 0.15 * (i % 3))
	for i in range(9):
		pine(Vector3(-14 + i * 3.5, 0, 4.7 + cos(i) * 0.6), 0.85 + 0.12 * (i % 2))
		pine(Vector3(-14 + i * 3.4, 0, -9.7 + sin(i) * 0.8), 1.1)
	# Gravel walking path and station garden.
	box(self, Vector3(-2, -0.025, -5.1), Vector3(13.5, 0.06, 0.8), Color("#dbc8a2"))
	for i in range(5):
		box(self, Vector3(-5.0 + i * 1.5, 0.08, -4.6), Vector3(0.62, 0.20, 0.35), Color("#77995d"))
	# Low stepped hills behind the rails.
	for i in range(3):
		rounded(self, Vector3(7.5, 0.35 + i * 0.5, -8.5), Vector3(6.0 - i * 1.3, 1.1, 5.5 - i), Color("#83a96e").darkened(i * 0.07), 0.15)

	# Woodland canopy grows in uneven patches around the cutting.
	for i in range(11):
		var x := -14.0 + i * 2.55
		var z := 7.2 + sin(i * 1.73) * 0.63
		pine(Vector3(x, 0, z), 1.28 + 0.20 * (i % 3))
		if i % 3 != 1:
			pine(Vector3(x + 0.61, 0, z + 1.55), 0.83)
	box(self, Vector3(0, 0.007, 5.4), Vector3(13.4, 0.05, 1.05), Color("#b9ad91"))
	building(Vector3(2.25, 0, 6.18), Vector3(2.2, 0.90, 1.35), Color("#b9a087"), Color("#7d8c82"))
	for i in range(5):
		box(self, Vector3(-1.5 + i * 0.34, 0.13, 5.68), Vector3(0.23, 0.23, 0.92), Color("#8e7861"))

	# A graduated forest edge continues well past the siding. The strip
	# nearest the switches stays low for sightlines and signals.
	box(self, Vector3(0, -0.055, -7.8), Vector3(32.0, 0.07, 7.5), Color("#8bab78"))
	box(self, Vector3(0, -0.045, 7.8), Vector3(32.0, 0.075, 8.0), Color("#9ab67d"))
	for x in range(-15, 16, 3):
		pine(Vector3(x + 0.8, 0, -12.1 + 0.5 * sin(x)), 1.25)
		pine(Vector3(x - 0.45, 0, -10.7 + 0.35 * cos(x)), 0.95)
		if x < -5 or x > 5:
			pine(Vector3(x + 0.35, 0, -4.2), 0.86)
	for x in range(-12, 13, 3):
		box(self, Vector3(x, 0.09, 3.5), Vector3(2.2, 0.18, 0.65), Color("#a6bb91"))

func build_airport() -> void:
	box(self, Vector3(0, -0.01, -2.3), Vector3(3.7, 0.10, 17), Color("#555f66"))
	box(self, Vector3(-6.2, -0.005, 5.4), Vector3(10.8, 0.09, 2.1), Color("#82908e"))
	box(self, Vector3(-6.2, 0.05, 5.4), Vector3(10.8, 0.018, 0.06), Color("#ffd578"))
	box(self, Vector3(-6.2, -0.005, -5.7), Vector3(10.8, 0.09, 1.9), Color("#82908e"))
	box(self, Vector3(-6.2, 0.05, -5.7), Vector3(10.8, 0.018, 0.06), Color("#ffd578"))
	for i in range(11):
		box(self, Vector3(0, 0.055, -10 + i * 1.45), Vector3(0.13, 0.018, 0.75), PAINT)
	for side in [-1, 1]:
		box(self, Vector3(side * 1.65, 0.055, -2.3), Vector3(0.08, 0.018, 16.8), PAINT)
		for i in range(10):
			box(self, Vector3(side * 1.91, 0.08, -10 + i * 1.75), Vector3(0.13, 0.10, 0.13), Color("#ffed9a"))
	for x in [-1.25, -0.85, -0.45, 0.45, 0.85, 1.25]:
		box(self, Vector3(x, 0.055, 5.2), Vector3(0.2, 0.018, 0.85), PAINT)
	for x in [-2.6, -2.8]:
		box(self, Vector3(x, 0.06, 5.4), Vector3(0.085, 0.02, 2.1), Color("#ffd578"))
	box(self, Vector3(0, -0.035, 25), Vector3(70, 0.12, 35), Color("#72becd"))
	box(self, Vector3(0, 0.005, 7.2), Vector3(30, 0.08, 0.7), Color("#ddc89b"))
	box(self, Vector3(-7, 0.0, 0.2), Vector3(6.8, 0.08, 9.5), Color("#b4bbb0"))
	for x in [-3.2, -7.9]:
		for z in [-4.0, -1.5, 1.0]:
			box(self, Vector3(x, 0.055, z), Vector3(1.5, 0.02, 0.08), Color("#ffe09a"))
	for z in [9.6, 12.8, 16.0]:
		for x in [-7.7, 5.2, 9.4]:
			box(self, Vector3(x, 0.037, z), Vector3(1.5, 0.018, 0.08), Color("#a9dbe0"))
	building(Vector3(-6.5, 0, -2.8), Vector3(3.0, 1.5, 4.2), Color("#dccdb3"), Color("#517d88"))
	building(Vector3(-6.6, 0, 1.0), Vector3(1.0, 2.9, 1.0), Color("#c4d2c4"), Color("#e7cf9d"))
	box(self, Vector3(-6.6, 2.6, 1.0), Vector3(1.5, 0.6, 1.5), Color("#557f90"))
	for z in [-9, -6, -2, 2, 5]:
		pine(Vector3(10.5, 0, z), 0.75)
		pine(Vector3(12.1, 0, z + 0.8), 1.0)
	building(Vector3(-8.8, 0, -7.4), Vector3(2.8, 1.4, 3.1), Color("#b9cbd0"), Color("#829296"))
	# A row of service hangars and runway-side grass panels.
	for z in [-8, -4, 0, 4]:
		box(self, Vector3(3.2, -0.03, z), Vector3(1.1, 0.05, 3.0), Color("#a6cc86"))

	# Offshore breakwater and airport maintenance campus beyond the runway
	# safety area. Service doors face the paved apron.
	box(self, Vector3(6.25, 0.015, -2.7), Vector3(3.6, 0.07, 12.2), Color("#b7bcb1"))
	building(Vector3(7.0, 0, -5.25), Vector3(3.0, 1.38, 4.1), Color("#c0c9c5"), Color("#62818b"))
	building(Vector3(7.0, 0, -0.85), Vector3(2.8, 1.12, 2.7), Color("#d2c5af"), Color("#829296"))
	for z in [-5.9, -4.4, -2.1]:
		box(self, Vector3(5.47, 0.55, z), Vector3(0.06, 1.0, 1.12), Color("#72898a"))
	for z in [1.2, 2.2, 3.6]:
		box(self, Vector3(5.05, 0.22, z), Vector3(0.70, 0.40, 0.64), Color("#9d9b82"))
		box(self, Vector3(5.05, 0.47, z), Vector3(0.65, 0.10, 0.58), Color("#c4bda5"))
	Streetscape.person(self, self, Vector3(5.5, 0, 0.6), Color("#829294"))
	for x in range(7, 15):
		box(self, Vector3(x, 0.10, 7.9), Vector3(0.95, 0.29, 0.68), Color("#9faea8"))

	# The perimeter campus extends away from the protected runway and
	# approach corridors. The apron and coast stay readable as open space.
	box(self, Vector3(8.2, 0.006, -13.9), Vector3(5.4, 0.075, 10.1), Color("#b4bcb1"))
	building(Vector3(8.0, 0, -12.0), Vector3(4.1, 1.45, 4.5), Color("#c4ccc8"), Color("#6c8791"))
	for i in range(3):
		box(self, Vector3(5.93, 0.58, -13.4 + i * 1.37), Vector3(0.045, 1.05, 1.12), Color("#71878b"))
		Streetscape.parked_car(self, self, Vector3(10.9, 0.07, -11.2 + i * 1.0), Color("#a6b0aa"))
	for z in [-12, -8, -4, 0, 4]:
		box(self, Vector3(12.6, 0.19, z), Vector3(0.18, 0.37, 3.75), Color("#87998d"))

func batch_rig(rig: Node3D) -> void:
	var parts: Array[MeshInstance3D] = []
	for part in rig.find_children("*", "MeshInstance3D", true, false):
		parts.append(part)
	if not parts.is_empty():
		rig_solids.append(_colored_batch(rig, parts))

func _build_moving_parts() -> void:
	if shift.key == "canal":
		water = box(self, Vector3(0, 0, 0), Vector3(4.2, 0.14, 6), Color("#72becd"))
		for z in [-3.05, 3.05]:
			for side in [-1, 1]:
				var pivot := Node3D.new()
				add_child(pivot)
				pivot.position = Vector3(side * 2.1, 0.7, z)
				box(pivot, Vector3(-side * 1.05, 0, 0), Vector3(2.1, 1.65, 0.20), Color("#6e6254"))
				for i in range(2):
					box(pivot, Vector3(-side * (0.4 + i * 1.08), 0.30, 0.12), Vector3(0.12, 1.15, 0.11), Color("#c3ae89"))
				lock_gates.append(pivot)
				batch_rig(pivot)
	elif shift.key == "pine_pass":
		for x in [-4.9, 4.9]:
			box(self, Vector3(x, 0.48, 0.92), Vector3(0.15, 0.95, 0.15), Color("#4b5d60"))
			box(self, Vector3(x, 1.0, 0.92), Vector3(0.43, 0.43, 0.30), Color("#344c4c"))
			signal_lamps.append(box(self, Vector3(x, 1.03, 1.09), Vector3(0.22, 0.22, 0.1), Color("#baf3ad")))
	else:
		wake_marks = Node3D.new()
		add_child(wake_marks)
		for i in range(7):
			box(wake_marks, Vector3(0, 0.09, 2.5 - i * 1.6), Vector3(2.7, 0.03, 0.12), Color("#f5bb70"))
		batch_rig(wake_marks)
	for unit in shift.units:
		var rig := Node3D.new()
		add_child(rig)
		rigs[unit.id] = rig
		if shift.key == "canal":
			boat(rig, unit)
			batch_rig(rig)
		elif shift.key == "pine_pass":
			for car in range(unit.length):
				var wagon := Node3D.new()
				rig.add_child(wagon)
				train_car(wagon, unit.kind == "freight", car == 0, car == unit.length - 1)
				batch_rig(wagon)
		else:
			plane(rig, unit)
			batch_rig(rig)
		var footprint := Vector3(1.0, 0.014, 1.5)
		if shift.key == "beacon":
			footprint = Vector3(1.6, 0.014, 1.7)
		var shade := box(self, Vector3.ZERO, footprint, Color("#526e6d"))
		shadows_by_id[unit.id] = shade

func boat(rig: Node3D, unit: SpecialShift.Unit) -> void:
	var length := unit.length * 1.45 - 0.12
	var tint := Color("#dc8463") if unit.kind == "barge" else Color("#f5c768")
	rounded(rig, Vector3(0, 0.19, 0), Vector3(0.94, 0.38, length), tint, 0.17)
	rounded(rig, Vector3(0, 0.41, -length * 0.10), Vector3(0.77, 0.20, length * 0.82), Color("#f3e4c6"))
	box(rig, Vector3(0, 0.60, length * 0.18), Vector3(0.62, 0.42, 0.54), Color("#f8f1d7"))
	box(rig, Vector3(0, 0.66, length * 0.18 - 0.28), Vector3(0.49, 0.19, 0.04), Color("#476a78"))
	if unit.kind == "barge":
		for i in range(2):
			rounded(rig, Vector3(0, 0.58, -0.8 + i * 0.59), Vector3(0.64, 0.27, 0.52), Color("#ab7855"))

func train_car(rig: Node3D, freight: bool, first: bool, last: bool) -> void:
	var tint := Color("#d87351") if freight else Color("#eec568")
	rounded(rig, Vector3(0, 0.26, 0), Vector3(0.77, 0.48, 1.06), tint, 0.07)
	box(rig, Vector3(0, 0.54, 0), Vector3(0.70, 0.12, 0.98), Color("#e6d8bf") if not freight or first else tint.darkened(0.12))
	for side in [-1, 1]:
		for z in [-0.31, 0.31]:
			box(rig, Vector3(side * 0.38, 0.07, z), Vector3(0.13, 0.18, 0.23), Color("#435054"))
			if not freight or first:
				box(rig, Vector3(side * 0.397, 0.36, z), Vector3(0.03, 0.18, 0.30), Color("#426879"))
	if first:
		box(rig, Vector3(0, 0.36, -0.54), Vector3(0.52, 0.18, 0.035), Color("#426879"))
	if last:
		box(rig, Vector3(0, 0.27, 0.54), Vector3(0.19, 0.13, 0.04), Color("#ef6c55"))

func plane(rig: Node3D, unit: SpecialShift.Unit) -> void:
	var scale_factor := 1.30 if unit.kind == "heavy" else 1.0
	rig.scale = Vector3.ONE * scale_factor
	rounded(rig, Vector3(0, 0.32, 0), Vector3(0.49, 0.48, 2.06), Color("#f8edde"), 0.18)
	box(rig, Vector3(0, 0.33, -0.81), Vector3(0.39, 0.18, 0.15), Color("#41687b"))
	for side in [-1, 1]:
		var wing := rounded(rig, Vector3(side * 0.61, 0.23, 0.09), Vector3(1.29, 0.12, 0.52), Color("#e8e3d5"), 0.05)
		wing.rotation.y = side * -0.18
		rounded(rig, Vector3(side * 0.48, 0.13, -0.15), Vector3(0.28, 0.24, 0.51), Color("#8eaaa9"))
		box(rig, Vector3(side * 0.32, 0.43, 0.79), Vector3(0.72, 0.10, 0.28), Color("#70a4b4"))
	box(rig, Vector3(0, 0.62, 0.78), Vector3(0.13, 0.52, 0.35), Color("#4e90a7"))

func set_special_conditions(selected_time: int, selected_weather: int) -> void:
	set_conditions(selected_time, selected_weather)
	for solid in rig_solids:
		solid.material_override = active_vehicle_material

func sync_shift(alpha: float) -> void:
	var at := float(shift.tick) + alpha if shift.started and not shift.terminal() else float(shift.tick)
	for unit in shift.units:
		var rig: Node3D = rigs[unit.id]
		var sample := shift.pose(unit, at)
		rig.visible = sample.visible
		rig.position = sample.position
		rig.rotation.y = sample.heading
		if shift.key == "pine_pass" and rig.visible:
			rig.position = Vector3.ZERO
			rig.rotation.y = 0
			for i in range(unit.length):
				var carriage: Node3D = rig.get_child(i)
				var wagon_pose: Dictionary = shift.path_pose(unit, at, i * 1.13)
				carriage.position = wagon_pose.position
				carriage.rotation.y = wagon_pose.heading
		var shade: Node3D = shadows_by_id[unit.id]
		shade.visible = rig.visible and shift.key == "beacon"
		shade.position = Vector3(sample.position.x + 0.3, 0.07, sample.position.z + 0.3)
		shade.rotation.y = sample.heading
	if shift.key == "canal":
		water.position.y = shift.water_height(at) - 0.06
		for i in range(lock_gates.size()):
			var upper := i < 2
			var hinge := 1.0 if i % 2 == 0 else -1.0
			lock_gates[i].rotation.y = shift.gate_open(upper, at) * PI / 2 * hinge * (1.0 if upper else -1.0)
	elif shift.key == "pine_pass":
		for i in range(2):
			signal_lamps[i].material_override = _material(Color("#e8916f") if shift.owners["west" if i == 0 else "east"] >= 0 else Color("#baf3ad"))
	else:
		wake_marks.visible = shift.wake_until > shift.tick and shift.wake_until > shift.runway_until
