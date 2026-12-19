class_name Town
extends Node3D
## Handmade, reusable low-poly scenery. Only Traffic controls vehicle motion.

const ROAD := Color("#435a62")
const PAINT := Color("#efe4ca")
const GRASS := Color("#82bd83")
const PAVING := Color("#d4caad")
const CURB := Color("#f5e5bc")
const CAMERA_SIZE := 28.8
const CAMERA_TARGET := Vector3(1.7, 0, -0.45)
const CAMERA_YAW := -40.0
const CAMERA_ELEVATION := 50.0
const GLASS := Color("#537782")
const TIRES := Color("#2d4145")
const BRAKE_ON := Color("#ff7760")
const BRAKE_OFF := Color("#9e4c47")
# Exact marker colors become palette and brake colors in the shared mesh.
const BODY_SLOT := Color(1, 0, 1)
const ROOF_SLOT := Color(0, 1, 1)
const BRAKE_SLOT := Color(1, 0, 0)
const WORLD_EXTENT := 34.0
const ROUNDABOUT_RADIUS := Traffic.ROUNDABOUT_RADIUS
const ROUNDABOUT_CENTER := Vector3(3.45, 0, 3.45)
const RIVER_HALF := 1.18
const TOWN_FONT := preload("res://assets/Nunito-Black.ttf")

class CarVisual:
	extends Node3D
	var rig: Node3D
	var solid: MeshInstance3D
	var tint: Color
	var stopped := false
	var units: int
	var last_speed := 0.0
	var pitch := 0.0
	var lane := 0
	var exit_offset := 0.0
	var length := 0.72
	var entry_offset := 0.0

var materials: Dictionary = {}
var meshes: Dictionary = {}
var vehicles: Dictionary = {}
var pool: Dictionary = {1: [], 2: []}
var departing: Array[CarVisual] = []
var exit_paths: Array[Curve3D] = []
var camera: Camera3D
var board: Traffic
var ground_color := GRASS
var pavement_color := PAVING
var tree_colors: Array[Color] = [Color("#4d995d"), Color("#6bb66a"), Color("#75b970")]
var scenery_bounds := Rect2()
var force_procedural := false
var baked_scenery := false
var shadow_material: StandardMaterial3D
var vertex_material: StandardMaterial3D
var vehicle_shadows: MultiMeshInstance3D
static var vehicle_templates: Dictionary = {}
static var vehicle_variants: Dictionary = {}
static var pending_scenery: Dictionary = {}

func _material(color: Color) -> StandardMaterial3D:
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.8
		materials[color] = mat
	return materials[color]

func _mesh(parent: Node3D, pos: Vector3, shape: Mesh, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = mat
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func box(parent: Node3D, pos: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	if not meshes.has(dimensions):
		var shape := BoxMesh.new()
		shape.size = dimensions
		meshes[dimensions] = shape
	return _mesh(parent, pos, meshes[dimensions], _material(color))

func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for vertex in [a, b, c]:
		surface.set_normal(normal)
		surface.add_vertex(vertex)

func _rim(half_x: float, half_z: float, y: float, corner: float) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(-half_x + corner, y, -half_z), Vector3(half_x - corner, y, -half_z),
		Vector3(half_x, y, -half_z + corner), Vector3(half_x, y, half_z - corner),
		Vector3(half_x - corner, y, half_z), Vector3(-half_x + corner, y, half_z),
		Vector3(-half_x, y, half_z - corner), Vector3(-half_x, y, -half_z + corner)
	])

func rounded(parent: Node3D, pos: Vector3, dimensions: Vector3, color: Color, bevel: float = 0.055) -> MeshInstance3D:
	var key := Vector4(dimensions.x, dimensions.y, dimensions.z, bevel)
	if not meshes.has(key):
		var half_size := dimensions / 2
		var edge := minf(bevel, minf(half_size.x, minf(half_size.y, half_size.z)) * 0.55)
		var rings := [
			_rim(half_size.x - edge, half_size.z - edge, -half_size.y, edge * 0.65),
			_rim(half_size.x, half_size.z, -half_size.y + edge, edge),
			_rim(half_size.x, half_size.z, half_size.y - edge, edge),
			_rim(half_size.x - edge, half_size.z - edge, half_size.y, edge * 0.65)
		]
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ring in range(3):
			for i in range(8):
				var j := (i + 1) % 8
				_triangle(surface, rings[ring][i], rings[ring][j], rings[ring + 1][j])
				_triangle(surface, rings[ring][i], rings[ring + 1][j], rings[ring + 1][i])
		for i in range(8):
			var j := (i + 1) % 8
			_triangle(surface, Vector3(0, half_size.y, 0), rings[3][i], rings[3][j])
			_triangle(surface, Vector3(0, -half_size.y, 0), rings[0][j], rings[0][i])
		meshes[key] = surface.commit()
	return _mesh(parent, pos, meshes[key], _material(color))

func _ellipsoid(parent: Node3D, pos: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var key := "ellipsoid"
	if not meshes.has(key):
		var shape := SphereMesh.new()
		shape.radius = 0.5
		shape.height = 1.0
		shape.radial_segments = 10
		shape.rings = 4
		meshes[key] = shape
	var node := _mesh(parent, pos, meshes[key], _material(color))
	node.scale = dimensions
	return node

func _wheel(parent: Node3D, pos: Vector3) -> void:
	var key := "wheel"
	if not meshes.has(key):
		var shape := CylinderMesh.new()
		shape.top_radius = 0.11
		shape.bottom_radius = 0.11
		shape.height = 0.12
		shape.radial_segments = 10
		shape.rings = 1
		meshes[key] = shape
	var wheel := _mesh(parent, pos, meshes[key], _material(TIRES))
	wheel.rotation_degrees.z = 90
	var cap := _ellipsoid(parent, pos + Vector3(signf(pos.x) * 0.06, 0, 0), Vector3(0.025, 0.115, 0.115), Color("#a3b1a9"))
	cap.rotation_degrees.x = 10

func _make_shadow_material() -> void:
	var pixels := Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
	for y in range(48):
		for x in range(48):
			var radius := (Vector2(x, y) - Vector2(23.5, 23.5)).length() / 23.5
			var opacity := clampf((1.0 - radius) * 1.9, 0.0, 1.0)
			pixels.set_pixel(x, y, Color(1, 1, 1, opacity * opacity))
	shadow_material = StandardMaterial3D.new()
	shadow_material.albedo_texture = ImageTexture.create_from_image(pixels)
	shadow_material.albedo_color = Color(0.10, 0.18, 0.18, 0.52)
	shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	shadow_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

func _shadow(parent: Node3D, position: Vector3, extent: Vector2) -> void:
	var key := "shadow"
	if not meshes.has(key):
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE
		meshes[key] = plane
	var node := _mesh(parent, position, meshes[key], shadow_material)
	node.scale = Vector3(extent.x, 1, extent.y)

func _ready() -> void:
	_set_neighborhood_palette()
	_make_shadow_material()
	vertex_material = StandardMaterial3D.new()
	vertex_material.vertex_color_use_as_albedo = true
	vertex_material.vertex_color_is_srgb = true
	vertex_material.roughness = 0.8
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = ground_color
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e5eff3")
	env.ambient_light_energy = 0.59
	environment.environment = env
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -31, 0)
	sun.light_color = Color("#fff3dd")
	sun.light_energy = 1.15
	sun.shadow_enabled = false
	add_child(sun)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = CAMERA_SIZE
	var yaw := deg_to_rad(CAMERA_YAW)
	var elevation := deg_to_rad(CAMERA_ELEVATION)
	var distance := 36.0
	camera.position = CAMERA_TARGET + Vector3(
		sin(yaw) * cos(elevation), sin(elevation), cos(yaw) * cos(elevation)
	) * distance
	add_child(camera)
	camera.look_at(CAMERA_TARGET)
	_prepare_scenery_bounds()

	if not force_procedural:
		baked_scenery = _load_baked_scenery()
	if not baked_scenery:
		_build_landscape()
		_build_streets()
		if board.level == 1:
			_river_bridge()
		elif board.level == 2:
			_roundabout()
		_decorate()
		_batch_static()
	_build_exit_paths()
	_make_vehicle_shadows()
	camera.current = true

static func scenery_path(level: int) -> String:
	return "res://assets/neighborhoods/level-%d.scn" % (level + 1)

static func prefetch_scenery(level: int) -> void:
	if OS.has_feature("web") or level >= Traffic.LEVEL_COUNT:
		return
	var path := scenery_path(level)
	if ResourceLoader.exists(path) and not pending_scenery.has(path):
		if ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
			pending_scenery[path] = true

static func finish_prefetch() -> void:
	# Release any outstanding load tokens if the player closes the game
	# before visiting the prefetched neighborhood.
	for path: String in pending_scenery.keys():
		ResourceLoader.load_threaded_get(path)
		pending_scenery.erase(path)

func _load_baked_scenery() -> bool:
	var path := scenery_path(board.level)
	if not ResourceLoader.exists(path):
		return false
	var resource: PackedScene
	if pending_scenery.has(path):
		resource = ResourceLoader.load_threaded_get(path) as PackedScene
		pending_scenery.erase(path)
	else:
		resource = load(path) as PackedScene
	if resource == null:
		return false
	var scenery := resource.instantiate()
	add_child(scenery)
	return true

func fit_board(viewport: Vector2, top: float, bottom: float) -> void:
	var right := camera.global_basis.x
	var up := camera.global_basis.y
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for lane in range(board.lane_count()):
		var travel: Vector3 = Traffic.DIRECTIONS[board.roads[lane].direction]
		var across := travel.cross(Vector3.UP)
		var visible_exit := board.exit_for(lane) + 0.45
		if board.roads[lane].turn != null:
			visible_exit = board.clearance_for(lane, board.segment_count(lane) - 1) + 0.30
		for progress in [board.stop_for(lane) - board.capacity_for(lane) * Traffic.UNIT - 0.3, visible_exit]:
			for side in [-1, 1]:
				var point: Vector3 = board.world(lane, progress) + across * 1.45 * side
				var projected := Vector2(point.dot(right), point.dot(up))
				minimum = minimum.min(projected)
				maximum = maximum.max(projected)
	if board.level == 2:
		# Keep the entire controlled roundabout in the portrait composition.
		for i in range(16):
			var angle := i * TAU / 16.0
			var point := ROUNDABOUT_CENTER + Vector3(cos(angle), 0, sin(angle)) * (ROUNDABOUT_RADIUS + 0.30)
			var projected := Vector2(point.dot(right), point.dot(up))
			minimum = minimum.min(projected)
			maximum = maximum.max(projected)
	var span := maximum - minimum
	camera.size = maxf(span.x * viewport.y / maxf(1.0, viewport.x - 38.0), span.y * viewport.y / maxf(1.0, viewport.y - top - bottom))
	var center := (minimum + maximum) / 2.0
	var offset := (top - bottom) * 0.5 * camera.size / viewport.y
	var target := right * center.x + up * (center.y + offset)
	camera.position = target + camera.global_basis.z * 36.0

func _prepare_scenery_bounds() -> void:
	# The terrain, streets and water always extend to the world boundary.
	# Decorative meshes only need to cover the union of the current viewport
	# and supported portrait shapes, plus a margin for tall roofs and shadows.
	var right := camera.global_basis.x
	var up := camera.global_basis.y
	var viewport_sizes := [Vector2(375, 667), Vector2(390, 932), Vector2(430, 932), get_viewport().get_visible_rect().size]
	for size: Vector2 in viewport_sizes:
		if size.x < 1 or size.y < 1:
			continue
		fit_board(size, 136.0, 104.0)
		var half_extent := Vector2(camera.size * size.x / size.y, camera.size) / 2.0
		var center := Vector2(camera.position.dot(right), camera.position.dot(up))
		var bounds := Rect2(center - half_extent, half_extent * 2.0)
		scenery_bounds = bounds if scenery_bounds.size == Vector2.ZERO else scenery_bounds.merge(bounds)
	scenery_bounds = scenery_bounds.grow(2.0)

func _visible_scenery(position: Vector3) -> bool:
	return scenery_bounds.has_point(Vector2(position.dot(camera.global_basis.x), position.dot(camera.global_basis.y)))

func _set_neighborhood_palette() -> void:
	match board.level:
		0:
			ground_color = Color("#91bd73")
			pavement_color = Color("#d9cbaa")
		1:
			ground_color = Color("#78b88a")
			pavement_color = Color("#d8d9bb")
			tree_colors = [Color("#458e68"), Color("#65ad79"), Color("#82be80")]
		2:
			ground_color = Color("#c4b77d")
			pavement_color = Color("#d9c5aa")
			tree_colors = [Color("#bd7849"), Color("#e2aa51"), Color("#d58c49")]
		3:
			ground_color = Color("#92ada0")
			pavement_color = Color("#c9d0c7")
			tree_colors = [Color("#508e73"), Color("#75b58b"), Color("#8cc69a")]

func _land_rect(position: Vector3, extent: Vector2) -> void:
	box(self, position + Vector3(0, -0.24, 0), Vector3(extent.x, 0.44, extent.y), ground_color)

func _build_landscape() -> void:
	var size := WORLD_EXTENT * 2.0
	if board.level != 1:
		_land_rect(Vector3.ZERO, Vector2(size, size))
		return
	# Lower the water rather than raising the active roadway. The bridge deck
	# stays flush with the simulated driving surface.
	var bank_depth := WORLD_EXTENT - RIVER_HALF
	for side in [-1, 1]:
		_land_rect(Vector3(0, 0, side * (RIVER_HALF + bank_depth / 2.0)), Vector2(size, bank_depth))
		box(self, Vector3(0, -0.26, side * (RIVER_HALF - 0.13)), Vector3(size, 0.36, 0.26), Color("#b6bc91"))
		box(self, Vector3(0, -0.42, side * (RIVER_HALF - 0.31)), Vector3(size, 0.18, 0.37), Color("#82c2bb"))
	box(self, Vector3(0, -0.52, 0), Vector3(size, 0.14, RIVER_HALF * 2.0), Color("#62b0c3"))
	var random := RandomNumberGenerator.new()
	random.seed = 4421
	for i in range(58):
		var x := random.randf_range(-WORLD_EXTENT + 1, WORLD_EXTENT - 1)
		var z := random.randf_range(-0.82, 0.82)
		if absf(x) > 1.4 and _visible_scenery(Vector3(x, 0, z)):
			box(self, Vector3(x, -0.438, z), Vector3(random.randf_range(0.25, 1.1), 0.018, 0.07), Color("#a9dbe0") if i % 3 == 0 else Color("#72becd"))
	for side in [-1, 1]:
		for x in range(-15, 16, 2):
			if absf(x) > 2:
				var position := Vector3(x + random.randf_range(-0.45, 0.45), -0.06, side * 1.35)
				if _visible_scenery(position):
					_reeds(position)

func _road_limits(lane: int) -> Vector2:
	var road := board.roads[lane]
	var direction: Vector3 = Traffic.DIRECTIONS[road.direction]
	var projected_origin := road.origin.dot(direction)
	return Vector2(-WORLD_EXTENT - projected_origin, WORLD_EXTENT - projected_origin)

func _uses_roundabout(lane: int) -> bool:
	return board.roads[lane].turn != null

func _roundabout_progress(lane: int) -> float:
	var road := board.roads[lane]
	return (ROUNDABOUT_CENTER - road.origin).dot(Traffic.DIRECTIONS[road.direction])

func _road_surface(lane: int, start: float, finish: float, horizontal: bool) -> void:
	var length := finish - start
	var middle := board.linear_world(lane, (start + finish) / 2.0)
	var pavement := Vector3(length, 0.10, 2.13) if horizontal else Vector3(2.13, 0.10, length)
	var asphalt := Vector3(length, 0.06, 1.56) if horizontal else Vector3(1.56, 0.06, length)
	box(self, middle, pavement, pavement_color)
	box(self, middle + Vector3(0, 0.05, 0), asphalt, ROAD)

func _build_streets() -> void:
	for lane in range(board.lane_count()):
		var road := board.roads[lane]
		var direction: Vector3 = Traffic.DIRECTIONS[road.direction]
		var normal := direction.cross(Vector3.UP)
		var limits := _road_limits(lane)
		var horizontal := absf(direction.x) > 0.5
		var holes: Array[Vector2] = []
		for segment in range(road.crossings.size()):
			if road.crossings[segment] == board.roundabout:
				continue
			var stop := board.stop_for(lane, segment)
			holes.append(Vector2(stop + Traffic.CROSS_HALF - 1.12, stop + Traffic.CROSS_HALF + 1.12))
		if _uses_roundabout(lane):
			var center := _roundabout_progress(lane)
			_road_surface(lane, limits.x, center - ROUNDABOUT_RADIUS + 0.28, horizontal)
			_road_surface(lane, center + ROUNDABOUT_RADIUS - 0.28, limits.y, horizontal)
			holes.append(Vector2(center - ROUNDABOUT_RADIUS - 0.16, center + ROUNDABOUT_RADIUS + 0.16))
		else:
			_road_surface(lane, limits.x, limits.y, horizontal)
		# The rendered road continues well beyond the camera; only the marked
		# approach segments participate in the gameplay simulation.
		for side in [-1, 1]:
			var cursor := limits.x
			for hole in holes:
				_road_curb(lane, cursor, hole.x, normal * side * 0.96, horizontal)
				cursor = hole.y
			_road_curb(lane, cursor, limits.y, normal * side * 0.96, horizontal)
		for segment in range(board.segment_count(lane)):
			var stop := board.stop_for(lane, segment)
			var paint := Vector3(0.075, 0.014, 1.25) if horizontal else Vector3(1.25, 0.014, 0.075)
			box(self, board.world(lane, stop) + Vector3(0, 0.09, 0), paint, PAINT)
			for i in range(1, board.capacity_for(lane, segment) + 1):
				for side in [-1, 1]:
					var mark: Vector3 = board.world(lane, stop - i * Traffic.UNIT) + normal * side * 0.65
					var dash := Vector3(0.045, 0.014, 0.20) if horizontal else Vector3(0.20, 0.014, 0.045)
					box(self, mark + Vector3(0, 0.09, 0), dash, PAINT)
			_road_arrow(lane, stop - board.capacity_for(lane, segment) * Traffic.UNIT * 0.77)
			if board.level >= 2 and road.crossings[segment] != board.roundabout:
				# Pedestrian zebra markings are part of the street scenery.
				var crossing := board.world(lane, stop + Traffic.CROSS_HALF + 1.04)
				for stripe in range(4):
					var mark := crossing + normal * (-0.48 + stripe * 0.32) + Vector3(0, 0.091, 0)
					var dimensions := Vector3(0.35, 0.012, 0.14) if horizontal else Vector3(0.14, 0.012, 0.35)
					box(self, mark, dimensions, PAINT)
		# Sparse paint continues into the approaches beyond the marked queues.
		for progress in range(-24, -7, 5):
			_road_arrow(lane, road.stops.front() + progress)
		var last: float = road.stops.back()
		for progress in range(5, 26, 5):
			if not _uses_roundabout(lane) or absf(last + progress - _roundabout_progress(lane)) > ROUNDABOUT_RADIUS + 0.6:
				_road_arrow(lane, last + progress)
	for crossing in range(board.crossing_count()):
		if crossing == board.roundabout:
			continue
		var center := board.centers[crossing]
		box(self, center + Vector3(0, 0.058, 0), Vector3(1.68, 0.064, 1.68), ROAD)
		for x in [-1, 1]:
			for z in [-1, 1]:
				var corner := center + Vector3(x * 1.09, 0.18, z * 1.09)
				rounded(self, corner, Vector3(0.14, 0.32, 0.14), Color("#536f6d"), 0.035)
				box(self, corner + Vector3(0, 0.09, 0), Vector3(0.15, 0.08, 0.15), PAINT)

func _road_arrow(lane: int, progress: float) -> void:
	var heading := board.roads[lane].direction
	var direction: Vector3 = Traffic.DIRECTIONS[heading]
	var normal := direction.cross(Vector3.UP)
	var arrow := board.linear_world(lane, progress) + Vector3(0, 0.091, 0)
	var stem := box(self, arrow, Vector3(0.10, 0.013, 0.45), PAINT)
	stem.rotation.y = [0.0, -PI / 2, PI / 2, PI][heading]
	for side in [-1, 1]:
		var tip := box(self, arrow + direction * 0.17 + normal * side * 0.10, Vector3(0.085, 0.013, 0.30), PAINT)
		tip.rotation.y = stem.rotation.y + side * PI / 4.0

func _cylinder(parent: Node3D, position: Vector3, radius: float, height: float, color: Color, segments: int = 28) -> MeshInstance3D:
	var key := Vector3(radius, height, segments)
	# Cylinder cache keys are distinct from the dimensions of box meshes.
	var cache_key := "cylinder-" + str(key)
	if not meshes.has(cache_key):
		var shape := CylinderMesh.new()
		shape.top_radius = radius
		shape.bottom_radius = radius
		shape.height = height
		shape.radial_segments = segments
		shape.rings = 1
		meshes[cache_key] = shape
	return _mesh(parent, position, meshes[cache_key], _material(color))

func _river_bridge() -> void:
	# Two stone abutments and a low deck sit beneath the continuous road.
	var stone := Color("#a9beb8")
	box(self, Vector3(0, -0.16, 0), Vector3(2.26, 0.34, 2.82), stone)
	for bank in [-1, 1]:
		box(self, Vector3(0, -0.34, bank * 1.15), Vector3(2.38, 0.57, 0.38), stone.darkened(0.12))
	for side in [-1, 1]:
		box(self, Vector3(side * 1.06, 0.12, 0), Vector3(0.21, 0.20, 2.88), stone.lightened(0.08))
		for i in range(5):
			var z := -1.35 + i * 0.675
			box(self, Vector3(side * 1.07, 0.28, z), Vector3(0.18, 0.40, 0.18), Color("#e0d7bf"))
			box(self, Vector3(side * 1.07, 0.49, z), Vector3(0.23, 0.08, 0.23), CURB)
		box(self, Vector3(side * 1.07, 0.43, 0), Vector3(0.12, 0.10, 2.82), Color("#9e876e"))

func _roundabout() -> void:
	var center := ROUNDABOUT_CENTER
	_cylinder(self, center + Vector3(0, 0.01, 0), ROUNDABOUT_RADIUS + 0.20, 0.10, pavement_color)
	_cylinder(self, center + Vector3(0, 0.058, 0), ROUNDABOUT_RADIUS, 0.07, ROAD, 32)
	_cylinder(self, center + Vector3(0, 0.125, 0), 0.92, 0.17, CURB)
	_cylinder(self, center + Vector3(0, 0.20, 0), 0.78, 0.12, Color("#8ba768"))
	_fountain(center + Vector3(0, 0.24, 0), 0.64)
	for i in range(8):
		var angle := i * TAU / 8
		var flower := center + Vector3(cos(angle) * 0.60, 0.36, sin(angle) * 0.60)
		_ellipsoid(self, flower, Vector3(0.19, 0.19, 0.19), Color("#f4d48a") if i % 2 == 0 else Color("#dc8775"))
	# Small broken markings follow the curved carriageway.
	for i in range(16):
		var angle := i * TAU / 16.0
		var at := center + Vector3(cos(angle) * 1.18, 0.098, sin(angle) * 1.18)
		var mark := box(self, at, Vector3(0.055, 0.012, 0.25), PAINT)
		mark.rotation.y = -angle

func _road_curb(lane: int, start: float, finish: float, offset: Vector3, horizontal: bool) -> void:
	if finish <= start:
		return
	var length := finish - start
	var center := board.linear_world(lane, (start + finish) / 2.0) + offset + Vector3(0, 0.06, 0)
	var dimensions := Vector3(length, 0.06, 0.13) if horizontal else Vector3(0.13, 0.06, length)
	box(self, center, dimensions, CURB)

func _build_exit_paths() -> void:
	for lane in range(board.lane_count()):
		var curve := Curve3D.new()
		curve.bake_interval = 0.075
		var height := Vector3(0, 0.10, 0)
		curve.add_point(board.world(lane, board.exit_for(lane) - 1.25) + height)
		curve.add_point(board.linear_world(lane, _road_limits(lane).y - 0.75) + height)
		exit_paths.append(curve)

func _retire_vehicle(node: CarVisual) -> void:
	node.visible = false
	pool[node.units].append(node)

func _advance_departures(delta: float) -> void:
	var viewport := get_viewport().get_visible_rect().grow(50.0)
	for index in range(departing.size() - 1, -1, -1):
		var node := departing[index]
		var curve := exit_paths[node.lane]
		var offset := minf(curve.get_baked_length(), node.exit_offset + 4.3 * delta)
		node.exit_offset = offset
		node.position = curve.sample_baked(offset, true)
		if node.stopped:
			node.stopped = false
			_set_brake(node, false)
		if offset >= curve.get_baked_length() or not viewport.has_point(camera.unproject_position(node.position)):
			_retire_vehicle(node)
			departing.remove_at(index)

func _clear_of_roads(at: Vector3, margin: float) -> bool:
	if board.level == 1 and absf(at.z) < RIVER_HALF + margin * 0.55:
		return false
	if board.level == 2 and at.distance_to(ROUNDABOUT_CENTER) < ROUNDABOUT_RADIUS + margin * 0.65:
		return false
	for lane in range(board.lane_count()):
		var road := board.roads[lane]
		var direction: Vector3 = Traffic.DIRECTIONS[road.direction]
		var along := (at - road.origin).dot(direction)
		var nearest := board.linear_world(lane, along)
		if at.distance_to(nearest) < margin:
			return false
	return true

func _decorate() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 519 + board.level * 317
	var walls := [Color("#e4b77e"), Color("#cbd9aa"), Color("#b9d7c4"), Color("#e9bf8b"), Color("#d9ccd9")]
	var roofs := [Color("#c86f62"), Color("#699ca0"), Color("#a77b6f"), Color("#70958c"), Color("#ad8a9d")]
	var shops := ["CAFÉ", "BOOKS", "BAKERY", "MARKET", "POST", "FLORIST"]
	var shop_index := board.level
	# Place modest scenery in curated lots. Foreground buildings stay low so
	# every playable lane remains readable from the fixed camera.
	for x in range(-14, 15, 3):
		for z in range(-14, 15, 3):
			var position := Vector3(x + random.randf_range(-0.20, 0.20), 0, z + random.randf_range(-0.20, 0.20))
			if not _visible_scenery(position):
				continue
			if board.level >= 2 and position.length() < 2.0:
				continue
			if not _clear_of_roads(position, 2.45):
				if _clear_of_roads(position, 1.70):
					if board.level == 3:
						_street_verge(position)
					elif random.randf() < 0.44:
						_tree(position)
				continue
			var choice := random.randi_range(0, 9)
			var wall: Color = walls[random.randi_range(0, walls.size() - 1)]
			var roof: Color = roofs[random.randi_range(0, roofs.size() - 1)]
			match board.level:
				0:
					if choice <= 3:
						_cottage(position, wall, roof)
					elif choice <= 5:
						_garden(position, choice == 5)
					elif choice == 6:
						_shop(position, wall, roof, shops[shop_index % shops.size()], 1.05, true)
						shop_index += 1
					elif choice == 7:
						_market_stall(position, roof)
					else:
						_grove(position, random)
				1:
					if choice <= 4:
						_grove(position, random)
					elif choice <= 6:
						_park(position, true)
					elif choice == 7:
						_garden(position, false)
					elif choice == 8:
						_cottage(position, wall, roof)
					else:
						_fountain_plaza(position)
				2:
					if choice <= 3:
						_shop(position, wall, roof, shops[shop_index % shops.size()], 1.15, choice % 2 == 0)
						shop_index += 1
					elif choice <= 5:
						_rowhouse(position, wall, roof)
					elif choice == 6:
						_market_stall(position, roof)
					elif choice == 7:
						_fountain_plaza(position)
					else:
						_grove(position, random)
				3:
					if choice <= 5:
						var height := 2.8 if (position.x > 3 or position.z < -4) and choice <= 2 else 1.5
						_urban_building(position, wall, roof, height, choice % 2 == 0)
					elif choice <= 7:
						_shop(position, wall, roof, shops[shop_index % shops.size()], 1.10)
						shop_index += 1
					elif choice == 8:
						_parking_court(position)
					else:
						_urban_square(position)
	if board.level == 2:
		# The warm district has an open market square between its streets.
		_garden(Vector3(-0.42, 0, 0.25), false)
		_bench(Vector3(0.65, 0, -1.38))
		_tree(Vector3(-1.55, 0, -1.4))
	# The grid's central block is a park, a distinct break in the urban roofs.
	if board.level == 3:
		_fountain_plaza(Vector3.ZERO)
		for corner in [Vector3(-1.58,0,-1.58), Vector3(1.58,0,-1.58), Vector3(-1.58,0,1.58), Vector3(1.58,0,1.58)]:
			_tree(corner)
	_add_lamps()

func _street_verge(position: Vector3) -> void:
	# Small individual landscaped sidewalk plots break up the city blocks.
	rounded(self, position + Vector3(0, 0.042, 0), Vector3(0.92, 0.08, 0.92), pavement_color, 0.06)
	box(self, position + Vector3(0, 0.13, 0), Vector3(0.60, 0.15, 0.60), Color("#92a88a"))
	_tree(position + Vector3(0, 0.20, 0))

func _add_lamps() -> void:
	# Lamps are outside the actual curb and use compact voxel fixtures.
	for crossing in range(board.crossing_count()):
		if crossing == board.roundabout:
			continue
		var center := board.centers[crossing]
		for side in [-1, 1]:
			var position := center + Vector3(side * 1.38, 0, -side * 1.38)
			_street_lamp(position)

func _street_lamp(position: Vector3) -> void:
	var pole := Color("#506c6b")
	box(self, position + Vector3(0, 0.11, 0), Vector3(0.22, 0.20, 0.22), pole)
	box(self, position + Vector3(0, 0.62, 0), Vector3(0.09, 1.05, 0.09), pole)
	rounded(self, position + Vector3(0, 1.19, 0), Vector3(0.25, 0.25, 0.25), Color("#fff0c3"), 0.035)
	box(self, position + Vector3(0, 1.34, 0), Vector3(0.30, 0.07, 0.30), pole)

func _grove(position: Vector3, random: RandomNumberGenerator) -> void:
	for offset in [Vector3(-0.72,0,-0.45), Vector3(0.62,0,0.43), Vector3(-0.72,0,0.84)]:
		var spot: Vector3 = position + offset
		if _clear_of_roads(spot, 1.52):
			if random.randf() < 0.22 and board.level != 2:
				_pine(spot)
			else:
				_tree(spot)

func _pine(position: Vector3) -> void:
	_shadow(self, position + Vector3(0.16, 0.06, 0.15), Vector2(1.8, 1.8))
	box(self, position + Vector3(0, 0.38, 0), Vector3(0.18, 0.70, 0.18), Color("#816a4c"))
	for i in range(4):
		var width := 1.18 - i * 0.23
		box(self, position + Vector3(0, 0.68 + i * 0.28, 0), Vector3(width, 0.34, width), tree_colors[0].lightened(i * 0.055))

func _reeds(position: Vector3) -> void:
	for i in range(3):
		var at := position + Vector3(i * 0.14 - 0.14, 0, 0)
		box(self, at + Vector3(0, 0.17, 0), Vector3(0.07, 0.36, 0.07), Color("#73985c"))
		box(self, at + Vector3(0, 0.38, 0), Vector3(0.12, 0.12, 0.12), Color("#b49b6b"))

func _garden(position: Vector3, crop: bool) -> void:
	var soil := Color("#aa875c") if crop else Color("#9dbb79")
	rounded(self, position + Vector3(0, 0.045, 0), Vector3(2.55, 0.10, 2.35), soil, 0.08)
	for row in range(3):
		for i in range(4):
			var at := position + Vector3(-0.78 + i * 0.52, 0.12, -0.68 + row * 0.68)
			if crop:
				box(self, at + Vector3(0, 0.07, 0), Vector3(0.34, 0.25, 0.32), Color("#76a45a"))
				box(self, at + Vector3(0, 0.24, 0), Vector3(0.19, 0.10, 0.19), Color("#e8b65b"))
			else:
				_ellipsoid(self, at, Vector3(0.30, 0.24, 0.30), Color("#6c9c66"))
				box(self, at + Vector3(0, 0.16, 0), Vector3(0.18, 0.12, 0.18), Color("#e7a17e") if (row + i) % 2 else Color("#f3d58c"))
	for side in [-1, 1]:
		box(self, position + Vector3(side * 1.28, 0.20, 0), Vector3(0.10, 0.33, 2.45), Color("#e8d7b3"))
		for z in [-1.0, 0.0, 1.0]:
			box(self, position + Vector3(side * 1.28, 0.27, z), Vector3(0.14, 0.46, 0.14), CURB)

func _market_stall(position: Vector3, roof: Color) -> void:
	_shadow(self, position + Vector3(0.1, 0.06, 0.15), Vector2(2.8, 2.4))
	box(self, position + Vector3(0, 0.062, 0), Vector3(2.45, 0.10, 1.96), pavement_color)
	box(self, position + Vector3(0, 0.36, 0), Vector3(1.90, 0.60, 0.90), Color("#b98c62"))
	for x in [-0.87, 0.87]:
		for z in [-0.52, 0.52]:
			box(self, position + Vector3(x, 0.79, z), Vector3(0.10, 1.44, 0.10), Color("#e8d2ac"))
	for i in range(6):
		box(self, position + Vector3(-0.86 + i * 0.34, 1.47, 0), Vector3(0.34, 0.16, 1.45), roof if i % 2 == 0 else PAINT)
	for i in range(3):
		box(self, position + Vector3(-0.63 + i * 0.63, 0.76, 0), Vector3(0.49, 0.25, 0.53), Color("#d3ad78"))
		for j in range(3):
			_ellipsoid(self, position + Vector3(-0.78 + i * 0.63 + j * 0.15, 0.94, 0), Vector3(0.17, 0.17, 0.21), Color("#e6af5e") if i % 2 else Color("#8daf68"))

func _fountain(position: Vector3, scale_factor: float = 1.0) -> void:
	_cylinder(self, position + Vector3(0, 0.12 * scale_factor, 0), 0.83 * scale_factor, 0.23 * scale_factor, Color("#e2d4bd"), 20)
	_cylinder(self, position + Vector3(0, 0.26 * scale_factor, 0), 0.69 * scale_factor, 0.08 * scale_factor, Color("#69b3c6"), 20)
	_cylinder(self, position + Vector3(0, 0.43 * scale_factor, 0), 0.14 * scale_factor, 0.36 * scale_factor, Color("#e8dfc9"), 12)
	_cylinder(self, position + Vector3(0, 0.62 * scale_factor, 0), 0.32 * scale_factor, 0.09 * scale_factor, Color("#eee7d3"), 16)
	_ellipsoid(self, position + Vector3(0, 0.76 * scale_factor, 0), Vector3(0.18, 0.28, 0.18) * scale_factor, Color("#a2d7db"))

func _fountain_plaza(position: Vector3) -> void:
	rounded(self, position + Vector3(0, 0.05, 0), Vector3(2.65, 0.08, 2.65), pavement_color, 0.10)
	for x in [-0.85, 0.85]:
		for z in [-0.85, 0.85]:
			box(self, position + Vector3(x, 0.12, z), Vector3(0.44, 0.14, 0.44), Color("#b5b8a1"))
			_ellipsoid(self, position + Vector3(x, 0.34, z), Vector3(0.45, 0.48, 0.45), tree_colors[1])
	_fountain(position, 1.0)

func _parking_court(position: Vector3) -> void:
	rounded(self, position + Vector3(0, 0.04, 0), Vector3(2.70, 0.09, 2.55), pavement_color, 0.07)
	box(self, position + Vector3(0, 0.092, 0), Vector3(2.35, 0.035, 2.18), Color("#9da8a5"))
	for side in [-1, 0, 1]:
		box(self, position + Vector3(side * 0.76, 0.121, 0), Vector3(0.052, 0.014, 1.67), PAINT)
	# Two clearly marked parking bays make the stationary props distinct
	# from the controlled traffic on the asphalt streets.
	for side in [-1, 1]:
		var at := position + Vector3(side * 0.38, 0.15, 0.05)
		var color := Color("#9aaeba") if side < 0 else Color("#d3b49e")
		rounded(self, at + Vector3(0, 0.18, 0), Vector3(0.56, 0.28, 0.91), color, 0.04)
		rounded(self, at + Vector3(0, 0.34, 0.02), Vector3(0.44, 0.21, 0.54), color.lightened(0.15), 0.035)
		for z in [-0.25, 0.25]:
			box(self, at + Vector3(0, 0.34, z), Vector3(0.39, 0.11, 0.04), GLASS)

func _urban_square(position: Vector3) -> void:
	rounded(self, position + Vector3(0, 0.045, 0), Vector3(2.65, 0.08, 2.65), pavement_color, 0.06)
	for stripe in [-0.65, 0.0, 0.65]:
		box(self, position + Vector3(stripe, 0.095, 0), Vector3(0.035, 0.013, 2.45), Color("#aebdb3"))
		box(self, position + Vector3(0, 0.095, stripe), Vector3(2.45, 0.013, 0.035), Color("#aebdb3"))
	_tree(position + Vector3(-0.72, 0, -0.72))
	_bench(position + Vector3(0.45, 0, 0.60))

func _rowhouse(position: Vector3, wall: Color, roof: Color) -> void:
	_shadow(self, position + Vector3(0.18, 0.06, 0.22), Vector2(3.2, 2.8))
	box(self, position + Vector3(0, 0.08, 0), Vector3(2.62, 0.13, 1.96), pavement_color)
	for side in [-1, 1]:
		var at := position + Vector3(side * 0.60, 0, 0)
		box(self, at + Vector3(0, 0.78, 0), Vector3(1.16, 1.38, 1.65), wall.lightened(0.07 if side > 0 else 0.0))
		for i in range(3):
			box(self, at + Vector3(0, 1.52 + i * 0.16, 0), Vector3(1.26, 0.18, 1.85 - i * 0.40), roof)
		box(self, at + Vector3(0, 0.45, 0.84), Vector3(0.37, 0.65, 0.08), roof.darkened(0.30))
		box(self, at + Vector3(0, 1.12, 0.85), Vector3(0.55, 0.43, 0.05), CURB)
		box(self, at + Vector3(0, 1.12, 0.89), Vector3(0.43, 0.32, 0.035), GLASS)

func _urban_building(position: Vector3, wall: Color, trim: Color, height: float, offices: bool) -> void:
	_shadow(self, position + Vector3(0.25, 0.06, 0.28), Vector2(3.4, 3.0))
	box(self, position + Vector3(0, 0.08, 0), Vector3(2.62, 0.13, 2.25), pavement_color)
	var facade := Color("#c4cbd1") if offices else wall
	rounded(self, position + Vector3(0, height / 2 + 0.13, 0), Vector3(2.24, height, 1.84), facade, 0.05)
	box(self, position + Vector3(0, height + 0.15, 0), Vector3(2.50, 0.16, 2.04), trim)
	box(self, position + Vector3(-0.50, height + 0.29, -0.32), Vector3(0.56, 0.23, 0.48), Color("#9dada9"))
	var floors := floori(height / 0.53)
	for floor in range(floors):
		var y := 0.47 + floor * 0.53
		if offices:
			box(self, position + Vector3(0, y, 0.94), Vector3(1.87, 0.30, 0.045), GLASS.lightened(0.14))
			box(self, position + Vector3(-1.14, y, 0), Vector3(0.04, 0.30, 1.46), GLASS)
			for x in [-0.62, 0.0, 0.62]:
				box(self, position + Vector3(x, y, 0.97), Vector3(0.06, 0.33, 0.045), Color("#b8c4c0"))
		else:
			for x in [-0.66, 0.0, 0.66]:
				box(self, position + Vector3(x, y, 0.94), Vector3(0.42, 0.33, 0.045), GLASS.lightened(0.1))
				if floor > 0:
					box(self, position + Vector3(x, y - 0.19, 1.03), Vector3(0.49, 0.08, 0.23), trim)
	box(self, position + Vector3(0, 0.42, 0.97), Vector3(0.52, 0.67, 0.07), Color("#596c71"))

func _cottage(pos: Vector3, walls: Color, roof: Color) -> void:
	var node := Node3D.new()
	node.position = pos
	add_child(node)
	_shadow(node, Vector3(0.2, 0.06, 0.25), Vector2(3.4, 2.8))
	box(node, Vector3(0, 0.11, 0), Vector3(2.5, 0.16, 2.0), PAVING)
	rounded(node, Vector3(0, 0.75, 0), Vector3(2.12, 1.25, 1.65), walls, 0.035)
	for step in range(3):
		box(node, Vector3(0, 1.47 + step * 0.16, 0), Vector3(2.42, 0.19, 1.95 - step * 0.50), roof.lightened(step * 0.045))
	box(node, Vector3(-0.55, 1.83, -0.4), Vector3(0.24, 0.55, 0.24), roof.darkened(0.22))
	box(node, Vector3(0, 0.55, 0.84), Vector3(0.42, 0.82, 0.045), roof.darkened(0.28))
	for x in [-0.65, 0.65]:
		box(node, Vector3(x, 0.83, 0.84), Vector3(0.48, 0.50, 0.05), CURB)
		box(node, Vector3(x, 0.83, 0.875), Vector3(0.35, 0.36, 0.025), GLASS)
	box(node, Vector3(-1.07, 0.84, 0.05), Vector3(0.035, 0.46, 0.48), GLASS)
func _shop(pos: Vector3, walls: Color, roof: Color, title: String, height: float, gable: bool = false) -> void:
	var node := Node3D.new()
	node.position = pos
	add_child(node)
	_shadow(node, Vector3(0.28, 0.058, 0.30), Vector2(3.85, 3.25))
	rounded(node, Vector3(0, 0.07, 0), Vector3(2.8, 0.15, 2.15), PAVING, 0.08)
	rounded(node, Vector3(0, height / 2 + 0.12, 0), Vector3(2.36, height, 1.76), walls, 0.07)
	var roof_y := height + 0.15
	rounded(node, Vector3(0, roof_y, 0), Vector3(2.58, 0.25, 2.0), roof, 0.10)
	if gable:
		# A raised center roof adds a distinctive terracotta profile.
		rounded(node, Vector3(0, roof_y + 0.20, 0), Vector3(1.85, 0.27, 1.46), roof.lightened(0.09), 0.09)
	else:
		rounded(node, Vector3(0, roof_y + 0.15, 0), Vector3(2.18, 0.10, 1.60), roof.lightened(0.16), 0.03)
	box(node, Vector3(-0.80, roof_y + 0.18, -0.45), Vector3(0.26, 0.22, 0.31), Color("#dde1ce"))
	box(node, Vector3(0, 0.55, 0.896), Vector3(0.52, 0.86, 0.07), roof.darkened(0.25))
	box(node, Vector3(0, 0.69, 0.94), Vector3(0.38, 0.47, 0.02), GLASS)
	box(node, Vector3(0.16, 0.45, 0.965), Vector3(0.055, 0.045, 0.04), PAINT)
	for x in [-0.77, 0.77]:
		box(node, Vector3(x, 0.77, 0.90), Vector3(0.63, 0.58, 0.08), CURB)
		box(node, Vector3(x, 0.77, 0.95), Vector3(0.48, 0.43, 0.03), GLASS)
		box(node, Vector3(x, 0.77, 0.978), Vector3(0.045, 0.43, 0.025), CURB)
		box(node, Vector3(x, 0.45, 0.98), Vector3(0.65, 0.075, 0.20), CURB)
	for side in [-1, 1]:
		for z in [-0.46, 0.45]:
			box(node, Vector3(side * 1.184, 0.83, z), Vector3(0.035, 0.54, 0.49), GLASS)
			box(node, Vector3(side * 1.205, 0.83, z), Vector3(0.025, 0.54, 0.04), CURB)
	for i in range(8):
		var canopy := box(node, Vector3(-1.0 + i * 0.285, 1.15, 1.04), Vector3(0.285, 0.10, 0.50), roof if i % 2 == 0 else PAINT)
		canopy.rotation_degrees.x = -12
	var sign := Label3D.new()
	sign.text = title
	sign.font = TOWN_FONT
	sign.font_size = 44
	sign.pixel_size = 0.011
	sign.modulate = Color("#293f40")
	sign.outline_size = 0
	sign.rotation_degrees.x = -90
	sign.position = Vector3(0, roof_y + (0.39 if gable else 0.255), 0.10)
	node.add_child(sign)

func _tree(pos: Vector3) -> void:
	_shadow(self, pos + Vector3(0.22, 0.06, 0.23), Vector2(1.65, 1.55))
	box(self, pos + Vector3(0, 0.34, 0), Vector3(0.19, 0.60, 0.19), Color("#876849"))
	rounded(self, pos + Vector3(0, 0.90, 0), Vector3(0.91, 0.76, 0.87), tree_colors[0], 0.035)
	rounded(self, pos + Vector3(-0.20, 1.20, -0.18), Vector3(0.63, 0.49, 0.64), tree_colors[1], 0.035)
	rounded(self, pos + Vector3(0.26, 0.73, 0.12), Vector3(0.55, 0.50, 0.55), tree_colors[2], 0.025)

func _bench(pos: Vector3) -> void:
	_shadow(self, pos + Vector3(0.12, 0.058, 0.16), Vector2(1.4, 0.9))
	for x in [-0.38, 0.38]:
		box(self, pos + Vector3(x, 0.18, 0), Vector3(0.10, 0.36, 0.36), Color("#637c76"))
	for z in [-0.14, 0.0, 0.14]:
		rounded(self, pos + Vector3(0, 0.35, z), Vector3(1.02, 0.10, 0.12), Color("#bc885e"), 0.025)
	rounded(self, pos + Vector3(0, 0.56, 0.18), Vector3(1.02, 0.20, 0.09), Color("#bc885e"), 0.025)

func _plaza(pos: Vector3) -> void:
	rounded(self, pos + Vector3(0, 0.065, 0), Vector3(3.25, 0.075, 1.55), PAVING, 0.035)
	for i in range(3):
		var at := pos + Vector3(-1.0 + i, 0.13, -0.42)
		rounded(self, at, Vector3(0.66, 0.27, 0.38), Color("#c6a580"), 0.04)
		for x in [-0.18, 0.18]:
			_ellipsoid(self, at + Vector3(x, 0.23, 0), Vector3(0.39, 0.38, 0.38), Color("#73976d"))
	_bench(pos + Vector3(0, 0, 0.42))

func _park(pos: Vector3, small: bool = false) -> void:
	var breadth := 2.9 if small else 3.25
	var length := 2.8 if small else 4.25
	rounded(self, pos + Vector3(0, 0.065, 0), Vector3(breadth, 0.07, length), Color("#a3c09a"), 0.04)
	box(self, pos + Vector3(0, 0.11, 0), Vector3(0.57, 0.03, length - 0.22), PAVING)
	_tree(pos + Vector3(-0.94, 0, -length * 0.23))
	_tree(pos + Vector3(0.97, 0, length * 0.24))
	_bench(pos + Vector3(-0.92, 0, length * 0.28))
	for i in range(3):
		var flower := pos + Vector3(0.88 + 0.16 * (i % 2), 0.12, -0.62 + i * 0.26)
		_ellipsoid(self, flower, Vector3(0.18, 0.20, 0.18), Color("#71936b"))
		_ellipsoid(self, flower + Vector3(0.02, 0.10, 0), Vector3(0.14, 0.08, 0.13), Color("#efc879") if i % 2 == 0 else Color("#e99a88"))

func _colored_batch(parent: Node3D, nodes: Array[MeshInstance3D]) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in nodes:
		var material := part.material_override as StandardMaterial3D
		var local := parent.global_transform.affine_inverse() * part.global_transform
		var normals_transform := local.basis.inverse().transposed()
		for number in range(part.mesh.get_surface_count()):
			var arrays := part.mesh.surface_get_arrays(number)
			var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			var count: int = indices.size() if indices != null and not indices.is_empty() else positions.size()
			for index in range(count):
				var vertex: int = indices[index] if indices != null and not indices.is_empty() else index
				surface.set_color(material.albedo_color)
				surface.set_normal((normals_transform * normals[vertex]).normalized() if not normals.is_empty() else Vector3.UP)
				surface.add_vertex(local * positions[vertex])
		part.visible = false
		part.queue_free()
	surface.index()
	return _mesh(parent, Vector3.ZERO, surface.commit(), vertex_material)

func _uniform_batch(parent: Node3D, nodes: Array[MeshInstance3D], material: Material) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in nodes:
		var transform := parent.global_transform.affine_inverse() * part.global_transform
		for number in range(part.mesh.get_surface_count()):
			surface.append_from(part.mesh, number, transform)
		part.visible = false
		part.queue_free()
	return _mesh(parent, Vector3.ZERO, surface.commit(), material)

func _batch_static() -> void:
	var solid: Array[MeshInstance3D] = []
	var shadows: Array[MeshInstance3D] = []
	for item: Node in find_children("*", "MeshInstance3D", true, false):
		var part := item as MeshInstance3D
		if part.material_override == shadow_material:
			shadows.append(part)
		else:
			solid.append(part)
	_colored_batch(self, solid).name = "TownScenery"
	_uniform_batch(self, shadows, shadow_material).name = "TownShadows"

func _make_vehicle_template(units: int) -> ArrayMesh:
	var length := units * Traffic.UNIT - Traffic.GAP
	var rig := Node3D.new()
	add_child(rig)
	rounded(rig, Vector3(0, 0.14, 0), Vector3(0.65, 0.20, length - 0.05), TIRES)
	rounded(rig, Vector3(0, 0.29, 0), Vector3(0.67, 0.31, length), BODY_SLOT, 0.044)
	if units == 1:
		rounded(rig, Vector3(0, 0.50, 0.035), Vector3(0.52, 0.24, length * 0.65), ROOF_SLOT, 0.04)
		for z in [-0.19, 0.23]:
			rounded(rig, Vector3(0, 0.49, z), Vector3(0.46, 0.145, 0.053), GLASS.lightened(0.22), 0.02)
		for side in [-1, 1]:
			rounded(rig, Vector3(side * 0.258, 0.495, 0.02), Vector3(0.025, 0.13, 0.32), GLASS, 0.01)
	else:
		rounded(rig, Vector3(0, 0.51, -length * 0.31), Vector3(0.57, 0.36, 0.47), Color("#edd4b2"), 0.075)
		rounded(rig, Vector3(0, 0.56, -length * 0.46), Vector3(0.47, 0.18, 0.035), GLASS.lightened(0.28), 0.014)
		rounded(rig, Vector3(0, 0.52, 0.24), Vector3(0.66, 0.43, 0.91), Color("#fbecd0"), 0.075)
		# Cargo on the roof makes a two-space bakery van unmistakable.
		_ellipsoid(rig, Vector3(0, 0.78, 0.23), Vector3(0.37, 0.20, 0.75), Color("#e0a052"))
		for i in range(3):
			var mark := box(rig, Vector3(0, 0.87, -0.01 + i * 0.22), Vector3(0.23, 0.022, 0.052), Color("#f6d38c"))
			mark.rotation_degrees.y = 24
	for x in [-0.22, 0.22]:
		rounded(rig, Vector3(x, 0.28, -length / 2.0 - 0.008), Vector3(0.14, 0.08, 0.032), Color("#fff1bc"), 0.01)
		rounded(rig, Vector3(x, 0.27, length / 2.0 + 0.008), Vector3(0.14, 0.085, 0.032), BRAKE_SLOT, 0.01)
	for x in [-0.30, 0.30]:
		for z in [-length * 0.31, length * 0.31]:
			_wheel(rig, Vector3(x, 0.115, z))
	var parts: Array[MeshInstance3D] = []
	for item in rig.get_children():
		if item is MeshInstance3D:
			parts.append(item)
	var template := _colored_batch(rig, parts).mesh as ArrayMesh
	rig.queue_free()
	return template

func _vehicle_mesh(units: int, tint: Color, stopped: bool) -> ArrayMesh:
	var key := "%d:%s:%d" % [units, tint.to_html(), int(stopped)]
	if vehicle_variants.has(key):
		return vehicle_variants[key]
	if not vehicle_templates.has(units):
		vehicle_templates[units] = _make_vehicle_template(units)
	var template: ArrayMesh = vehicle_templates[units]
	var arrays := template.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var roof := tint.lightened(0.20)
	var brake := BRAKE_ON if stopped else BRAKE_OFF
	for index in range(colors.size()):
		if colors[index] == BODY_SLOT:
			colors[index] = tint
		elif colors[index] == ROOF_SLOT:
			colors[index] = roof
		elif colors[index] == BRAKE_SLOT:
			colors[index] = brake
	arrays[Mesh.ARRAY_COLOR] = colors
	var variant := ArrayMesh.new()
	variant.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	vehicle_variants[key] = variant
	return variant

func _make_vehicle_shadows() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = plane
	instances.instance_count = 32
	instances.visible_instance_count = 0
	vehicle_shadows = MultiMeshInstance3D.new()
	vehicle_shadows.name = "VehicleShadows"
	vehicle_shadows.multimesh = instances
	vehicle_shadows.material_override = shadow_material
	vehicle_shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(vehicle_shadows)

func _update_vehicle_shadows() -> void:
	var instances := vehicle_shadows.multimesh
	var total := vehicles.size() + departing.size()
	if total > instances.instance_count:
		instances.instance_count = maxi(total, instances.instance_count * 2)
	var index := 0
	for collection in [vehicles.values(), departing]:
		for node: CarVisual in collection:
			var local_shadow := Transform3D(Basis.from_scale(Vector3(0.96, 1, node.length + 0.42)), Vector3(0.035, -0.009, 0.045))
			instances.set_instance_transform(index, node.transform * local_shadow)
			index += 1
	instances.visible_instance_count = total

func _vehicle(car: Traffic.Vehicle) -> CarVisual:
	var node: CarVisual
	if not pool[car.units].is_empty():
		node = pool[car.units].pop_back()
		node.visible = true
	else:
		node = CarVisual.new()
		node.units = car.units
		add_child(node)
		node.rig = Node3D.new()
		node.add_child(node.rig)
		node.solid = _mesh(node.rig, Vector3.ZERO, _vehicle_mesh(car.units, car.tint, car.speed < 0.2), vertex_material)
	node.lane = car.lane
	node.length = car.length
	node.tint = car.tint
	node.exit_offset = 0.0
	node.entry_offset = 0.0
	node.rotation.y = [0.0, -PI / 2.0, PI / 2.0, PI][board.roads[car.lane].direction]
	node.last_speed = car.speed
	node.pitch = 0.0
	node.rig.rotation.x = 0.0
	node.stopped = car.speed < 0.2
	_set_brake(node, node.stopped)
	return node

func _set_brake(node: CarVisual, stopped: bool) -> void:
	node.solid.mesh = _vehicle_mesh(node.units, node.tint, stopped)

func sync(model: Traffic, alpha: float, reduced_motion: bool = false, delta: float = 0.0) -> void:
	var live: Dictionary = {}
	for lane in range(model.lane_count()):
		for car: Traffic.Vehicle in model.lanes[lane]:
			live[car.id] = true
			if not vehicles.has(car.id):
				vehicles[car.id] = _vehicle(car)
				# Newly admitted cars roll in from just behind the approach.
				# This visual offset never changes the simulated bumper position.
				if model.started and delta > 0.0 and not reduced_motion:
					vehicles[car.id].entry_offset = 1.15
			var node: CarVisual = vehicles[car.id]
			node.entry_offset = move_toward(node.entry_offset, 0.0, delta * 5.8)
			var progress := lerpf(car.previous, car.front, alpha) - car.length / 2.0 - node.entry_offset
			node.position = model.world(lane, progress)
			node.position.y = 0.10
			if model.roads[lane].turn != null:
				var heading := model.heading_at(lane, progress)
				node.rotation.y = atan2(-heading.x, -heading.z)
			var stopped := car.speed < 0.2
			if node.stopped != stopped:
				node.stopped = stopped
				_set_brake(node, stopped)
			var pitch := clampf((node.last_speed - car.speed) * 0.35, -0.075, 0.075)
			node.pitch = lerpf(node.pitch, pitch, 0.24)
			node.rig.rotation.x = 0.0 if reduced_motion else node.pitch
			node.last_speed = car.speed
	for id in vehicles.keys():
		if not live.has(id):
			var node: CarVisual = vehicles[id]
			if delta > 0.0 and model.started:
				var curve := exit_paths[node.lane]
				node.exit_offset = curve.get_closest_offset(node.position)
				node.rig.rotation.x = 0.0
				departing.append(node)
			else:
				_retire_vehicle(node)
			vehicles.erase(id)
	if delta > 0.0:
		_advance_departures(delta)
	_update_vehicle_shadows()

func clear_vehicles() -> void:
	for node: CarVisual in vehicles.values():
		_retire_vehicle(node)
	for node in departing:
		_retire_vehicle(node)
	vehicles.clear()
	departing.clear()
	vehicle_shadows.multimesh.visible_instance_count = 0
