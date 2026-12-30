class_name Town
extends Node3D
## Handmade, reusable low-poly scenery. Only Traffic controls vehicle motion.

const Scramble := preload("res://scripts/streetscapes/scramble.gd")
const TourFleet := preload("res://scripts/streetscapes/tour_fleet.gd")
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
const RIVER_HALF := 1.18
const TERRACE_EDGE := 4.90
const TERRACE_HEIGHT := 1.0
const TOWN_FONT := preload("res://assets/Nunito-Black.ttf")
const DistrictLight := preload("res://scripts/streetscapes/district_light.gd")
const WEATHER_SHADER := preload("res://assets/shaders/town_weather.gdshader")
const WATER_COLORS: Array[Color] = [
	Color("#62b0c3"), Color("#82c2bb"), Color("#a9dbe0"), Color("#72becd"),
	Color("#65bbce"), Color("#b2e2e7"), Color("#9ed8d1"), Color("#60b5c9"),
	Color("#eef3d7"), Color("#a7dfe1"), Color("#83c6d4"),
	Color("#69b3c6"), Color("#a2d7db")
]
static var WINDOW_COLORS: Array[Color] = [
	GLASS, GLASS.lightened(0.10), GLASS.lightened(0.14), GLASS.lightened(0.15), GLASS.lightened(0.20),
	Color("#4f778c"), Color("#647c8b"), Color("#5c7584"), Color("#5e8194")
]

class CarVisual:
	extends Node3D
	var rig: Node3D
	var solid: MeshInstance3D
	var tint: Color
	var livery: Array = []
	var stopped := false
	var units: int
	var last_speed := 0.0
	var pitch := 0.0
	var lane := 0
	var exit_offset := 0.0
	var length := 0.72
	var local_shadow: Transform3D
	var local_beam: Transform3D
	var last_frame := 0
	var police_marker: MeshInstance3D
	var tow_marker: MeshInstance3D

var materials: Dictionary = {}
var meshes: Dictionary = {}
var vehicles: Dictionary = {}
var frame_id := 0
var active_cars: Array[CarVisual] = []
var retired_ids: Array[int] = []
var toll_arms: Array[Node3D] = []
var pool: Dictionary = {1: [], 2: []}
var departing: Array[CarVisual] = []
var exit_paths: Array[Curve3D] = []
var camera: Camera3D
var board: Traffic
const TourSpan := preload("res://scripts/streetscapes/tour_spans.gd")
const TourPassages := preload("res://scripts/streetscapes/tour_passages.gd")
var span_bridge: TourSpan
const RoadArrows = preload("res://scripts/road_arrows.gd")
var road_arrows: RoadArrows
const CityLife = preload("res://scripts/streetscapes/city_life.gd")
var activity: CityLife
var reflections: MultiMeshInstance3D
var ground_color := GRASS
var pavement_color := PAVING
var tree_colors: Array[Color] = [Color("#4d995d"), Color("#6bb66a"), Color("#75b970")]
var scenery_bounds := Rect2()
var scenery_focus := Rect2()
var entry_extensions := PackedFloat32Array()
var landmark_bounds: Dictionary[String, Rect2] = {}
var support_bounds: Array[Rect2] = []
var scenery_composition := ""
var scenery_sites: Array[Dictionary] = []
var scenery_access: Array[Dictionary] = []
var scenery_rejected := PackedStringArray()
var scenery_skipped: Array[Dictionary] = []
var scenery_bounds_errors := PackedStringArray()
var force_procedural := false
var baked_scenery := false
static var shadow_texture: ImageTexture
var drift_frame := -1
var shadow_material: StandardMaterial3D
var vertex_material: StandardMaterial3D
var district_mask: ImageTexture
var atmosphere_material: ShaderMaterial
var vehicle_weather_material: ShaderMaterial
var active_vehicle_material: Material
var town_solids: Array[MeshInstance3D] = []
var environment: Environment
var sun: DirectionalLight3D
var lamp_positions: PackedVector3Array = []
var lamp_glows: MultiMeshInstance3D
var headlights: MultiMeshInstance3D
var time_of_day := TownConditions.TimeOfDay.DAY
var weather := TownConditions.Weather.CLEAR
var lights_on := false
var vehicle_shadows: MultiMeshInstance3D
var bridge_leaves: Array[Node3D] = []
var gate_arms: Array[Node3D] = []
var local_barriers: Dictionary = {}
var tour_obstacles: Dictionary = {}
var tour_leaves: Dictionary = {}
var tour_awnings: Dictionary = {}
var tram_visual: Node3D
var passing_vehicle: Node3D
const VEHICLE_LIBRARY := "res://assets/neighborhoods/vehicles.res"
static var vehicle_templates: Dictionary = {}
static var service_meshes: Dictionary = {}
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
	if not shadow_texture:
		var pixels := Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
		for y in range(48):
			for x in range(48):
				var radius := (Vector2(x, y) - Vector2(23.5, 23.5)).length() / 23.5
				var opacity := clampf((1.0 - radius) * 1.9, 0.0, 1.0)
				pixels.set_pixel(x, y, Color(1, 1, 1, opacity * opacity))
		shadow_texture = ImageTexture.create_from_image(pixels)
	shadow_material = StandardMaterial3D.new()
	shadow_material.albedo_texture = shadow_texture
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
	if not board.tour.is_empty() and TourSpan.LINKS.has(board.tour.name):
		span_bridge = TourSpan.new(self)
	_set_neighborhood_palette()
	_make_shadow_material()
	vertex_material = StandardMaterial3D.new()
	vertex_material.vertex_color_use_as_albedo = true
	vertex_material.vertex_color_is_srgb = true
	vertex_material.roughness = 0.8
	var world_environment := WorldEnvironment.new()
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = ground_color
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_environment.environment = environment
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -31, 0)
	sun.light_color = Color("#fff3dd")
	sun.light_energy = 1.15
	# Fixed orthographic framing needs only one directional shadow map.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 64.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.1
	sun.shadow_blur = 0.8
	sun.shadow_enabled = true
	add_child(sun)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 1.0
	camera.far = 76.0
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
		if board.level == Traffic.SKYWAY:
			_build_overpass()
		elif board.level == Traffic.SPIRAL:
			_build_raised_decks([0,3,4], {0:1})
		elif board.custom_network() and board.level == 9:
			_braid_viaduct()
		elif board.is_coastal_ring():
			_build_raised_decks([0,2], {0:2,2:1})
		if board.level == 1:
			_river_bridge()
		if board.roundabout >= 0:
			_roundabout(board.roundabout)
		if board.second_circle >= 0:
			_roundabout(board.second_circle)
		_build_gate_scenery()
		if not board.tour.is_empty():
			_build_tour_civil_works()
		if board.level == Traffic.TRAM:
			_build_tram_tracks()
		_decorate()
		_batch_static()
	road_arrows = RoadArrows.new()
	add_child(road_arrows)
	road_arrows.setup(board)
	_build_gate_visuals()
	if board.level == Traffic.HIGHWAY and board.city.mode == "trial": _toll_plaza()
	_build_local_gate_visuals()
	_build_exit_paths()
	_make_vehicle_shadows()
	_make_atmosphere()
	if not board.tour.is_empty() or landmark_bounds.has("sports-stadium"):
		activity = CityLife.new()
		activity.build(self)
	reflections = _glow_batch(48,Color(0.75,0.88,1.0,0.29))
	set_conditions(time_of_day, weather)
	camera.current = true

static func scenery_path(level: int) -> String:
	return "res://assets/neighborhoods/level-%d.scn" % (level + 1)

static func board_scenery_path(model: Traffic) -> String:
	if model.is_coastal_ring() or model.custom_network() or model.second_circle >= 0:
		return "res://assets/neighborhoods/trial-%d.scn" % model.level
	return scenery_path(model.level)

static func prefetch_scenery(level: int) -> void:
	if OS.has_feature("web") or level < 0 or level >= Traffic.LEVEL_COUNT:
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
	var path := board_scenery_path(board)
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
	district_mask = scenery.get_meta("district_mask")
	var solid := scenery.get_node("TownScenery") as MeshInstance3D
	solid.material_override = vertex_material
	var shadows := scenery.get_node("TownShadows") as MeshInstance3D
	shadows.material_override = shadow_material
	lamp_positions = scenery.get_meta("lamp_positions", PackedVector3Array())
	scenery_composition = scenery.get_meta("composition", "")
	scenery_sites.assign(scenery.get_meta("sites", []))
	scenery_skipped.assign(scenery.get_meta("skipped_sites", []))
	for record in scenery_skipped:
		scenery_rejected.append(record.role)
	scenery_access.assign(scenery.get_meta("access", []))
	support_bounds.assign(scenery.get_meta("supports", []))
	landmark_bounds.assign(scenery.get_meta("landmarks", {}))
	return true

func fit_board(viewport: Vector2, top: float, bottom: float) -> void:
	var right := camera.global_basis.x
	var up := camera.global_basis.y
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for lane in range(board.lane_count()):
		var travel: Vector3 = Traffic.DIRECTIONS[board.roads[lane].direction]
		var across := travel.cross(Vector3.UP)
		# Frame the playable approach and final crossing. Cars can continue
		# along the decorative exit streets beyond the edge of the camera.
		var approach := board.stop_for(lane) - board.capacity_for(lane) * Traffic.UNIT - 0.12
		var visible_exit := board.clearance_for(lane, board.segment_count(lane) - 1) + 0.35
		var samples: Array[float] = [approach, visible_exit]
		if board.roads[lane].route != null:
			var count := ceili((visible_exit - approach) / 0.45)
			for i in range(1, count):
				samples.append(lerpf(approach, visible_exit, float(i) / count))
		elif board.roads[lane].bend != null:
			for i in range(1, 9):
				samples.append(lerpf(approach, board.roads[lane].bend_end, i / 8.0))
		for progress in samples:
			var normal := across
			if board.roads[lane].route != null or (board.roads[lane].bend != null and progress <= board.roads[lane].bend_end):
				normal = board.heading_at(lane, progress).cross(Vector3.UP).normalized()
			for side in [-1, 1]:
				var point: Vector3 = board.world(lane, progress) + normal * 1.05 * side
				var projected := Vector2(point.dot(right), point.dot(up))
				minimum = minimum.min(projected)
				maximum = maximum.max(projected)
	for circle in [board.roundabout, board.second_circle]:
		if circle < 0:
			continue
		for i in range(16):
			var angle := i * TAU / 16.0
			var point := board.centers[circle] + Vector3(cos(angle), 0, sin(angle)) * (ROUNDABOUT_RADIUS * board.circle_scale + 0.30)
			var projected := Vector2(point.dot(right), point.dot(up))
			minimum = minimum.min(projected)
			maximum = maximum.max(projected)
	if board.level == Traffic.GARAGE:
		var mouth := board.world(Traffic.GARAGE_LANE, -7.3)
		for point in [mouth + Vector3(-2.0, 2.8, -2.4), mouth + Vector3(-2.0, 2.8, 2.4)]:
			var projected := Vector2(point.dot(right), point.dot(up))
			minimum = minimum.min(projected)
			maximum = maximum.max(projected)
	var span := maximum - minimum
	camera.size = maxf(span.x * viewport.y / maxf(1.0, viewport.x - 16.0), span.y * viewport.y / maxf(1.0, viewport.y - top - bottom))
	var center := (minimum + maximum) / 2.0
	var offset := (top - bottom) * 0.5 * camera.size / viewport.y
	var target := right * center.x + up * (center.y + offset)
	camera.position = target + camera.global_basis.z * 36.0
	# A wider crop can reveal a spawn point. Use only the decorative
	# asphalt upstream of it, leaving garage doors and transfers alone.
	entry_extensions.resize(board.lane_count())
	entry_extensions.fill(0.0)
	var half_view := viewport * (0.5 * camera.size / viewport.y) + Vector2.ONE
	for lane in board.lane_count():
		if board.is_receiver(lane) or (board.level == Traffic.GARAGE and lane == Traffic.GARAGE_LANE):
			continue
		var entry := board.entry_for(lane)
		var start := entry
		var limit := _road_limits(lane).x + 2.0 * Traffic.UNIT
		while start > limit:
			var relative := board.world(lane, start) - target
			if absf(relative.dot(right)) > half_view.x or absf(relative.dot(up)) > half_view.y:
				break
			start = maxf(limit, start - 0.5)
		entry_extensions[lane] = entry - start

func _prepare_scenery_bounds() -> void:
	# The terrain, streets and water always extend to the world boundary.
	# Bake both orientations so rotation and browser resizing can reveal
	# the side streets without regenerating the neighborhood.
	var right := camera.global_basis.x
	var up := camera.global_basis.y
	var viewport_sizes := [Vector2(320, 568), Vector2(320, 693), Vector2(375, 667), Vector2(390, 932), Vector2(430, 932), Vector2(1920, 1080)]
	for size: Vector2 in viewport_sizes:
		if size.x < 1 or size.y < 1:
			continue
		fit_board(size, 136.0, 104.0)
		var half_extent := Vector2(camera.size * size.x / size.y, camera.size) / 2.0
		var center := Vector2(camera.position.dot(right), camera.position.dot(up))
		var bounds := Rect2(center - half_extent, half_extent * 2.0)
		scenery_bounds = bounds if scenery_bounds.size == Vector2.ZERO else scenery_bounds.merge(bounds)
	scenery_bounds = scenery_bounds.grow(2.0)
	# A fixed reference frame keeps the authored infill independent of
	# the current device and of which release renderer baked the scenery.
	fit_board(Vector2(390, 844), 86.0, 78.0)
	var focus_half := Vector2(camera.size * 390.0 / 844.0, camera.size) / 2.0
	var focus_center := Vector2(camera.position.dot(right), camera.position.dot(up))
	scenery_focus = Rect2(focus_center - focus_half, focus_half * 2.0)

func _visible_scenery(position: Vector3) -> bool:
	return scenery_bounds.has_point(Vector2(position.dot(camera.global_basis.x), position.dot(camera.global_basis.y)))

func _set_neighborhood_palette() -> void:
	if not board.tour.is_empty():
		if board.tour.has("colors"):
			var foliage := Color(board.tour.colors[2])
			tree_colors = [foliage.darkened(0.18),foliage,foliage.lightened(0.2)]
			ground_color = foliage.lightened(0.3)
			if board.tour.kind in ["city","works","shops"]:
				ground_color = Color("#a5ada3").lerp(foliage,0.25)
			if board.tour.kind == "farm":
				ground_color = Color(board.tour.colors[0]).lerp(Color("#dfb57c"),0.55)
			pavement_color = Color("#b6b5a7").lerp(Color(board.tour.colors[1]),0.29)
			return
		match str(board.tour.feature):
			"market", "palm": ground_color = Color("#d8bc8b")
			"desert": ground_color = Color("#b87948")
			"skerries", "tunnel": ground_color = Color("#779689")
			"pass", "safari": ground_color = Color("#c1a05e")
			"stacks": ground_color = Color("#a69960")
			"viaduct", "brt": ground_color = Color("#d1b080")
			"cedars":
				ground_color = Color("#958944")
				tree_colors = [Color("#b4422d"), Color("#e88c24"), Color("#f2bd36")]
			"spiralrail", "wildbridge":
				ground_color = Color("#74a184")
				tree_colors = [Color("#254f4d"), Color("#3b7461"), Color("#699467")]
			_: ground_color = Color("#a8b7a7") if board.tour.kind in ["city", "terminal", "works"] else Color("#a8c08e")
		pavement_color = Color("#bfaf95")
		if board.tour.feature in ["shibuya","times","river","doubletram","monorail","railstation","smart","airport"]:
			pavement_color = Color("#a9b2b4")
			ground_color = Color("#939fa1")
		elif board.tour.feature in ["stacks","skerries","desert","safari","pass","cedars","tunnel","wildbridge","spiralrail"]:
			pavement_color = ground_color.lerp(Color("#908579"),0.55)
		return
	match board.level:
		0:
			ground_color = Color("#91bd73")
			pavement_color = Color("#d9cbaa")
		1:
			ground_color = Color("#80bc81")
			pavement_color = Color("#d9d9cb")
			tree_colors = [Color("#458e68"), Color("#65ad79"), Color("#82be80")]
		2:
			ground_color = Color("#c4b77d")
			pavement_color = Color("#d9c5aa")
			tree_colors = [Color("#bd7849"), Color("#e2aa51"), Color("#d58c49")]
		3:
			ground_color = Color("#a7b5b4")
			pavement_color = Color("#d0d5d3")
			tree_colors = [Color("#508e73"), Color("#75b58b"), Color("#8cc69a")]
		4:
			ground_color = Color("#b7c6a1")
			pavement_color = Color("#d3c7aa")
			tree_colors = [Color("#477c72"), Color("#77a68a"), Color("#8ebda0")]
		5:
			ground_color = Color("#b3a48b")
			pavement_color = Color("#b5aca0")
			tree_colors = [Color("#78865f"), Color("#9a9e72"), Color("#b5b18a")]
		6:
			ground_color = Color("#9fb77c")
			pavement_color = Color("#d5c9ad")
			tree_colors = [Color("#416c5a"), Color("#638c63"), Color("#91ae72")]
		7:
			ground_color = Color("#98c4ac")
			pavement_color = Color("#e1d3b4")
			tree_colors = [Color("#357966"), Color("#6aa889"), Color("#9abb83")]
		8:
			ground_color = Color("#ccb89b")
			pavement_color = Color("#d7bd9e")
			tree_colors = [Color("#7c9361"), Color("#9cab72"), Color("#aec087")]
		9:
			ground_color = Color("#83b98c")
			pavement_color = Color("#ddd5ad")
			tree_colors = [Color("#4c8662"), Color("#76ac70"), Color("#9ac582")]
		Traffic.SKYWAY, Traffic.HIGHWAY, Traffic.EXPRESS, Traffic.SPIRAL:
			ground_color = Color("#9eb1b4")
			pavement_color = Color("#d2d2c5")
		Traffic.GARAGE, Traffic.INCIDENT:
			ground_color = Color("#b7b6a3")
			pavement_color = Color("#d6c9b6")
		Traffic.RETURN_ROAD, Traffic.TRAM:
			ground_color = Color("#98ba91")
			pavement_color = Color("#d9d6ba")
		10:
			ground_color = Color("#b9cabc")
			pavement_color = Color("#dbd5bb")
			tree_colors = [Color("#4a8575"), Color("#75ac8a"), Color("#9fc29f")]

func _land_rect(position: Vector3, extent: Vector2) -> void:
	box(self, position + Vector3(0, -0.24, 0), Vector3(extent.x, 0.44, extent.y), ground_color)

func _has_river() -> bool:
	return board.level == 1 or board.gate_kind == Traffic.DRAWBRIDGE or (not board.tour.is_empty() and (board.tour.feature in ["river", "towerbridge", "skerries"] or board.tour.get("plan","") == "lift"))

func _river_half() -> float:
	return 2.6 if not board.tour.is_empty() and board.tour.feature == "skerries" else (1.82 if not board.tour.is_empty() and board.tour.feature in ["river", "towerbridge"] else RIVER_HALF)

func _river_center() -> float:
	if not board.tour.is_empty() and board.tour.water != null:
		return float(board.tour.water)
	return board.centers[board.gate_crossings[0]].z if board.gate_kind == Traffic.DRAWBRIDGE else 0.0

func _terrain_height(at: Vector3) -> float:
	return TERRACE_HEIGHT if board.level == 6 and at.z < TERRACE_EDGE else 0.0

# The curved hotel breakwater at Palm Jumeirah is also buildable land.
const PALM_MARINA := Rect2(-12.0, 14.8, 7.6, 5.4)
const PALM_BREAKWATER := Rect2(3.7, -17.2, 9.4, 6.6)

func _build_landscape() -> void:
	if span_bridge:
		span_bridge.landscape()
		return
	var extent := WORLD_EXTENT if board.tour.is_empty() else 52.0
	var size := extent * 2.0
	if not board.tour.is_empty() and board.tour.feature=="palm":
		box(self,Vector3(0,-0.45,0),Vector3(size,0.18,size),Color("#6ab3c5")).set_meta("weather_surface",TownConditions.Surface.WATER)
		_land_rect(Vector3.ZERO,Vector2(7.9,size))
		var marina := PALM_MARINA.get_center()
		var base := _cylinder(self,Vector3(marina.x,-0.18,marina.y),1.0,0.36,Color("#e9ca95"),32)
		base.scale = Vector3(4.71,1,3.42)
		box(self, Vector3(marina.x,-0.1,14.45),Vector3(0.77,0.26,2.6),Color("#e2c59b"))
		var island := PALM_BREAKWATER.get_center()
		var sand := _cylinder(self, Vector3(island.x,-0.19,island.y), 1.0, 0.38, Color("#e9ca95"), 32)
		sand.scale = Vector3(6.1,1,4.3)
		for i in range(7):
			var angle := -1.2 + i*0.39
			var at := Vector3(island.x+sin(angle)*7.1, -0.24, island.y-cos(angle)*5.5)
			box(self,at,Vector3(3.15,0.29,0.51),Color("#c1b497")).rotation.y = -angle
		for center in board.centers:
			_land_rect(Vector3(0,0,center.z),Vector2(size,5.4))
			for side in [-1,1]:
				box(self,Vector3(0,-0.025,center.z+side*2.61),Vector3(size,0.08,0.18),Color("#e0c597"))
		return
	if not _has_river():
		if not board.tour.is_empty() and board.tour.water != null:
			var coast := float(board.tour.water)
			_land_rect(Vector3(0, 0, (extent + coast) * 0.5), Vector2(size, extent - coast))
			box(self, Vector3(0, -0.35, (coast - extent) * 0.5), Vector3(size, 0.2, coast + extent), Color("#63b1c3")).set_meta("weather_surface", TownConditions.Surface.WATER)
			if board.tour.get("plan","")=="quay":
				var cap := pavement_color.lightened(0.17)
				box(self,Vector3(0,0.012,coast+0.9),Vector3(size,0.025,1.8),cap)
				box(self,Vector3(0,-0.09,coast),Vector3(size,0.33,0.32),cap.darkened(0.29))
			else:
				box(self, Vector3(0, 0.012, coast + 0.9), Vector3(size, 0.025, 1.8), Color("#ead0a0"))
		else:
			_land_rect(Vector3.ZERO, Vector2(size, size))
		if board.level == 6:
			var depth := extent + TERRACE_EDGE
			var middle := (TERRACE_EDGE - extent) / 2.0
			box(self, Vector3(0, TERRACE_HEIGHT / 2.0 - 0.03, middle), Vector3(size, TERRACE_HEIGHT, depth), Color("#a7a38b"))
			box(self, Vector3(0, TERRACE_HEIGHT - 0.025, middle), Vector3(size, 0.05, depth), ground_color.lightened(0.07))
			# Retaining walls and a pale top cap emphasize the raised terrace.
			for side in [-1, 1]:
				var width := extent - 1.30
				var x: float = side * (1.30 + width / 2.0)
				for y in [0.26, 0.63]:
					box(self, Vector3(x, y, TERRACE_EDGE + 0.025), Vector3(width, 0.06, 0.07), Color("#888e7e"))
				box(self, Vector3(x, TERRACE_HEIGHT + 0.04, TERRACE_EDGE - 0.06), Vector3(width, 0.09, 0.20), CURB)
		return
	var river_z := _river_center()
	# The water sits below the road, with visibly continuous banks.
	for side in [-1, 1]:
		var bank_depth: float = extent - _river_half() - side * river_z
		_land_rect(Vector3(0, 0, river_z + side * (_river_half() + bank_depth / 2.0)), Vector2(size, bank_depth))
		box(self, Vector3(0, -0.26, river_z + side * (_river_half() - 0.13)), Vector3(size, 0.36, 0.26), Color("#b6bc91"))
		box(self, Vector3(0, -0.42, river_z + side * (_river_half() - 0.31)), Vector3(size, 0.18, 0.37), Color("#82c2bb"))
	box(self, Vector3(0, -0.52, river_z), Vector3(size, 0.14, _river_half() * 2.0), Color("#62b0c3"))
	var random := RandomNumberGenerator.new()
	random.seed = 4421
	for i in range(58):
		var x := random.randf_range(-WORLD_EXTENT + 1, WORLD_EXTENT - 1)
		var z := river_z + random.randf_range(-0.82, 0.82)
		if absf(x) > 1.4 and _visible_scenery(Vector3(x, 0, z)):
			box(self, Vector3(x, -0.438, z), Vector3(random.randf_range(0.25, 1.1), 0.018, 0.07), Color("#a9dbe0") if i % 3 == 0 else Color("#72becd"))
	for side in [-1, 1]:
		for x in range(-15, 16, 2):
			if absf(x) > 2:
				var position := Vector3(x + random.randf_range(-0.45, 0.45), -0.06, river_z + side * 1.35)
				if _visible_scenery(position):
					_reeds(position)

func _road_limits(lane: int) -> Vector2:
	var limits := _base_road_limits(lane)
	if not board.tour.is_empty():
		limits.x = minf(limits.x, board.entry_for(lane) - 2.0)
		if not board.is_feeder(lane):
			limits.y = maxf(limits.y, board.exit_for(lane) + 4.0)
	return limits

func _base_road_limits(lane: int) -> Vector2:
	var road := board.roads[lane]
	var direction: Vector3 = Traffic.DIRECTIONS[road.direction]
	if road.route != null:
		var first := road.route.get_point_position(0)
		var finish := road.turn_exit if road.turn != null else road.route.get_point_position(road.route.point_count - 1)
		var end_progress := road.turn_end if road.turn != null else road.route_end
		var head := road.route_head
		var tail := road.turn_heading if road.turn != null else road.route_tail
		var limits := Vector2(road.route_start - WORLD_EXTENT - first.dot(head), end_progress + WORLD_EXTENT - finish.dot(tail))
		if board.is_feeder(lane):
			limits.y = road.clearances.back()
		if board.is_receiver(lane):
			limits.x = board.receiver_start(lane)
		return limits
	var projected_origin := road.origin.dot(direction)
	var limits := Vector2(-WORLD_EXTENT - projected_origin, WORLD_EXTENT - projected_origin)
	if board.is_feeder(lane):
		limits.y = road.clearances.back()
	if board.is_receiver(lane):
		limits.x = board.receiver_start(lane)
	return limits

func _uses_roundabout(lane: int) -> bool:
	return board.roads[lane].turn != null

func _roundabout_progress(lane: int) -> float:
	var road := board.roads[lane]
	return (board.centers[road.crossings.back()] - road.origin).dot(Traffic.DIRECTIONS[road.direction])

func _street_spans(lane: int, limits: Vector2) -> Array[Vector2]:
	var road := board.roads[lane]
	if road.turn == null:
		return [limits]
	# Extend both full-width mouths under the circular mesh, including its
	# polygonal rim. The stop line sits farther out on the larger rings.
	var inset := (Traffic.ROUNDABOUT_EDGE - ROUNDABOUT_RADIUS) * road.circle_scale + 0.34
	return [Vector2(limits.x, road.turn_start + inset), Vector2(road.turn_end - inset, limits.y)]

func _street_position(lane: int, progress: float) -> Vector3:
	var road := board.roads[lane]
	# Inside the rim the car bends, but the pavement continues straight
	# under the disc. Beyond the rim use the vehicle's actual arc length.
	if road.turn != null and progress >= road.turn_start and progress <= road.turn_end:
		var edge := road.turn_start if progress < (road.turn_start + road.turn_end) * 0.5 else road.turn_end
		return board.world(lane, edge) + road.turn_heading * (progress - edge)
	return board.world(lane, progress)

func _street_normal(lane: int, progress: float) -> Vector3:
	var tangent := _street_position(lane, progress + 0.03) - _street_position(lane, progress - 0.03)
	return tangent.cross(Vector3.UP).normalized()

# Signed distance across the asphalt. Taper it to zero through junctions
# so overlapping roads never paint a gutter across someone else's path.
func _shoulder_fade(lane: int, progress: float) -> float:
	var fade := 1.0
	for i in board.segment_count(lane):
		var gap := maxf(board.stop_for(lane,i)-progress,progress-board.clearance_for(lane,i))
		fade = minf(fade,smoothstep(0.0,0.46,gap))
	return fade

func _street_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, sides: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	surface.set_normal(normal)
	surface.set_uv(Vector2(0,sides.x))
	surface.add_vertex(a)
	surface.set_uv(Vector2(0,sides.y))
	surface.add_vertex(b)
	surface.set_uv(Vector2(0,sides.z))
	surface.add_vertex(c)

## Smooth swept road strips follow the same centerline as the vehicles.
func _road_ribbon(lane: int, start: float, finish: float, half_width: float, offset: float, height: float, color: Color) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := maxi(1, ceili((finish - start) / 0.22))
	var previous_left := Vector3.ZERO
	var previous_right := Vector3.ZERO
	var gutter := color == ROAD and not board.tour.is_empty()
	var previous_fade := 0.0
	for i in range(count + 1):
		var progress := lerpf(start, finish, float(i) / count)
		var center := _street_position(lane, progress) + Vector3.UP * height
		var normal := _street_normal(lane, progress)
		var left := center + normal * (offset - half_width)
		var right := center + normal * (offset + half_width)
		if gutter:
			var fade := _shoulder_fade(lane,progress)
			if i > 0:
				_street_triangle(surface,previous_left,left,right,Vector3(-previous_fade,-fade,fade))
				_street_triangle(surface,previous_left,right,previous_right,Vector3(-previous_fade,fade,previous_fade))
			previous_fade = fade
		elif i > 0:
			_triangle(surface, previous_left, left, right)
			_triangle(surface, previous_left, right, previous_right)
		previous_left = left
		previous_right = right
	var ribbon := _mesh(self, Vector3.ZERO, surface.commit(), _material(color))
	if gutter:
		ribbon.set_meta("lane_sides",true)

func _bend_support(lane: int) -> void:
	var road := board.roads[lane]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1, 1]:
		var previous := Vector3.ZERO
		for i in range(37):
			var progress := lerpf(road.bend_start, road.bend_end, i / 36.0)
			var point: Vector3 = board.world(lane, progress) + board.heading_at(lane, progress).cross(Vector3.UP).normalized() * 1.065 * side + Vector3.UP * 0.045
			if i > 0:
				var bottom := Vector3(point.x, 0, point.z)
				var previous_bottom := Vector3(previous.x, 0, previous.z)
				if side == 1:
					_triangle(surface, previous, point, bottom)
					_triangle(surface, previous, bottom, previous_bottom)
				else:
					_triangle(surface, previous, bottom, point)
					_triangle(surface, previous, previous_bottom, bottom)
			previous = point
	_mesh(self, Vector3.ZERO, surface.commit(), _material(Color("#a6a18b")))

func _road_surface(lane: int, start: float, finish: float, horizontal: bool) -> void:
	var road := board.roads[lane]
	if road.bend != null and start < road.bend_end:
		var bend_finish := minf(finish, road.bend_end)
		_road_ribbon(lane, start, bend_finish, 1.065, 0.0, 0.05, pavement_color)
		_road_ribbon(lane, start, bend_finish, 0.78, 0.0, 0.08, ROAD)
		start = bend_finish
	if finish <= start:
		return
	var length := finish - start
	var middle := board.linear_world(lane, (start + finish) / 2.0)
	var pavement := Vector3(length, 0.10, 2.13) if horizontal else Vector3(2.13, 0.10, length)
	var asphalt := Vector3(length, 0.06, 1.56) if horizontal else Vector3(1.56, 0.06, length)
	box(self, middle, pavement, pavement_color)
	box(self, middle + Vector3(0, 0.05, 0), asphalt, ROAD)

func _mark_stops(lane: int) -> void:
	var road := board.roads[lane]
	for segment in range(board.segment_count(lane)):
		var stop := board.stop_for(lane, segment)
		var heading := board.heading_at(lane, stop) if road.route != null else Traffic.DIRECTIONS[road.direction] as Vector3
		var stripe := box(self, board.world(lane, stop) + Vector3(0, 0.09, 0), Vector3(1.25, 0.014, 0.075), PAINT)
		stripe.rotation.y = atan2(-heading.x, -heading.z)
		stripe.rotation.x = asin(heading.y)
		if board.level >= 2 and not board.is_circle(road.crossings[segment]) and road.crossings[segment] not in board.gate_crossings:
			var progress := board.clearance_for(lane, segment) + (0.28 if road.route != null else 0.26)
			var tangent := board.heading_at(lane, progress)
			var normal := tangent.cross(Vector3.UP).normalized()
			for index in range(4):
				var mark := board.world(lane, progress) + normal * (-0.48 + index * 0.32) + Vector3(0, 0.091, 0)
				var zebra := box(self, mark, Vector3(0.14, 0.012, 0.35), PAINT)
				zebra.rotation.y = atan2(-tangent.x, -tangent.z)
				zebra.rotation.x = asin(tangent.y)

func _build_shaped_street(lane: int) -> void:
	var road := board.roads[lane]
	var limits := _road_limits(lane)
	for span in _street_spans(lane, limits):
		_road_ribbon(lane, span.x, span.y, 1.065, 0.0, 0.05, pavement_color)
		_road_ribbon(lane, span.x, span.y, 0.78, 0.0, 0.08, ROAD)
	for side in [-1, 1]:
		var cursor := limits.x
		if board.level == Traffic.EXPRESS and lane == Traffic.FORK_EXIT:
			cursor += 4.2
		for segment in range(board.segment_count(lane)):
			var stop := board.stop_for(lane, segment)
			var clearance := board.clearance_for(lane, segment)
			var margin := 0.35 if road.crossings[segment] not in board.gate_crossings else 0.0
			if board.is_circle(road.crossings[segment]):
				margin = 0.0
			if cursor < stop - margin:
				_road_ribbon(lane, cursor, stop - margin, 0.065, side * 0.96, 0.09, CURB)
			cursor = clearance + margin
		if cursor < limits.y:
			_road_ribbon(lane, cursor, limits.y, 0.065, side * 0.96, 0.09, CURB)
	_mark_stops(lane)

func _build_overpass() -> void:
	var road := board.roads[0]
	# An elevated deck follows the sampled road, including its descent.
	var start := _road_limits(0).x
	var end := road.clearances[1]
	_deck_fascia(0, start, end)
	for side in [-1, 1]:
		_road_ribbon(0, start, end, 0.07, side * 0.98, 0.21, Color("#d4caa9"))
	for progress in range(-26, ceili(end), 4):
		var at := board.world(0, float(progress))
		# Leave the entire lower roadway and its shoulders open.
		if at.y > 0.7 and absf(at.z) > 2.0 and absf(at.z + 8.5) > 2.0:
			support_bounds.append(Rect2(Vector2(at.x - 0.38, at.z - 0.4), Vector2(0.76, 0.8)))
			box(self, Vector3(at.x, (at.y - 0.23) / 2.0, at.z), Vector3(0.58, at.y - 0.23, 0.65), Color("#a3acaa"))
			box(self, Vector3(at.x, 0.055, at.z), Vector3(0.76, 0.11, 0.80), Color("#b8b5a5"))
			_shadow(self, Vector3(at.x, 0.041, at.z), Vector2(2.4, 1.6))

func _deck_fascia(lane: int, start: float, end: float) -> void:
	_road_ribbon(lane, start, end, 1.02, 0.0, -0.23, Color("#8e9b9f"))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1, 1]:
		var previous := Vector3.ZERO
		var count := ceili((end - start) / 0.4)
		for i in range(count + 1):
			var progress := lerpf(start, end, float(i) / count)
			var point: Vector3 = _street_position(lane, progress) + _street_normal(lane, progress) * side * 1.02
			if i > 0:
				var below := Vector3.UP * 0.28
				if side == 1:
					_triangle(surface, previous, point, point - below)
					_triangle(surface, previous, point - below, previous - below)
				else:
					_triangle(surface, previous, point - below, point)
					_triangle(surface, previous, previous - below, point - below)
			previous = point
	_mesh(self, Vector3.ZERO, surface.commit(), _material(Color("#91b2b8") if board.level == Traffic.SPIRAL else Color("#99a5a8")))

func _braid_viaduct() -> void:
	for lane in [0,2,3]:
		var limits := _road_limits(lane)
		var end := limits.y if lane == 0 else board.stop_for(lane,1)
		_deck_fascia(lane,limits.x,end)
		for side in [-1,1]:
			var cursor := limits.x
			for i in board.segment_count(lane):
				var stop := board.stop_for(lane,i)
				_road_ribbon(lane,cursor,stop-0.20,0.065,side*0.98,0.21,Color("#f4c65a"))
				cursor = board.clearance_for(lane,i)+0.20
			if cursor < end:
				_road_ribbon(lane,cursor,end,0.065,side*0.98,0.21,Color("#f4c65a"))
		# Keep the central underpass and both of its sightlines clear.
		var distance := limits.x
		while distance < end:
			var at := board.world(lane,distance)
			if at.y > 0.7 and (lane != 0 or absf(at.z)>2.5) and _visible_scenery(at):
				support_bounds.append(Rect2(Vector2(at.x,at.z)-Vector2.ONE*0.44,Vector2.ONE*0.88))
				box(self,Vector3(at.x,(at.y-0.25)*0.5,at.z),Vector3(0.52,at.y-0.25,0.52),Color("#77939a"))
				box(self,Vector3(at.x,0.08,at.z),Vector3(0.86,0.16,0.86),Color("#ebe0c3"))
			distance += 4.2

func _build_raised_decks(lanes: Array[int], ramps: Dictionary) -> void:
	# The ascending road remains one continuous ribbon from the lower
	# intersections to the upper pair. Separate elevated cross streets
	# extend past the viewport just as the streets at ground level do.
	for lane in lanes:
		var road := board.roads[lane]
		var limits := _road_limits(lane)
		var start := limits.x
		if ramps.has(lane):
			start = road.clearances[ramps[lane]]
			while board.world(lane, start).y < 0.35:
				start += 0.15
		_deck_fascia(lane, start, limits.y)
		for side in [-1, 1]:
			var cursor := start
			for segment in range(board.segment_count(lane)):
				var crossing := road.crossings[segment]
				if board.centers[crossing].y < 1.0:
					continue
				var stop := board.stop_for(lane, segment)
				if cursor < stop - 0.2:
					_road_ribbon(lane, cursor, stop - 0.2, 0.07, side * 0.98, 0.25, Color("#d7cbc1"))
				cursor = board.clearance_for(lane, segment) + 0.2
			if cursor < limits.y:
				_road_ribbon(lane, cursor, limits.y, 0.07, side * 0.98, 0.25, Color("#d7cbc1"))
		var progress := start + 0.9
		while progress < limits.y:
			var at := board.world(lane, progress)
			if at.y > 0.65 and _visible_scenery(at):
				var normal := board.heading_at(lane, progress).cross(Vector3.UP).normalized()
				# Paired piers straddle the lower road. Avoid support columns
				# beside ground-level stop lines and through the rising curve.
				for side in [-1, 1]:
					var foot: Vector3 = at + normal * side * 1.5
					if absf(foot.z - board.centers[0].z) > 1.40 and absf(foot.z - board.centers[1].z) > 1.40 and absf(foot.x - board.centers[0].x) > 1.40:
						support_bounds.append(Rect2(Vector2(foot.x - 0.30, foot.z - 0.30), Vector2(0.60, 0.60)))
						box(self, Vector3(foot.x, (at.y - 0.28) / 2.0, foot.z), Vector3(0.34, at.y - 0.28, 0.34), Color("#9ba8ab"))
						box(self, Vector3(foot.x, 0.057, foot.z), Vector3(0.60, 0.114, 0.60), Color("#b9b6a5"))
						var beam := box(self, at + normal * side * 0.8 - Vector3.UP * 0.32, Vector3(1.6, 0.17, 0.42), Color("#9ba8ab"))
						beam.rotation.y = atan2(-normal.z, normal.x)
				_shadow(self, Vector3(at.x, 0.042, at.z), Vector2(2.6, 1.5))
			progress += 4.0


func _build_garage() -> void:
	var mouth := board.world(Traffic.GARAGE_LANE, -7.3)
	var center := mouth - Vector3(1.9, 0, 0)
	landmark_bounds["garage"] = Rect2(Vector2(center.x - 2.0, center.z - 2.4), Vector2(4.0, 4.8))
	var concrete := Color("#b6c4c6")
	box(self, center + Vector3(0, 1.65, 0), Vector3(4.0, 0.28, 4.8), concrete)
	box(self, center + Vector3(0, 2.53, 0), Vector3(4.0, 0.22, 4.8), concrete)
	for x in [-1.78, 0.0, 1.78]:
		for side in [-1, 1]:
			box(self, center + Vector3(x, 2.08, side * 2.20), Vector3(0.22, 0.83, 0.24), concrete)
	for side in [-1, 1]:
		box(self, center + Vector3(0, 0.95, side * 2.39), Vector3(3.6, 0.36, 0.025), Color("#77909a"))

	for side in [-1, 1]:
		box(self, center + Vector3(0, 0.82, side * 1.79), Vector3(4.0, 1.64, 1.15), concrete)
		box(self, center + Vector3(0, 2.02, side * 2.31), Vector3(4.0, 0.47, 0.16), Color("#6e8a96"))
	for index in range(4):
		box(self, center + Vector3(-1.5 + index, 2.65, 1.0), Vector3(0.055, 0.02, 1.05), PAINT)
	_roof_sign(self, center + Vector3(0, 2.76, 0), "P", Color("#468da3"), 0.022)
	box(self, mouth + Vector3(0, 1.47, 0), Vector3(0.18, 0.20, 1.65), Color("#e5b55f"))
	for side in [-1, 1]:
		box(self, center + Vector3(0, 2.64, side * 2.32), Vector3(3.96, 0.12, 0.13), Color("#7d9b9c"))
		for x in [-1.64, -0.82, 0.0, 0.82, 1.64]:
			box(self, center + Vector3(x, 2.09, side * 2.40), Vector3(0.10, 0.63, 0.08), Color("#a2b5b3"))
	for side in [-1, 1]:
		box(self, mouth + Vector3(-0.05, 0.84, side * 1.06), Vector3(0.12, 1.64, 0.15), Color("#e0b77e"))

func _build_streets() -> void:
	if not board.tour.is_empty():
		_build_tour_streets()
		return
	if board.multi_lane():
		_build_divided_streets()
		return
	var shaped := false
	for lane in range(board.lane_count()):
		var road := board.roads[lane]
		if road.route != null:
			shaped = true
			_build_shaped_street(lane)
			continue
		var direction: Vector3 = Traffic.DIRECTIONS[road.direction]
		var normal := direction.cross(Vector3.UP)
		var limits := _road_limits(lane)
		var horizontal := absf(direction.x) > 0.5
		var holes: Array[Vector2] = []
		for segment in range(road.crossings.size()):
			if board.is_circle(road.crossings[segment]):
				continue
			var stop := board.stop_for(lane, segment)
			var finish := board.clearance_for(lane, segment)
			var center_progress := (stop + finish) / 2.0
			var half := 1.12 if road.crossings[segment] not in board.gate_crossings else (finish - stop) / 2.0
			holes.append(Vector2(center_progress - half, center_progress + half))
		if _uses_roundabout(lane):
			var center := _roundabout_progress(lane)
			_road_surface(lane, limits.x, center - ROUNDABOUT_RADIUS + 0.28, horizontal)
			_road_surface(lane, center + ROUNDABOUT_RADIUS - 0.28, limits.y, horizontal)
			holes.append(Vector2(center - ROUNDABOUT_RADIUS - 0.16, center + ROUNDABOUT_RADIUS + 0.16))
		elif board.gate_kind == Traffic.DRAWBRIDGE and board.gate_crossings[0] in road.crossings:
			var center_progress := (board.centers[board.gate_crossings[0]] - road.origin).dot(direction)
			_road_surface(lane, limits.x, center_progress - Traffic.BRIDGE_HALF, horizontal)
			_road_surface(lane, center_progress + Traffic.BRIDGE_HALF, limits.y, horizontal)
		else:
			_road_surface(lane, limits.x, limits.y, horizontal)
		if board.level == 6 and road.bend != null:
			_bend_support(lane)
		# The rendered road continues well beyond the camera; only the marked
		# approach segments participate in the gameplay simulation.
		for side in [-1, 1]:
			var cursor := limits.x
			if board.level == Traffic.EXPRESS and lane == Traffic.FORK_THROUGH and side == 1:
				cursor += 4.2
			for hole in holes:
				if cursor < hole.x:
					_road_curb(lane, cursor, hole.x, normal * side * 0.96, horizontal)
				cursor = maxf(cursor, hole.y)
			if cursor < limits.y:
				_road_curb(lane, cursor, limits.y, normal * side * 0.96, horizontal)
		_mark_stops(lane)
	for crossing in range(board.crossing_count()):
		if board.is_circle(crossing) or crossing in board.gate_crossings or board.automatic_crossing(crossing):
			continue
		var center := board.centers[crossing]
		# Swept streets already overlap on their real angled footprint.
		if not shaped:
			box(self, center + Vector3(0, 0.058, 0), Vector3(1.68, 0.064, 1.68), ROAD)
		var corners := board.crossing_corners(crossing, 1.09) if shaped else PackedVector3Array([center + Vector3(-1.09, 0, -1.09), center + Vector3(-1.09, 0, 1.09), center + Vector3(1.09, 0, -1.09), center + Vector3(1.09, 0, 1.09)])
		for corner_position in corners:
			if shaped and not _clear_of_roads(corner_position, 0.88):
				continue
			var corner := corner_position + Vector3(0, 0.18, 0)
			rounded(self, corner, Vector3(0.14, 0.32, 0.14), Color("#536f6d"), 0.035)
			box(self, corner + Vector3(0, 0.09, 0), Vector3(0.15, 0.08, 0.15), PAINT)

# One surface per physical street, with paint and curbs outside its lanes.
func _build_divided_streets() -> void:
	var extent := WORLD_EXTENT
	var main_half := Traffic.LANE_OFFSET + Traffic.LANE_HALF
	var full := extent * 2.0
	box(self, Vector3(0, 0.0, 0), Vector3(full, 0.10, 2 * (main_half + 0.32)), pavement_color)
	var stem_x := board.centers[0].x
	var stem_length := full if board.level == Traffic.MAPLE else extent
	var stem_z := 0.0 if board.level == Traffic.MAPLE else extent / 2.0
	box(self, Vector3(stem_x, 0.0, stem_z), Vector3(2 * (main_half + 0.32), 0.10, stem_length), pavement_color)
	box(self, Vector3(0, 0.05, 0), Vector3(full, 0.06, main_half * 2), ROAD)
	box(self, Vector3(stem_x, 0.05, stem_z), Vector3(main_half * 2, 0.06, stem_length), ROAD)
	if board.level == Traffic.STATION:
		var east := board.centers[1].x
		box(self, Vector3(east, 0.0, 0), Vector3(2.13, 0.10, full), pavement_color)
		box(self, Vector3(east, 0.05, 0), Vector3(1.56, 0.06, full), ROAD)
		# Recover the main road's continuous asphalt where the side road meets it.
	box(self, Vector3(0, 0.051, 0), Vector3(full, 0.06, main_half * 2), ROAD)
	var yellow := Color("#e7be65")
	var cursor := -extent
	for center in board.centers:
		_street_stripe(Vector3(cursor, 0, 0), Vector3(center.x - main_half, 0, 0), yellow, 0.055)
		cursor = center.x + main_half
	_street_stripe(Vector3(cursor, 0, 0), Vector3(extent, 0, 0), yellow, 0.055)
	_street_stripe(Vector3(stem_x, 0, main_half), Vector3(stem_x, 0, extent), yellow if board.level == Traffic.MAPLE else PAINT, 0.055)
	if board.level == Traffic.MAPLE:
		_street_stripe(Vector3(0, 0, -extent), Vector3(0, 0, -main_half), yellow, 0.055)
	for lane in range(board.lane_count()):
		var road := board.roads[lane]
		for segment in range(board.segment_count(lane)):
			var stop := board.stop_for(lane, segment)
			var heading := board.heading_at(lane, stop - 0.08)
			var at := board.world(lane, stop)
			var normal := heading.cross(Vector3.UP)
			_street_stripe(at - normal * 0.55, at + normal * 0.55, PAINT, 0.09)
			if road.receiver >= 0:
				var turn: Vector3 = road.route_tail
				var sign_at := board.world(lane, stop - 1.45) + turn * 1.22
				box(self, sign_at + Vector3(0, 0.16, 0), Vector3(0.63, 0.24, 0.63), Color("#47696b"))
				_paint_arrow(sign_at + Vector3(0, 0.287, 0), turn, 0.72)

func _street_stripe(from: Vector3, to: Vector3, color: Color, width: float) -> void:
	if from.distance_to(to) < 0.01:
		return
	var strip := box(self, (from + to) / 2 + Vector3(0, 0.093, 0), Vector3(width, 0.012, from.distance_to(to)), color)
	var heading := (to - from).normalized()
	strip.rotation.y = atan2(-heading.x, -heading.z)


func _paint_arrow(at: Vector3, direction: Vector3, scale_value: float = 1.0) -> void:
	var normal := direction.cross(Vector3.UP).normalized()
	var stem := box(self, at, Vector3(0.10, 0.013, 0.45) * scale_value, PAINT)
	stem.rotation.y = atan2(-direction.x, -direction.z)
	stem.rotation.x = asin(direction.y)
	for side in [-1, 1]:
		var tip := box(self, at + (direction * 0.17 + normal * side * 0.10) * scale_value, Vector3(0.085, 0.013, 0.30) * scale_value, PAINT)
		tip.rotation.y = stem.rotation.y + side * PI / 4.0
		tip.rotation.x = stem.rotation.x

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

func _build_gate_scenery() -> void:
	if board.gate_kind == 0:
		return
	var center := board.centers[board.gate_crossings[0]]
	if board.gate_kind == Traffic.DRAWBRIDGE:
		for side in [-1, 1]:
			box(self, center + Vector3(0, -0.24, side * 1.37), Vector3(2.20, 0.55, 0.35), Color("#a9b6ab"))
			for x in [-1, 1]:
				box(self, center + Vector3(x * 1.03, 0.24, side * 1.40), Vector3(0.26, 0.48, 0.26), Color("#e8ce99"))
	else:
		var width := WORLD_EXTENT * 2.0
		box(self, Vector3(0, 0.045, center.z), Vector3(width, 0.06, 1.48), Color("#a79d87"))
		for x in range(-70, 71):
			var position := Vector3(x * 0.44, 0.083, center.z)
			if _visible_scenery(position):
				box(self, position, Vector3(0.16, 0.07, 1.43), Color("#796758"))
		for side in [-1, 1]:
			box(self, Vector3(0, 0.14, center.z + side * 0.49), Vector3(width, 0.055, 0.075), Color("#bfcbd1"))
	for crossing in board.gate_crossings:
		var at := board.centers[crossing]
		var half := Traffic.BRIDGE_STOP_HALF if board.gate_kind == Traffic.DRAWBRIDGE else Traffic.RAIL_STOP_HALF
		for side in [-1, 1]:
			box(self, at + Vector3(side * 1.05, 0.24, half + 0.14), Vector3(0.22, 0.48, 0.22), Color("#607473"))
			box(self, at + Vector3(side * 1.05, 0.56, half + 0.14), Vector3(0.30, 0.28, 0.24), Color("#343e45"))
			box(self, at + Vector3(side * 1.05, 0.58, half + 0.27), Vector3(0.15, 0.15, 0.045), Color("#ecb46b"))

func _batch_moving_part(root: Node3D) -> void:
	var parts: Array[MeshInstance3D] = []
	for part in root.find_children("*", "MeshInstance3D", true, false):
		parts.append(part)
	_colored_batch(root, parts)

func _toll_plaza() -> void:
	for lane in 2:
		var segment := board.roads[lane].crossings.find(Traffic.MERGE_CROSSING)
		var stop := board.stop_for(lane,segment)
		var booth := Node3D.new()
		add_child(booth)
		booth.position = board.world(lane,stop+0.10)
		var tangent := board.heading_at(lane,stop)
		booth.rotation.y = atan2(-tangent.x,-tangent.z)
		var side := 1.0 if lane == 0 else -1.0
		box(booth,Vector3(side*0.85,0.48,0),Vector3(0.42,0.92,0.62),Color("#185165"))
		box(booth,Vector3(side*0.85,0.68,0),Vector3(0.45,0.25,0.65),Color("#addcd4"))
		box(booth,Vector3(side*0.85,1.0,0),Vector3(0.60,0.14,0.80),Color("#ffb64b"))
		var arm := Node3D.new()
		booth.add_child(arm)
		arm.position = Vector3(side*0.63,0.39,0.03)
		for i in 5:
			box(arm,Vector3(-side*(i+0.5)*0.24,0,0),Vector3(0.24,0.085,0.085),Color("#ee5f45") if i%2 else Color("#fffbed"))
		toll_arms.append(arm)

func _build_gate_visuals() -> void:
	if board.gate_kind == 0:
		return
	var center := board.centers[board.gate_crossings[0]]
	var half := Traffic.BRIDGE_STOP_HALF if board.gate_kind == Traffic.DRAWBRIDGE else Traffic.RAIL_STOP_HALF
	for crossing in board.gate_crossings:
		var arm := Node3D.new()
		add_child(arm)
		arm.position = board.centers[crossing] + Vector3(-1.02, 0.56, half + 0.14)
		for i in range(7):
			box(arm, Vector3(0.12 + i * 0.24, 0, 0), Vector3(0.24, 0.13, 0.12), Color("#ee7658") if i % 2 == 0 else PAINT)
		_batch_moving_part(arm)
		gate_arms.append(arm)
	passing_vehicle = Node3D.new()
	add_child(passing_vehicle)
	if board.gate_kind == Traffic.DRAWBRIDGE:
		for side in [-1, 1]:
			var leaf := Node3D.new()
			add_child(leaf)
			leaf.position = center + Vector3(0, 0.035, side * Traffic.BRIDGE_HALF)
			var deck_center := Vector3(0, 0, -side * Traffic.BRIDGE_HALF / 2.0)
			box(leaf, deck_center, Vector3(2.04, 0.16, Traffic.BRIDGE_HALF), Color("#91a8a4"))
			box(leaf, deck_center + Vector3(0, 0.065, 0), Vector3(1.56, 0.055, Traffic.BRIDGE_HALF), ROAD)
			for x in [-1, 1]:
				box(leaf, deck_center + Vector3(x * 0.90, 0.19, 0), Vector3(0.13, 0.28, Traffic.BRIDGE_HALF), Color("#e2b879"))
			for i in range(3):
				box(leaf, Vector3(0, 0.10, -side * (0.2 + 0.38 * i)), Vector3(0.12, 0.018, 0.21), PAINT)
			_batch_moving_part(leaf)
			bridge_leaves.append(leaf)
		# A compact harbor ferry passes through the raised leaves.
		rounded(passing_vehicle, Vector3(0, 0.06, 0), Vector3(2.20, 0.35, 0.84), Color("#236f83"), 0.12)
		rounded(passing_vehicle, Vector3(0, 0.26, 0), Vector3(1.78, 0.13, 0.73), Color("#f2d5a2"))
		rounded(passing_vehicle, Vector3(0.30, 0.49, 0), Vector3(0.83, 0.36, 0.53), Color("#fff1d5"))
		box(passing_vehicle, Vector3(0.30, 0.55, 0.28), Vector3(0.63, 0.16, 0.025), GLASS)
		box(passing_vehicle, Vector3(-0.48, 0.48, 0), Vector3(0.20, 0.55, 0.18), Color("#dc765b"))
	else:
		# A colorful engine and two carriages, kept as one moving mesh.
		for i in range(3):
			var x := -i * 1.86
			var body := Color("#247b83") if i == 0 else (Color("#e0a35b") if i == 1 else Color("#d17865"))
			rounded(passing_vehicle, Vector3(x, 0.31, 0), Vector3(1.72, 0.46, 0.78), body, 0.07)
			rounded(passing_vehicle, Vector3(x, 0.68, 0), Vector3(1.61, 0.43, 0.73), body.lightened(0.16))
			for z in [-1, 1]:
				for window in [-0.47, 0.0, 0.47]:
					box(passing_vehicle, Vector3(x + window, 0.72, z * 0.374), Vector3(0.33, 0.23, 0.025), GLASS.lightened(0.20))
				for wheel in [-0.59, 0.59]:
					var tire := _cylinder(passing_vehicle, Vector3(x + wheel, 0.14, z * 0.37), 0.16, 0.10, TIRES, 12)
					tire.rotation_degrees.x = 90
			box(passing_vehicle, Vector3(x, 0.19, 0), Vector3(1.83, 0.14, 0.62), TIRES)
		box(passing_vehicle, Vector3(0.87, 0.64, 0), Vector3(0.04, 0.24, 0.55), GLASS.lightened(0.2))
	_batch_moving_part(passing_vehicle)
	passing_vehicle.visible = false

## Roads are swept along the exact physical paths used by the model.
## Divided streets share asphalt at their centerline and have outside curbs.
func _build_tour_streets() -> void:
	for lane in range(board.lane_count()):
		var road: Traffic.Road = board.roads[lane]
		var limits := _road_limits(lane)
		var spans := _street_spans(lane, limits)
		for segment in range(road.crossings.size()):
			var closure := board.local_gate(road.crossings[segment])
			if closure != null and closure.kind == "bridge":
				var mid := road.junction_progress[segment]
				spans = [Vector2(limits.x, mid - _river_half()), Vector2(mid + _river_half(), limits.y)]
		for span in spans:
			var pavement_half := 0.85 if road.divided else 1.04
			var asphalt_half := 0.73 if road.divided else 0.78
			_road_ribbon(lane, span.x, span.y, pavement_half, 0, 0.045, pavement_color)
			_road_ribbon(lane, span.x, span.y, asphalt_half, 0, 0.08 + lane * 0.0003, ROAD)
			var raised_start := INF
			var p := span.x
			while p <= span.y + 0.001:
				var at := board.world(lane, p)
				if at.y >= 0.38 and is_inf(raised_start):
					raised_start = p
				if not is_inf(raised_start) and (at.y < 0.38 or p + 0.25 > span.y):
					if p - raised_start > 0.5:
						_deck_fascia(lane, raised_start, p)
						# Keep raised guardrails out of the circulating lane.
						var rail_start := raised_start
						var rail_end := p
						if road.turn != null:
							if span.x < road.turn_start:
								rail_end = minf(rail_end, road.turn_start)
							else:
								rail_start = maxf(rail_start, road.turn_end)
						if rail_end > rail_start:
							for side in [-1, 1]:
								_road_ribbon(lane, rail_start, rail_end, 0.065, side * 0.94, 0.19, Color("#a9b8b3"))
						var pier := raised_start + 2.5
						while pier < p - 1.0:
							var foot := board.world(lane, pier)
							if foot.y > 1.1 and _visible_scenery(foot):
								var safe := true
								for other in range(board.lane_count()):
									if other == lane:
										continue
									var other_limits := _road_limits(other)
									for sample in range(ceili((other_limits.y - other_limits.x) / 0.55) + 1):
										var position := board.world(other, other_limits.x + sample * 0.55)
										if position.y < foot.y - 0.6 and Vector2(position.x-foot.x, position.z-foot.z).length() < 1.25:
											safe = false
											break
								if safe:
									box(self, Vector3(foot.x, (foot.y - 0.22) * 0.5, foot.z), Vector3(0.40, foot.y - 0.22, 0.40), Color("#9ca9a5"))
									support_bounds.append(Rect2(Vector2(foot.x-0.24, foot.z-0.24), Vector2(0.48, 0.48)))
							pier += 4.8
					raised_start = INF
				p += 0.25
		if board.tour.get("special","") != "reverse" or lane not in [2,3]:
			_mark_stops(lane)
		if road.divided:
			var side := -1.0 if board.tour.left else 1.0
			for span in spans:
				var cursor := span.x
				for segment in range(road.crossings.size()):
					var stop := road.stops[segment]
					if stop > cursor and stop <= span.y:
						_road_ribbon(lane, cursor, stop, 0.025, -side * Traffic.LANE_OFFSET, 0.095, Color("#e6c57e"))
					cursor = maxf(cursor, road.clearances[segment])
				if cursor < span.y:
					_road_ribbon(lane, cursor, span.y, 0.025, -side * Traffic.LANE_OFFSET, 0.095, Color("#e6c57e"))
	if board.tour.feature == "tram":
		var z: float = board.centers[2].z
		for side in [-1,1]:
			box(self,Vector3(0,0.115,z+side*0.41),Vector3(68,0.03,0.040),Color("#9aa9aa"))
		for x in range(-30,31,4):
			if _clear_of_roads(Vector3(x,0,z-1.8),1.06):
				box(self,Vector3(x,1.06,z-1.8),Vector3(0.07,2.1,0.07),Color("#758b86"))
				box(self,Vector3(x,2.05,z-0.7),Vector3(0.045,0.045,2.2),Color("#758b86"))
	# A fixed rail crossing and diagonal pedestrian stripes establish the
	# obstacle's path before its moving pieces arrive.
	for gate in board.local_gates:
		var center := board.centers[gate.crossing]
		if gate.kind == "tram" and board.tour.feature == "streetcar":
			for side in [-1,1]:
				box(self,center+Vector3(2.75+side*0.32,0.109,2.0),Vector3(0.04,0.035,5.2),Color("#8d9e9f"))
		elif gate.kind in ["train", "tram"]:
			for side in [-1, 1]:
				box(self, center + Vector3(0, 0.115, side * 0.42), Vector3(68, 0.035, 0.045), Color("#8d9e9f"))
			for x in range(-33, 34):
				box(self, Vector3(x, 0.087, center.z), Vector3(0.095, 0.018, 1.05), Color("#81776b"))
		elif gate.kind == "plane":
			box(self, center + Vector3(0, 0.023, 0), Vector3(68, 0.04, 3.0), Color("#394d55"))
			for x in range(-30, 31, 3):
				box(self, center + Vector3(x, 0.104, 0), Vector3(1.4, 0.012, 0.10), PAINT)
		elif gate.kind == "herd":
			box(self, center + Vector3(0, 0.015, 0), Vector3(68, 0.025, 0.95), Color("#b7a27b"))

func _lift_width(crossing: int) -> float:
	for road in board.roads:
		if road.divided and crossing in road.crossings:
			return 2.0*(Traffic.LANE_OFFSET+0.85)
	return 1.65

func _build_tour_obstacles() -> void:
	for gate in board.local_gates:
		var center := board.centers[gate.crossing]
		var root := Scramble.new() if gate.kind == "walk" else Node3D.new()
		add_child(root)
		root.position = center
		tour_obstacles[gate.crossing] = root
		if root is Scramble:
			continue
		match gate.kind:
			"herd":
				for i in range(5):
					var x := (i % 4 - 1.5) * 0.42
					var z := (i / 4 - 1) * 0.45
					box(root, Vector3(x * 2, 0.37, z * 1.5), Vector3(0.7, 0.54, 0.38), Color("#888d85"))
					box(root, Vector3(x * 2 + 0.36, 0.39, z * 1.5), Vector3(0.28, 0.37, 0.37), Color("#a1a69b"))
					for leg in [-1, 1]:
						box(root, Vector3(x * 2 + leg * 0.22, 0.15, z * 1.5), Vector3(0.17, 0.3, 0.31), Color("#797e77"))
			"train", "tram":
				for i in range(3 if gate.kind == "train" else 1):
					var at := Vector3(float(i) * 1.45, 0, 0)
					rounded(root, at + Vector3(0, 0.48, 0), Vector3(1.37, 0.81, 0.86), Color("#c65d4b") if gate.kind == "train" else Color("#467f74"), 0.07)
					for side in [-1, 1]:
						for j in range(3):
							box(root, at + Vector3((j-1)*0.39, 0.63, side*0.439), Vector3(0.28, 0.27, 0.02), GLASS)
					if board.tour.feature == "doubletram":
						box(root,at+Vector3(0,1.13,0),Vector3(1.37,0.55,0.86),Color("#669484"))
						for side in [-1,1]:
							for j in range(3):
								box(root,at+Vector3((j-1)*0.39,1.19,side*0.439),Vector3(0.26,0.24,0.024),GLASS)
				if board.tour.feature == "streetcar":
					root.rotation.y = PI/2
			"plane":
				box(root, Vector3(0, 0.30, 0), Vector3(3.0, 0.45, 0.57), Color("#e9e8d8"))
				box(root, Vector3(0, 0.32, 0), Vector3(0.73, 0.12, 3.0), Color("#c6d8de"))
				box(root, Vector3(-1.28, 0.60, 0), Vector3(0.46, 0.61, 0.11), Color("#d26e58"))
				box(root, Vector3(1.04, 0.49, 0), Vector3(0.22, 0.11, 0.56), GLASS)
			"convert":
				if board.tour.get("special","") == "reverse":
					# A moving barrier machine makes the lane change visible.
					box(root,Vector3(0,0.44,0),Vector3(0.70,0.68,1.05),Color("#e8b759"))
					box(root,Vector3(0,0.8,0),Vector3(0.58,0.18,0.55),Color("#7b9394"))
				else:
					var lane: int = board.tour.conversion.retire[0]
					var road: Traffic.Road = board.roads[lane]
					for i in range(-24,25):
						var pos := board.world(lane,i*0.75)-center
						box(root,pos+Vector3.UP*0.115,Vector3(1.36,0.065,0.78),Color("#8eaf83") if board.tour.feature=="highpark" else Color("#5fadc1"))
						if i%5==0 and board.tour.feature=="highpark":
							box(root,pos+Vector3(0.43,0.29,0),Vector3(0.32,0.33,0.48),Color("#6d9970"))
						if i%4==0 and board.tour.feature=="highpark":
							box(root,pos+Vector3(-0.25,0.34,0),Vector3(0.17,0.44,0.17),Color("#d9a36c"))
			"bridge":
				if board.tour.feature=="CanalLocks":
					box(root,Vector3(0,-0.24,0),Vector3(2.61,0.36,0.82),Color("#2c5867"))
					box(root,Vector3(-0.91,0.28,0),Vector3(0.47,0.77,0.76),Color("#f0eee4"))
					box(root,Vector3(-0.91,0.51,0),Vector3(0.5,0.13,0.8),Color("#3d596a"))
					for i in 3:
						box(root,Vector3(i*0.57-0.29,0.12,0),Vector3(0.52,0.43,0.69),[Color("#e19842"),Color("#557d8e"),Color("#c55438")][i])
				else:
					box(root, Vector3(0,-0.30,0), Vector3(1.7,0.22,0.62), Color("#ebe9d0"))
					box(root, Vector3(0,0.70,0), Vector3(0.045,1.9,0.045), Color("#b8a583"))
					box(root, Vector3(0.33,0.82,0), Vector3(0.65,1.62,0.06), Color("#f9eed4"))
				var leaves: Array[Node3D] = []
				var width := _lift_width(gate.crossing)
				for side in [-1,1]:
					var pivot := Node3D.new()
					add_child(pivot)
					pivot.position = center + Vector3(0,0,side*_river_half())
					box(pivot, Vector3(0,0.06,-side*_river_half()/2.0), Vector3(width,0.13,_river_half()), ROAD)
					for edge in [-1,1]:
						var steel := Color("#658080")
						box(pivot, Vector3(edge*width/2,0.25,-side*_river_half()/2.0), Vector3(0.07,0.36,_river_half()), steel)
						for i in range(3):
							var at := Vector3(edge*width/2,0.38,-side*_river_half()*i/3.0)
							box(pivot,at,Vector3(0.11,0.64,0.12),steel)
						box(pivot,Vector3(edge*width/2,0.67,-side*_river_half()/2),Vector3(0.10,0.09,_river_half()),steel)
					_batch_moving_part(pivot)
					leaves.append(pivot)
				tour_leaves[gate.crossing] = leaves
			_:
				box(root, Vector3(0,0.42,0), Vector3(2.1,0.25,0.22), Color("#dd9b52"))
				for i in range(5):
					box(root, Vector3((i-2)*0.46,0.43,0.125), Vector3(0.23,0.19,0.04), Color("#f9e3a9"))
		_batch_moving_part(root)
		root.visible = false
		if board.tour.feature == "railmarket":
			var awnings: Array[Node3D] = []
			for side in [-1,1]:
				for x in [-3.8,-2.5,2.5,3.8]:
					var pivot:=Node3D.new()
					add_child(pivot)
					pivot.position=center+Vector3(x,1.0,side*1.15)
					box(pivot,Vector3(0,0,-side*0.46),Vector3(1.05,0.09,0.90),Color("#e5b97a") if side>0 else Color("#b87560"))
					_batch_moving_part(pivot)
					awnings.append(pivot)
			tour_awnings[gate.crossing] = awnings

func _sync_tour_obstacles(model: Traffic, reduced_motion: bool) -> void:
	for gate in model.local_gates:
		var root: Node3D = tour_obstacles[gate.crossing]
		if root is Scramble:
			root.sync(gate, model.tick, reduced_motion)
			continue
		var center := model.centers[gate.crossing]
		var progress := clampf(float(model.tick - gate.started) / maxi(1,gate.duration), 0, 1)
		root.visible = gate.state == Traffic.CLOSED
		if gate.kind == "convert":
			if model.tour.get("special","") == "reverse":
				root.visible = gate.state == Traffic.DRAINING
				root.position = center+Vector3(0,0,lerpf(0,-12,clampf(float(model.tick-gate.started)/240.0,0,1)))
			else:
				root.visible = gate.state == Traffic.CLOSED
		elif gate.kind == "bridge":
			var leaves: Array = tour_leaves[gate.crossing]
			var lift := sin(progress * PI) * 1.20 if root.visible else 0.0
			for i in range(2):
				leaves[i].rotation.x = lift * (-1.0 if i == 0 else 1.0)
			root.position = center + Vector3(lerpf(-3.0,3.0,progress),0,0)
		elif gate.kind == "tram" and model.tour.feature == "streetcar":
			root.visible = gate.state != Traffic.OPEN or gate.due-model.tick<=120
			root.position = center+Vector3(2.75,0,2.25)
		elif gate.kind in ["train", "tram", "plane", "herd"]:
			root.position = center + Vector3(lerpf(-4.5,4.5,progress),0,0)
			if gate.kind == "herd" and gate.state == Traffic.DRAINING:
				root.visible = true
				root.position = center + Vector3(-3.8,0,0)
		else:
			root.position = center
		if tour_awnings.has(gate.crossing):
			var fold := 1.0 if gate.state == Traffic.CLOSED else clampf(float(model.tick-gate.started)/120.0,0,1) if gate.state == Traffic.DRAINING else 0.0
			var parts: Array = tour_awnings[gate.crossing]
			for i in range(parts.size()):
				parts[i].rotation.x = fold * (-1.24 if i<4 else 1.24)
	if model.tour.feature=="river" and model.local_gates.size()==2:
		var first: Traffic.LocalGate=model.local_gates[0]
		var second: Traffic.LocalGate=model.local_gates[1]
		var boat: Node3D=tour_obstacles[first.crossing]
		tour_obstacles[second.crossing].visible=false
		var a:=model.centers[first.crossing]
		var b:=model.centers[second.crossing]
		boat.visible=first.state!=Traffic.OPEN or second.due<999999 and second.state!=Traffic.OPEN or second.due<999999 and model.tick<second.due
		if first.state==Traffic.CLOSED:
			boat.position=a+Vector3(lerpf(-3.0,2.0,clampf(float(model.tick-first.started)/first.duration,0,1)),0,0)
		elif first.state==Traffic.DRAINING:
			boat.position=a+Vector3(-3.0,0,0)
		elif second.state==Traffic.CLOSED:
			boat.position=b+Vector3(lerpf(-2.0,3.5,clampf(float(model.tick-second.started)/second.duration,0,1)),0,0)
		elif boat.visible:
			boat.position=Vector3(lerpf(a.x+2.0,b.x-2.0,clampf(1.0-float(second.due-model.tick)/180.0,0,1)),0,a.z)

## Major infrastructure belongs to the landscape itself. Paths crossing at
## different heights keep separate occupancy rules and visible deck edges.
func _build_tour_civil_works() -> void:
	TourPassages.new().build(self)
	for gate in board.local_gates:
		if gate.kind=="walk":
			var center := board.centers[gate.crossing]
			# Use the same local axes for stripes, waiting pads and walkers.
			for diagonal in range(2):
				var axis := Scramble.diagonal(diagonal)
				var angle := atan2(-axis.z, axis.x)
				for i in range(-8,9):
					var stripe := box(self,center+axis*i*0.29+Vector3.UP*0.108,Vector3(0.15,0.012,0.88),PAINT)
					stripe.rotation.y = angle
				for side in [-1,1]:
					var pad := box(self,center+axis*side*3.36+Vector3.UP*0.05,Vector3(1.72,0.1,0.9),Color("#adb5b2"))
					pad.rotation.y = angle
					var strip := box(self,center+axis*side*2.60+Vector3.UP*0.105,Vector3(0.16,0.012,0.88),Color("#efb13a"))
					strip.rotation.y = angle
	match str(board.tour.feature):
		"aqueduct":
			# The water bridge passes above the real main road, with no
			# railway gate or road stop beneath its channel.
			var at := Vector3(0, 2.08, 0)
			box(self, at, Vector3(68,0.30,1.15), Color("#adb3a5"))
			box(self, at+Vector3.UP*0.18, Vector3(68,0.045,0.88), Color("#62b0c3")).set_meta("weather_surface",TownConditions.Surface.WATER)
			for side in [-1,1]:
				box(self,at+Vector3(0,0.22,side*0.51),Vector3(68,0.31,0.13),Color("#c28a65"))
				box(self,Vector3(side*2.64,0.97,0),Vector3(0.40,1.92,1.36),Color("#a9aea2"))
				support_bounds.append(Rect2(Vector2(side*2.64-0.24,-0.72),Vector2(0.48,1.44)))
			box(self,at+Vector3(-4.6,0.33,0),Vector3(1.35,0.17,0.52),Color("#ece2bf"))
			box(self,at+Vector3(-4.6,0.79,0),Vector3(0.035,0.73,0.035),Color("#a19277"))
			box(self,at+Vector3(-4.28,0.82,0),Vector3(0.54,0.69,0.035),Color("#f4eedb"))
		"wildbridge":
			# Wildlife habitat remains connected above the highway.
			var x := 0.0
			var at := Vector3(x,1.77,0)
			box(self,at,Vector3(1.28,0.3,7.0),Color("#aeb7a5"))
			box(self,at+Vector3.UP*0.18,Vector3(1.24,0.07,7.0),Color("#91ad79"))
			for side in [-1,1]:
				box(self,at+Vector3(side*0.61,0.28,0),Vector3(0.13,0.28,7.0),Color("#76986e"))
				box(self,Vector3(x,0.72,side*2.65),Vector3(1.35,1.44,0.6),Color("#9ea89a"))
				support_bounds.append(Rect2(Vector2(x-0.70,side*2.65-0.32),Vector2(1.40,0.64)))
			for z in [-2.4,0.4,1.5]:
				box(self,at+Vector3(0,0.40,z),Vector3(0.39,0.40,0.65),Color("#a78968"))
				box(self,at+Vector3(0,0.63,z+0.32),Vector3(0.25,0.35,0.27),Color("#b89b7b"))
		"towerbridge":
			# Pair of towers at the ends of the actual lifting span.
			var center := board.centers[1]
			for side in [-1,1]:
				var z: float = center.z+side*(_river_half()+0.43)
				for x in [-1.92,1.92]:
					box(self,Vector3(x,1.47,z),Vector3(0.66,2.94,0.94),Color("#b6b6a0"))
					box(self,Vector3(x,3.0,z),Vector3(0.87,0.25,1.12),Color("#879c9b"))
					_cylinder(self,Vector3(x,3.30,z),0.35,0.44,Color("#436287"),4)
					for tier in range(3):
						_cylinder(self,Vector3(x,3.59+tier*0.12,z),0.26-tier*0.07,0.14,Color("#385878"),4)
						for face in [-1,1]:
							box(self,Vector3(x,0.86+tier*0.69,z+face*0.48),Vector3(0.24,0.35,0.035),Color("#4f6a7c"))
					box(self,Vector3(x,3.95,z),Vector3(0.08,0.23,0.08),Color("#e4ae54"))
					support_bounds.append(Rect2(Vector2(x-0.38,z-0.52),Vector2(0.76,1.04)))
				box(self,Vector3(0,2.67,z),Vector3(4.12,0.22,0.55),Color("#9eb3b6"))
			for x in [-1.91,1.91]:
				box(self,Vector3(x,2.67,center.z),Vector3(0.32,0.21,2*_river_half()+0.8),Color("#307895"))
		"river":
			# Stepped urban riverwalk follows the full banks. Bridge houses
			# and trusses belong to the two real lifting decks.
			for side in [-1,1]:
				var z: float = _river_center()+side*(_river_half()+0.35)
				box(self,Vector3(0,-0.11,z),Vector3(68,0.16,0.42),Color("#b6baaa"))
				for i in range(-14,15):
					var x := float(i)*1.65
					if absf(x-board.centers[1].x)>1.20 and absf(x-board.centers[2].x)>1.20:
						box(self,Vector3(x,0.15,z),Vector3(0.09,0.47,0.09),Color("#728e8b"))
		"stadium":
			var center := board.centers[board.roundabout]
			var path := box(self,Vector3(center.x,0.018,center.z),Vector3(9.0,0.03,1.35),Color("#e0d6ba"))
			path.rotation.y=PI/4
			for side in [-1,1]:
				for i in range(3):
					var pos:=center+Vector3(side*(2.8+i*0.37),-center.y,side*1.15)
					box(self,pos+Vector3.UP*0.15,Vector3(0.17,0.30,0.17),Color("#d8a56d"))
		"tunnel":
			# Short cutaway through the mountain. The shared tunnel is
			# visible from both portals and reserves the entire single lane.
			for side in [-1,1]:
				for z in [-2.6,0,2.6]:
					box(self,Vector3(side*2.6,1.1,z),Vector3(3.0,2.2,2.45),Color("#99a79b"))
					box(self,Vector3(side*2.9,2.05,z),Vector3(2.45,1.1,2.15),Color("#8c9e92"))
				for z in [-3.7,3.7]:
					box(self,Vector3(side*1.04,0.8,z),Vector3(0.38,1.6,0.52),Color("#adb1a4"))
			# Open central slice so queued vehicles remain readable.
			for z in [-3.7,3.7]:
				box(self,Vector3(0,1.66,z),Vector3(2.48,0.34,0.60),Color("#a8b0a0"))
		"diamond":
			# Depressed freeway under the crossover's median segment.
			box(self,Vector3(0,-0.28,0),Vector3(68,0.12,2.25),ROAD)
			for x in range(-32,33,3):
				box(self,Vector3(x,-0.19,0),Vector3(1.5,0.018,0.055),Color("#e2c282"))
			for z in [-1.2,1.2]:
				box(self,Vector3(0,-0.05,z),Vector3(68,0.42,0.16),Color("#a6b5ad"))
		"gondola":
			# A cable transit line crosses the backdrop above the street.
			var y := 4.5
			for offset in [-0.22,0.22]:
				box(self,Vector3(0,y,-4.1+offset),Vector3(68,0.028,0.028),Color("#718480"))
			for x in [-6.6,6.6]:
				var at:=Vector3(x,0,-4.1)
				if _clear_of_roads(at,1.4):
					box(self,at+Vector3.UP*y/2,Vector3(0.21,y,0.21),Color("#9da9a0"))
					box(self,at+Vector3.UP*y,Vector3(0.22,0.12,0.80),Color("#aebbb1"))
					support_bounds.append(Rect2(Vector2(x-0.18,-4.28),Vector2(0.36,0.36)))
			for x in [-8.2,-3.8,1.8,7.2]:
				box(self,Vector3(x,y-0.36,-4.1),Vector3(0.64,0.56,0.66),Color("#6da18c"))
				box(self,Vector3(x,y-0.29,-3.76),Vector3(0.5,0.29,0.025),GLASS)
		"skerries":
			for i in range(8):
				var x: float = (-1 if i<4 else 1)*(3.4+(i%4)*2.65)
				var z := sin(i*2.3)*1.52
				rounded(self,Vector3(x,-0.13,z),Vector3(1.5,0.38+float(i%3)*0.20,1.1),Color("#9ba89f"),0.16)
		"runway":
			var center := board.centers[1]
			for i in range(-12,13):
				for side in [-1,1]:
					box(self,center+Vector3(i*2.3,0.11,side*1.39),Vector3(0.07,0.07,0.07),Color("#ded8a0"))
		_:
			pass

func _build_tram_tracks() -> void:
	var z := board.centers[1].z
	for side in [-1, 1]:
		box(self, Vector3(0, 0.115, z + side * 0.40), Vector3(68.0, 0.045, 0.045), Color("#8b9ca0"))
	for x in range(-33, 34):
		box(self, Vector3(x, 0.09, z), Vector3(0.11, 0.036, 1.12), Color("#8d7d6b"))

func _build_local_gate_visuals() -> void:
	if not board.tour.is_empty():
		_build_tour_obstacles()
		return
	for closure in board.local_gates:
		var root := Node3D.new()
		add_child(root)
		root.position = board.centers[closure.crossing] + Vector3(0.0, 0.0, 0.62)
		box(root, Vector3(0, 0.46, 0), Vector3(1.6, 0.17, 0.15), Color("#f2d8ae"))
		for i in range(5):
			box(root, Vector3(-0.64 + i * 0.32, 0.46, 0.08), Vector3(0.16, 0.18, 0.03), Color("#d76a55"))
		for side in [-1, 1]:
			box(root, Vector3(side * 0.68, 0.25, 0), Vector3(0.11, 0.5, 0.12), Color("#e4a64f"))
		_batch_moving_part(root)
		root.visible = false
		local_barriers[closure.crossing] = root
	if board.level == Traffic.TRAM:
		tram_visual = Node3D.new()
		add_child(tram_visual)
		rounded(tram_visual, Vector3(0, 0.52, 0), Vector3(2.25, 0.84, 0.85), Color("#db9854"), 0.10)
		for side in [-1, 1]:
			for window in range(4):
				box(tram_visual, Vector3(-0.72 + window * 0.48, 0.68, side * 0.432), Vector3(0.35, 0.30, 0.025), GLASS)
		box(tram_visual, Vector3(0, 1.02, 0), Vector3(1.75, 0.13, 0.73), Color("#f1d8a8"))
		_batch_moving_part(tram_visual)
		tram_visual.visible = false

func _sync_local_gates(model: Traffic, reduced_motion: bool) -> void:
	if not model.tour.is_empty():
		_sync_tour_obstacles(model, reduced_motion)
		return
	for closure in model.local_gates:
		local_barriers[closure.crossing].visible = closure.state == Traffic.CLOSED
	if model.level != Traffic.TRAM:
		return
	var first := model.local_gates[0]
	var second := model.local_gates[1]
	tram_visual.visible = first.state != Traffic.OPEN or second.state != Traffic.OPEN or second.due < 999999
	if not tram_visual.visible:
		return
	var x := -7.0
	if second.state == Traffic.CLOSED:
		x = lerpf(0.0, 7.0, float(model.tick - second.started) / second.duration)
	elif first.state == Traffic.CLOSED:
		x = lerpf(-7.0, 0.0, float(model.tick - first.started) / first.duration)
	elif first.state == Traffic.OPEN:
		x = 0.0
	tram_visual.position = Vector3(x, 0.13, model.centers[1].z)

func _sync_gate(model: Traffic, reduced_motion: bool) -> void:
	_sync_local_gates(model, reduced_motion)
	if model.gate_kind == 0:
		return
	var phase := model.gate_progress()
	var closed := model.gate_state == Traffic.CLOSED
	var lift := smoothstep(0.0, 0.14, phase) * (1.0 - smoothstep(0.86, 1.0, phase)) if closed else 0.0
	for arm in gate_arms:
		arm.rotation.z = lerpf(PI / 2.0, 0.0, lift)
	for index in range(bridge_leaves.size()):
		bridge_leaves[index].rotation.x = (-1.0 if index == 0 else 1.0) * lift * deg_to_rad(72.0)
	var center := model.centers[model.gate_crossings[0]]
	passing_vehicle.visible = closed and phase >= 0.14 and phase <= 0.86
	var passage := clampf((phase - 0.14) / 0.72, 0.0, 1.0)
	if model.gate_kind == Traffic.DRAWBRIDGE:
		passing_vehicle.position = Vector3(lerpf(-12.0, 12.0, passage), -0.34, center.z)
	else:
		var last := model.centers[model.gate_crossings.back()].x
		passing_vehicle.position = Vector3(lerpf(center.x - 12.0, last + 15.0, passage), 0.14, center.z)

func _roundabout(crossing: int) -> void:
	var center := board.centers[crossing]
	_cylinder(self, center + Vector3(0, 0.01, 0), ROUNDABOUT_RADIUS * board.circle_scale + 0.20, 0.10, pavement_color)
	_cylinder(self, center + Vector3(0, 0.058, 0), ROUNDABOUT_RADIUS * board.circle_scale, 0.07, ROAD, 32)
	_cylinder(self, center + Vector3(0, 0.125, 0), 0.92 * board.circle_scale, 0.17, CURB)
	_cylinder(self, center + Vector3(0, 0.20, 0), 0.78 * board.circle_scale, 0.12, Color("#8ba768"))
	if not board.tour.is_empty() and board.tour.feature == "arch":
		for side in [-1,1]:
			box(self,center+Vector3(side*0.68,0.91,0),Vector3(0.55,1.46,0.82),Color("#dac59e"))
		for i in range(9):
			var angle := i*PI/8
			var stone := box(self,center+Vector3(0.46*cos(angle),1.16+0.46*sin(angle),0),Vector3(0.17,0.21,0.89),Color("#ecd4aa"))
			stone.rotation.z = angle
		box(self,center+Vector3(0,1.76,0),Vector3(1.88,0.48,0.94),Color("#d3bc95"))
		box(self,center+Vector3(0,2.04,0),Vector3(2.05,0.15,1.05),Color("#e5d2b2"))
	elif board.tour.is_empty() or board.tour.feature != "stadium":
		_fountain(center + Vector3(0, 0.24, 0), 0.64)
	for i in range(8):
		var angle := i * TAU / 8
		var flower := center + Vector3(cos(angle) * 0.60, 0.36, sin(angle) * 0.60)
		_ellipsoid(self, flower, Vector3(0.19, 0.19, 0.19), Color("#f4d48a") if i % 2 == 0 else Color("#dc8775"))
	# Small broken markings follow the curved carriageway.
	for i in range(16):
		var angle := i * TAU / 16.0
		var at := center + Vector3(cos(angle) * 1.18 * board.circle_scale, 0.098, sin(angle) * 1.18 * board.circle_scale)
		var mark := box(self, at, Vector3(0.055, 0.012, 0.25), PAINT)
		mark.rotation.y = -angle

func _road_curb(lane: int, start: float, finish: float, offset: Vector3, horizontal: bool) -> void:
	var road := board.roads[lane]
	if road.bend != null and start < road.bend_end:
		var bend_finish := minf(finish, road.bend_end)
		var side := offset.dot(Traffic.DIRECTIONS[road.direction].cross(Vector3.UP))
		_road_ribbon(lane, start, bend_finish, 0.065, side, 0.09, CURB)
		start = bend_finish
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
		var start := board.clearance_for(lane, board.segment_count(lane) - 1) + 1.95 if board.multi_lane() else board.exit_for(lane) - 1.25
		var finish := _road_limits(lane).y - 0.75
		if board.is_feeder(lane):
			finish = start + 1.0
		if board.roads[lane].route != null:
			var count := maxi(1, ceili((finish - start) / 0.45))
			for i in range(count + 1):
				curve.add_point(board.world(lane, lerpf(start, finish, float(i) / count)) + height)
		else:
			curve.add_point(board.world(lane, start) + height)
			curve.add_point(board.linear_world(lane, finish) + height)
		exit_paths.append(curve)

func _retire_vehicle(node: CarVisual) -> void:
	node.visible = false
	pool[node.units].append(node)

func _advance_departures(delta: float) -> void:
	var viewport := get_viewport().get_visible_rect().grow(50.0)
	for index in range(departing.size() - 1, -1, -1):
		var node := departing[index]
		var curve := exit_paths[node.lane]
		# Carry the final simulated velocity onto the decorative road. Ease
		# into cruising speed instead of jumping to it on the handoff frame.
		node.last_speed = move_toward(node.last_speed, 4.3, 5.0 * delta)
		var offset := minf(curve.get_baked_length(), node.exit_offset + node.last_speed * delta)
		node.exit_offset = offset
		node.position = curve.sample_baked(offset, true)
		if board.roads[node.lane].route != null:
			var heading := (curve.sample_baked(minf(curve.get_baked_length(), offset + 0.08), true) - curve.sample_baked(maxf(0.0, offset - 0.08), true)).normalized()
			node.rotation.y = atan2(-heading.x, -heading.z)
		if node.stopped:
			node.stopped = false
			_set_brake(node, false)
		if offset >= curve.get_baked_length() or not viewport.has_point(camera.unproject_position(node.position)):
			_retire_vehicle(node)
			departing.remove_at(index)

func _clear_of_roads(at: Vector3, margin: float) -> bool:
	if _has_river() and absf(at.z - _river_center()) < _river_half() + margin * 0.55:
		return false
	if board.level == Traffic.TRAM and absf(at.z - board.centers[1].z) < 0.9 + margin * 0.65:
		return false
	if board.gate_kind == Traffic.RAILWAY and absf(at.z - board.centers[board.gate_crossings[0]].z) < 0.85 + margin * 0.65:
		return false
	if board.level == 6 and absf(at.z - TERRACE_EDGE) < margin * 0.65:
		return false
	for circle in [board.roundabout,board.second_circle]:
		if circle >= 0 and Vector2(at.x, at.z).distance_to(Vector2(board.centers[circle].x, board.centers[circle].z)) < ROUNDABOUT_RADIUS * board.circle_scale + margin * 0.65:
			return false
	var planar := Vector2(at.x, at.z)
	for lane in range(board.lane_count()):
		var road := board.roads[lane]
		var direction: Vector3 = Traffic.DIRECTIONS[road.direction]
		if road.route != null:
			var first := road.route.get_point_position(0)
			var last := road.turn_exit if road.turn != null else road.route.get_point_position(road.route.point_count - 1)
			var tail := road.turn_heading if road.turn != null else road.route_tail
			var entrance := first + road.route_head * minf(0.0, (at - first).dot(road.route_head))
			var exit := last + tail * maxf(0.0, (at - last).dot(tail))
			if planar.distance_to(Vector2(entrance.x, entrance.z)) < margin or planar.distance_to(Vector2(exit.x, exit.z)) < margin:
				return false
			for point in road.route.get_baked_points():
				if planar.distance_to(Vector2(point.x, point.z)) < margin:
					return false
			continue
		var along := (at - road.origin).dot(direction)
		var nearest := board.linear_world(lane, along)
		if road.bend != null:
			var start := road.bend.get_point_position(0)
			var extension := start + direction * minf(0.0, (at - start).dot(direction))
			if planar.distance_to(Vector2(extension.x, extension.z)) < margin:
				return false
			for point in road.bend.get_baked_points():
				if planar.distance_to(Vector2(point.x, point.z)) < margin:
					return false
		if planar.distance_to(Vector2(nearest.x, nearest.z)) < margin:
			return false
	return true

func _reserve_landmark(name: String, position: Vector3, extent: Vector2) -> void:
	var center := Vector2(position.x, position.z)
	landmark_bounds[name] = Rect2(center - extent / 2.0, extent)

func _build_landmarks() -> void:
	match board.level:
		0:
			var position := Vector3(3.6, 0, -3.6)
			_reserve_landmark("farm-barn", position, Vector2(3.10, 2.7))
			_farmstead(position)
		1:
			var position := Vector3(-3.45, 0, 6.6)
			_reserve_landmark("suburban-playground", position, Vector2(2.8, 2.8))
			_playground(position)
		3:
			# The high-rise cluster is behind the entire active grid from
			# the fixed camera. Foreground lots remain low and open.
			var positions: Array[Vector3] = [Vector3(6.65,0,-6.65), Vector3(10.25,0,-6.9), Vector3(6.85,0,-10.65), Vector3(10.8,0,-10.95)]
			var heights := [5.6, 8.1, 10.2, 4.6]
			var widths := [3.25, 3.50, 3.35, 3.70]
			var art := Streetscape.new(self)
			for i in range(positions.size()):
				var extent := Vector2(widths[i], 3.40)
				if not art.conflicts(positions[i], extent, 0.0, heights[i] + 0.55).is_empty():
					push_error("Skyline lot %d is obstructed" % i)
					continue
				_reserve_landmark("skyline-%d" % i, positions[i], extent)
				_skyline_tower(positions[i], heights[i], i % 3, extent)
			# Shared podium connector. It occupies the gap between the two
			# front buildings, within their common street-facing parcel.
			var connector := Vector3(8.30, 0, -6.78)
			_reserve_landmark("skyline-podium", connector, Vector2(0.38, 2.92))
			box(self, connector + Vector3.UP * 0.70, Vector3(0.38, 1.40, 2.92), Color("#b8c6c4"))
			box(self, connector + Vector3.UP * 1.48, Vector3(0.38, 0.16, 2.92), Color("#d0d9d5"))
		4:
			var position := Vector3(3.8, 0, -6.6)
			_reserve_landmark("harbor-crane", position, Vector2(3.1, 2.5))
			_harbor_crane(position)
		5:
			var depot := Vector3(8.0, 0, -6.7)
			_reserve_landmark("freight-depot", depot, Vector2(4.65, 2.65))
			_freight_depot(depot)
			var yard := Vector3(-8.5, 0, 7.7)
			_reserve_landmark("salvage-yard", yard, Vector2(3.1, 3.0))
			_salvage_yard(yard)
			_reserve_landmark("rail-workshop", Vector3(0, 0, 0.18), Vector2(4.0, 4.0))
			_rail_workshop(Vector3(0, 0, 0.18))
		6:
			var position := Vector3(4.65, TERRACE_HEIGHT, -6.1)
			_reserve_landmark("alpine-lodge", position, Vector2(3.0, 2.55))
			_alpine_lodge(position)
		7:
			# Sand and ocean occupy a far corner between the extended
			# coastal streets, leaving the entire road system on dry land.
			landmark_bounds["beach"] = Rect2(Vector2(6.2, -WORLD_EXTENT), Vector2(WORLD_EXTENT - 6.2, WORLD_EXTENT - 5.0))
			if board.is_coastal_ring():
				_fountain_plaza(Vector3(-3.1,0,-3.1))
				_palm(Vector3(2.2,0,-3.8),1.45)
				_palm(Vector3(3.4,0,-2.5),1.15)
				_bench(Vector3(2.3,0,-2.1))
				_palm(Vector3(-3.5,0,2.4),1.32)
				_bench(Vector3(-2.6,0,3.6))
			_coastal_beach()
		8:
			var position := Vector3(5.6, 0, -4.5)
			_reserve_landmark("clock-tower", position, Vector2(2.65, 2.70))
			_clock_square(position)
		9:
			var stadium := Vector3(7.0, 0, 0)
			var extent := Vector2(7.2, 8.0)
			var art := Streetscape.new(self)
			assert(art.conflicts(stadium, extent, 0.0, 1.8).is_empty(), "Stadium must clear the road and queue")
			_reserve_landmark("sports-stadium", stadium, extent)
			_sports_stadium(stadium)
		10:
			var position := Vector3(6.0, 0, -4.0)
			_reserve_landmark("conservatory", position, Vector2(3.15, 3.35))
			_conservatory(position)

func _decorate() -> void:
	if not board.custom_network(): _build_landmarks()
	if board.level == Traffic.GARAGE:
		_build_garage()
	if board.level == Traffic.INCIDENT:
		var at := board.centers[1] + Vector3(2.5, 0, 0)
		landmark_bounds["incident-lot"] = Rect2(Vector2(at.x - 0.85, at.z - 1.2), Vector2(1.7, 2.4))
		box(self, at + Vector3(0, 0.04, 0), Vector3(1.7, 0.08, 2.4), pavement_color)
		var wreck := rounded(self, at + Vector3(-0.27, 0.25, -0.4), Vector3(0.60, 0.42, 0.83), Color("#db875e"))
		wreck.rotation.y = 0.6
		var other := rounded(self, at + Vector3(0.26, 0.25, 0.35), Vector3(0.60, 0.42, 0.83), Color("#789ba7"))
		other.rotation.y = -0.3
		for i in range(3):
			box(self, at + Vector3(-0.68, 0.17, -0.8 + i * 0.8), Vector3(0.17, 0.28, 0.17), Color("#e3a052"))
	var art: Variant
	if board.custom_network():
		art = preload("res://scripts/streetscapes/trial_district.gd").new(self)
	elif not board.tour.is_empty():
		art = WorldTourArt.new(self)
	else:
		art = NeighborhoodArt.new(self)
	art.build()
	art.finish_planting()
	scenery_skipped = art.skipped_sites
	scenery_composition = Traffic.City.TRIALS[board.level][0] if board.custom_network() else NeighborhoodArt.COMPOSITIONS[board.level]
	scenery_sites = art.footprints
	scenery_access = art.access_links
	scenery_rejected = art.rejected
	scenery_bounds_errors = art.mesh_bounds_errors()
	_add_lamps()

func _farmstead(position: Vector3) -> void:
	var farm := Node3D.new()
	farm.position = position
	add_child(farm)
	_shadow(farm, Vector3(0.12, 0.05, 0.25), Vector2(3.45, 3.05))
	box(farm, Vector3(0, 0.045, 0), Vector3(3.06, 0.09, 2.62), Color("#c8b788"))
	rounded(farm, Vector3(-0.36, 0.85, -0.08), Vector3(2.02, 1.46, 1.74), Color("#bb6b56"), 0.035)
	for step in range(4):
		box(farm, Vector3(-0.36, 1.65 + step * 0.15, -0.08), Vector3(2.23, 0.17, 1.99 - step * 0.42), Color("#725f59"))
	box(farm, Vector3(-0.36, 0.58, 0.82), Vector3(0.93, 0.96, 0.055), Color("#794f46"))
	for tilt in [-36, 36]:
		var brace := box(farm, Vector3(-0.36, 0.58, 0.86), Vector3(1.06, 0.07, 0.035), Color("#f0d5af"))
		brace.rotation_degrees.z = tilt
	for x in [-1.05, 0.33]:
		box(farm, Vector3(x, 1.17, 0.82), Vector3(0.31, 0.39, 0.04), Color("#ecdfbd"))
		box(farm, Vector3(x, 1.17, 0.85), Vector3(0.23, 0.30, 0.025), GLASS)
	_cylinder(farm, Vector3(1.03, 0.90, -0.54), 0.42, 1.69, Color("#aab9ad"), 16)
	for y in [0.26, 0.63, 1.0, 1.37]:
		_cylinder(farm, Vector3(1.03, y, -0.54), 0.44, 0.06, Color("#c6c9b9"), 16)
	_cylinder(farm, Vector3(1.03, 1.78, -0.54), 0.43, 0.13, Color("#83968f"), 16)
	_ellipsoid(farm, Vector3(1.03, 1.90, -0.54), Vector3(0.74, 0.30, 0.74), Color("#a6b5ac"))
	for i in range(3):
		rounded(farm, Vector3(0.88, 0.25, 0.52 + i * 0.30), Vector3(0.50, 0.38, 0.29), Color("#d6b36b"), 0.04)

func _rail_workshop(position: Vector3) -> void:
	var yard := Node3D.new()
	yard.position = position
	add_child(yard)
	rounded(yard, Vector3(0, 0.045, 0), Vector3(3.88, 0.09, 3.88), Color("#9f9888"), 0.05)
	rounded(yard, Vector3(-0.70, 0.51, 0.68), Vector3(1.97, 0.88, 1.52), Color("#b69b80"), 0.045)
	box(yard, Vector3(-0.70, 1.03, 0.68), Vector3(2.15, 0.17, 1.70), Color("#707b74"))
	box(yard, Vector3(-0.70, 0.43, 1.46), Vector3(1.17, 0.69, 0.045), Color("#68756c"))
	for row in range(4):
		box(yard, Vector3(-0.70, 0.19 + row * 0.17, 1.50), Vector3(1.12, 0.025, 0.025), Color("#9b9c8f"))
	_roof_sign(yard, Vector3(-0.70, 1.135, 0.68), "REPAIR", Color("#d9d0bb"), 0.009)
	for x in [0.52, 1.58]:
		for z in [-1.34, -0.37]:
			box(yard, Vector3(x, 0.70, z), Vector3(0.085, 1.30, 0.085), Color("#847b67"))
	_cylinder(yard, Vector3(1.05, 1.59, -0.85), 0.63, 0.58, Color("#a49d83"), 16)
	_cylinder(yard, Vector3(1.05, 1.93, -0.85), 0.65, 0.10, Color("#7e8679"), 16)
	_cylinder(yard, Vector3(1.05, 1.35, -0.85), 0.65, 0.08, Color("#b7a98a"), 16)
	box(yard, Vector3(1.62, 0.89, -0.85), Vector3(0.06, 1.70, 0.06), Color("#a69b80"))
	for y in range(6):
		box(yard, Vector3(1.65, 0.24 + y * 0.25, -0.85), Vector3(0.27, 0.045, 0.045), Color("#a69b80"))
	for at in [Vector3(-1.65, 0.07, -1.54),Vector3(-0.78,0.07,-1.52),Vector3(1.50,0.07,1.51)]:
		_weed(yard, at)
	for i in range(3):
		_cylinder(yard, Vector3(-0.83, 0.15 + i * 0.10, -0.70), 0.24, 0.09, Color("#6f7468"), 12)

func _alpine_lodge(position: Vector3) -> void:
	var lodge := Node3D.new()
	lodge.position = position
	add_child(lodge)
	_shadow(lodge, Vector3(0.21, 0.06, 0.18), Vector2(3.35, 2.9))
	box(lodge, Vector3(0, 0.09, 0), Vector3(2.95, 0.17, 2.48), Color("#aaa897"))
	rounded(lodge, Vector3(0, 0.82, -0.23), Vector3(2.24, 1.30, 1.78), Color("#b18b67"), 0.045)
	box(lodge, Vector3(0, 0.28, -0.23), Vector3(2.32, 0.39, 1.84), Color("#bdbaac"))
	for side in [-1, 1]:
		var roof := box(lodge, Vector3(0, 1.93, -0.23 + side * 0.60), Vector3(2.58, 0.18, 1.51), Color("#6f7867"))
		roof.rotation_degrees.x = -side * 32
	box(lodge, Vector3(-0.72, 2.15, -0.35), Vector3(0.27, 0.62, 0.27), Color("#a1988b"))
	for x in [-0.70, 0.0, 0.70]:
		box(lodge, Vector3(x, 1.10, 0.68), Vector3(0.48, 0.39, 0.065), Color("#eadac0"))
		box(lodge, Vector3(x, 1.10, 0.72), Vector3(0.36, 0.30, 0.03), GLASS)
	box(lodge, Vector3(0, 0.77, 0.91), Vector3(2.29, 0.12, 0.45), Color("#826c57"))
	for x in [-1.08, -0.54, 0.0, 0.54, 1.08]:
		box(lodge, Vector3(x, 1.00, 1.09), Vector3(0.07, 0.35, 0.07), Color("#d4bc91"))
	box(lodge, Vector3(0, 1.19, 1.09), Vector3(2.25, 0.07, 0.08), Color("#d4bc91"))
	box(lodge, Vector3(0.76, 0.38, 0.68), Vector3(0.39, 0.65, 0.07), Color("#785d4b"))

func _clock_square(position: Vector3) -> void:
	var plaza := Node3D.new()
	plaza.position = position
	add_child(plaza)
	rounded(plaza, Vector3(0, 0.04, 0), Vector3(2.61, 0.10, 2.64), Color("#c0ac92"), 0.07)
	for i in range(4):
		box(plaza, Vector3(-0.99 + i * 0.66, 0.098, 0), Vector3(0.045, 0.015, 2.55), Color("#ab9b86"))
		box(plaza, Vector3(0, 0.098, -0.99 + i * 0.66), Vector3(2.55, 0.015, 0.045), Color("#ab9b86"))
	rounded(plaza, Vector3(0, 0.33, 0), Vector3(1.46, 0.49, 1.45), Color("#c9b69a"), 0.04)
	box(plaza, Vector3(0, 1.30, 0), Vector3(1.04, 1.55, 1.04), Color("#e1caac"))
	box(plaza, Vector3(0, 2.13, 0), Vector3(1.25, 0.15, 1.25), Color("#aa8770"))
	for step in range(3):
		box(plaza, Vector3(0, 2.29 + step * 0.16, 0), Vector3(1.15 - step * 0.30, 0.19, 1.15 - step * 0.30), Color("#7e8070"))
	var face := _cylinder(plaza, Vector3(0, 1.73, 0.55), 0.30, 0.045, Color("#f5e4c8"), 20)
	face.rotation_degrees.x = 90
	box(plaza, Vector3(0, 1.81, 0.58), Vector3(0.035, 0.18, 0.025), Color("#53645e"))
	var hand := box(plaza, Vector3(0.075, 1.72, 0.58), Vector3(0.17, 0.035, 0.025), Color("#53645e"))
	hand.rotation_degrees.z = -18
	var side_face := _cylinder(plaza, Vector3(-0.55, 1.73, 0), 0.30, 0.045, Color("#f5e4c8"), 20)
	side_face.rotation_degrees.z = 90
	box(plaza, Vector3(-0.585, 1.81, 0), Vector3(0.025, 0.18, 0.035), Color("#53645e"))
	box(plaza, Vector3(-0.585, 1.73, 0.08), Vector3(0.025, 0.035, 0.17), Color("#53645e"))
	for x in [-0.98, 0.98]:
		_ellipsoid(plaza, Vector3(x, 0.28, 0.96), Vector3(0.39, 0.40, 0.39), Color("#899c6c"))

func _conservatory(position: Vector3) -> void:
	var garden := Node3D.new()
	garden.position = position
	add_child(garden)
	rounded(garden, Vector3(0, 0.04, 0), Vector3(3.08, 0.10, 3.30), Color("#cfcfbb"), 0.08)
	box(garden, Vector3(0, 0.17, -0.25), Vector3(2.29, 0.20, 2.19), Color("#b0b7a5"))
	var frame := Color("#e0e5d1")
	rounded(garden, Vector3(0, 0.84, -0.25), Vector3(2.14, 1.16, 2.05), Color("#76aab0"), 0.035)
	for x in [-1.04, -0.51, 0.0, 0.51, 1.04]:
		box(garden, Vector3(x, 0.86, 0.79), Vector3(0.065, 1.19, 0.045), frame)
	for z in [-1.20, -0.58, 0.04, 0.66]:
		box(garden, Vector3(-1.09, 0.86, z), Vector3(0.045, 1.19, 0.065), frame)
	for side in [-1, 1]:
		var roof := box(garden, Vector3(side * 0.57, 1.63, -0.25), Vector3(1.35, 0.085, 2.22), Color("#91c1bf"))
		roof.rotation_degrees.z = -side * 29
		for z in [-1.27,-0.61,0.06,0.75]:
			var rib := box(garden, Vector3(side * 0.57, 1.68, z), Vector3(1.35, 0.075, 0.055), frame)
			rib.rotation_degrees.z = -side * 29
	box(garden, Vector3(0, 1.96, -0.25), Vector3(0.085, 0.075, 2.24), frame)
	box(garden, Vector3(0, 0.55, 0.83), Vector3(0.46, 0.67, 0.06), frame)
	box(garden, Vector3(0, 0.62, 0.875), Vector3(0.34, 0.48, 0.025), GLASS.lightened(0.20))
	for x in [-0.90, 0.92]:
		rounded(garden, Vector3(x, 0.13, 1.22), Vector3(0.72, 0.20, 0.43), Color("#bac09d"), 0.04)
		for i in range(3):
			_ellipsoid(garden, Vector3(x - 0.23 + i * 0.23, 0.32, 1.22), Vector3(0.20, 0.26, 0.22), Color("#dd9f8f") if i % 2 == 0 else Color("#e3c480"))

func _roof_sign(parent: Node3D, at: Vector3, title: String, tint: Color = Color("#33464a"), scale_value: float = 0.011) -> void:
	var sign := Label3D.new()
	sign.text = title
	sign.font = TOWN_FONT
	sign.font_size = 44
	sign.pixel_size = scale_value
	sign.modulate = tint
	sign.outline_size = 0
	sign.rotation_degrees.x = -90
	sign.position = at
	parent.add_child(sign)

func _tower_section(parent: Node3D, base: float, height: float, breadth: Vector2, facade: Color, glass: Color, banded: bool) -> void:
	rounded(parent, Vector3(0, base + height / 2.0, 0), Vector3(breadth.x, height, breadth.y), facade, 0.055)
	var floors := maxi(1, roundi(height / 0.72))
	var spacing := height / floors
	for floor in range(floors):
		var y := base + (floor + 0.54) * spacing
		var window_height := spacing * 0.63
		if banded:
			box(parent, Vector3(0, y, breadth.y / 2.0 + 0.015), Vector3(breadth.x - 0.20, window_height, 0.035), glass.lightened(0.04 if floor % 3 == 0 else 0.0)).set_meta("weather_surface", TownConditions.Surface.WINDOW)
			box(parent, Vector3(-breadth.x / 2.0 - 0.015, y, 0), Vector3(0.035, window_height, breadth.y - 0.20), glass.darkened(0.09)).set_meta("weather_surface", TownConditions.Surface.WINDOW)
		else:
			for column in [-1, 0, 1]:
				box(parent, Vector3(column * breadth.x * 0.29, y, breadth.y / 2.0 + 0.025), Vector3(breadth.x * 0.19, window_height, 0.045), glass).set_meta("weather_surface", TownConditions.Surface.WINDOW)
			for column in [-1, 1]:
				box(parent, Vector3(-breadth.x / 2.0 - 0.025, y, column * breadth.y * 0.25), Vector3(0.045, window_height, breadth.y * 0.30), glass.darkened(0.08)).set_meta("weather_surface", TownConditions.Surface.WINDOW)
	if banded:
		for x in [-0.30, 0.0, 0.30]:
			box(parent, Vector3(x * breadth.x, base + height / 2.0, breadth.y / 2.0 + 0.045), Vector3(0.058, height, 0.040), facade.lightened(0.13))
		for z in [-0.28, 0.28]:
			box(parent, Vector3(-breadth.x / 2.0 - 0.045, base + height / 2.0, z * breadth.y), Vector3(0.040, height, 0.058), facade)
	box(parent, Vector3(0, base + height + 0.045, 0), Vector3(breadth.x + 0.12, 0.11, breadth.y + 0.12), facade.lightened(0.09))

func _skyline_tower(position: Vector3, height: float, design: int, extent: Vector2) -> void:
	var tower := Node3D.new()
	tower.position = position
	add_child(tower)
	var concrete := Color("#b8c6c4")
	var podium_height := 1.48
	_shadow(tower, Vector3(0.25, 0.045, 0.30), extent + Vector2(0.8, 0.8))
	box(tower, Vector3(0, 0.07, 0), Vector3(extent.x, 0.14, extent.y), concrete)
	box(tower, Vector3(0, podium_height / 2, 0), Vector3(extent.x - 0.12, podium_height, extent.y - 0.12), concrete)
	for i in range(4):
		var x := (i - 1.5) * (extent.x - 0.20) / 4
		box(tower, Vector3(x, 0.56, extent.y / 2 - 0.045), Vector3(0.58, 0.87, 0.045), Color("#506e76")).set_meta("weather_surface", TownConditions.Surface.WINDOW)
		box(tower, Vector3(x, 1.14, extent.y / 2 - 0.045), Vector3(0.58, 0.24, 0.04), Color("#6f919c"))
		box(tower, Vector3(-extent.x / 2 + 0.045, 0.56, (i - 1.5) * 0.73), Vector3(0.04, 0.87, 0.60), Color("#506e76")).set_meta("weather_surface", TownConditions.Surface.WINDOW)
	box(tower, Vector3(0, 1.05, extent.y / 2 - 0.12), Vector3(extent.x - 0.15, 0.10, 0.24), Color("#8b765e") if design == 1 else Color("#527d88"))
	box(tower, Vector3(0, podium_height, 0), Vector3(extent.x, 0.16, extent.y), concrete.lightened(0.13))
	var shaft := extent - Vector2(0.52, 0.66)
	if design == 1:
		var shoulder := height * 0.72
		_tower_section(tower, podium_height + 0.08, shoulder - podium_height - 0.08, shaft, Color("#c9b99c"), Color("#647c8b"), false)
		_tower_section(tower, shoulder + 0.10, height - shoulder - 0.10, shaft * 0.70, Color("#d5c9b2"), Color("#5c7584"), false)
		box(tower, Vector3(0, height + 0.25, 0), Vector3(0.10, 0.50, 0.10), Color("#71828b"))
	else:
		var facade := Color("#789cae") if design == 0 else Color("#c1cdc8")
		_tower_section(tower, podium_height + 0.08, height - podium_height - 0.08, shaft, facade, Color("#4f778c"), true)
		box(tower, Vector3(0, height + 0.20, 0), Vector3(shaft.x * 0.74, 0.28, shaft.y * 0.68), facade.lightened(0.18))
		box(tower, Vector3(-0.38, height + 0.39, -0.30), Vector3(0.54, 0.13, 0.43), Color("#6d8793"))

func _parasol(parent: Node3D, at: Vector3, color: Color) -> void:
	box(parent, at + Vector3(0, 0.47, 0), Vector3(0.045, 0.90, 0.045), Color("#d8bb97"))
	for alternate in range(2):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(alternate, 8, 2):
			var a := i * TAU / 8.0
			var b := (i + 1) * TAU / 8.0
			_triangle(surface, at + Vector3(0, 1.00, 0), at + Vector3(cos(a) * 0.51, 0.80, sin(a) * 0.51), at + Vector3(cos(b) * 0.51, 0.80, sin(b) * 0.51))
		_mesh(parent, Vector3.ZERO, surface.commit(), _material(color if alternate == 0 else Color("#fff0d0")))
	_ellipsoid(parent, at + Vector3(0, 1.01, 0), Vector3(0.09, 0.09, 0.09), Color("#e7cfab"))

func _playground(position: Vector3) -> void:
	rounded(self, position + Vector3(0, 0.04, 0), Vector3(2.78, 0.10, 2.75), Color("#e1c995"), 0.10)
	var metal := Color("#5f9cab")
	for x in [-0.98, -0.14]:
		for z in [-0.41, 0.41]:
			var post := box(self, position + Vector3(x, 0.65, z * 0.67), Vector3(0.075, 1.25, 0.075), metal)
			post.rotation_degrees.x = -16 if z > 0 else 16
	box(self, position + Vector3(-0.56, 1.25, 0), Vector3(1.03, 0.075, 0.075), metal)
	for x in [-0.77, -0.35]:
		for offset in [-0.09, 0.09]:
			box(self, position + Vector3(x + offset, 0.84, 0), Vector3(0.024, 0.75, 0.024), Color("#f0e1be"))
		box(self, position + Vector3(x, 0.46, 0), Vector3(0.26, 0.07, 0.27), Color("#dc8b67"))
	for x in [0.34, 0.94]:
		box(self, position + Vector3(x, 0.48, -0.73), Vector3(0.075, 0.88, 0.075), Color("#e6a34f"))
	box(self, position + Vector3(0.64, 0.94, -0.55), Vector3(0.68, 0.085, 0.52), Color("#df9361"))
	var slide := box(self, position + Vector3(0.64, 0.50, 0.17), Vector3(0.44, 0.09, 1.36), Color("#e5b95d"))
	slide.rotation_degrees.x = 38
	for x in [0.40, 0.89]:
		var rail := box(self, position + Vector3(x, 0.56, 0.17), Vector3(0.08, 0.13, 1.40), Color("#d98368"))
		rail.rotation_degrees.x = 38
	for y in [0.22, 0.42, 0.62, 0.82]:
		box(self, position + Vector3(0.64, y, -0.76), Vector3(0.63, 0.065, 0.09), metal)
	_bench(position + Vector3(-0.45, 0, 1.04))

func _flat_line(parent: Node3D, from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var direction := to - from
	var line := box(parent, (from + to) / 2.0, Vector3(width, 0.018, direction.length()), color)
	line.rotation.y = atan2(-direction.x, -direction.z)

func _sports_stadium(position: Vector3) -> void:
	var stadium := Node3D.new()
	stadium.position = position
	add_child(stadium)
	var stone := Color("#b9c4bb")
	var white := Color("#f5eed6")
	box(stadium, Vector3(0, 0.045, 0), Vector3(7.2, 0.09, 8.0), stone)
	for row in range(10):
		box(stadium, Vector3(0, 0.105, -2.781 + row * 0.618), Vector3(4.0, 0.03, 0.618), Color("#549c64") if row % 2 == 0 else Color("#78b478"))
	for side in [-1, 1]:
		box(stadium, Vector3(side * 1.87, 0.128, 0), Vector3(0.035, 0.012, 5.95), white)
		box(stadium, Vector3(0, 0.128, side * 2.96), Vector3(3.76, 0.012, 0.035), white)
		box(stadium, Vector3(0, 0.128, side * 1.90), Vector3(2.1, 0.012, 0.035), white)
		for x in [-1.05, 1.05]:
			box(stadium, Vector3(x, 0.128, side * 2.43), Vector3(0.035, 0.012, 1.09), white)
		for x in [-0.62, 0.62]:
			box(stadium, Vector3(x, 0.40, side * 3.04), Vector3(0.045, 0.54, 0.045), white)
			box(stadium, Vector3(x, 0.18, side * 3.19), Vector3(0.045, 0.08, 0.30), white)
		box(stadium, Vector3(0, 0.67, side * 3.04), Vector3(1.28, 0.045, 0.045), white)
	box(stadium, Vector3(0, 0.128, 0), Vector3(3.76, 0.012, 0.035), white)
	for i in range(24):
		var a := i * TAU / 24
		var b := (i + 1) * TAU / 24
		_flat_line(stadium, Vector3(cos(a) * 0.65, 0.133, sin(a) * 0.65), Vector3(cos(b) * 0.65, 0.133, sin(b) * 0.65), 0.035, white)
	# Split the near stand at its entrance. The deeper rear roof belongs to
	# the same slab and seating rows and can continue beyond the camera.
	for side in [-1, 1]:
		for row in range(3):
			var x: float = side * (2.20 + row * 0.38)
			var h := 0.25 + row * 0.19
			for section in [-1, 1]:
				box(stadium, Vector3(x, h / 2 + 0.09, section * 1.94), Vector3(0.38, h, 3.02), stone)
				box(stadium, Vector3(x, h + 0.12, section * 1.94), Vector3(0.35, 0.06, 2.92), Color("#4f8296") if side < 0 else Color("#be8565"))
				for seat in range(5):
					if (seat + row + section + side) % 3 == 0:
						continue
					Streetscape.person(self, stadium, Vector3(x, h + 0.14, section * 1.94 - 1.12 + seat * 0.53), Color("#8497a0") if row % 2 == 0 else Color("#ae9476"), true)
		for z in [-3.35, 3.35]:
			box(stadium, Vector3(side * 3.27, 0.31, z), Vector3(0.15, 0.48, 0.58), stone)
			box(stadium, Vector3(side * 3.28, 0.84, z), Vector3(0.07, 1.50, 0.07), Color("#748987"))
			box(stadium, Vector3(side * 3.28, 1.57, z), Vector3(0.45, 0.18, 0.16), white)
	for z in [-2.98, -1.05, 1.05, 2.98]:
		box(stadium, Vector3(3.28, 0.91, z), Vector3(0.11, 1.46, 0.11), Color("#6b8488"))
		box(stadium, Vector3(2.87, 1.54, z), Vector3(0.89, 0.11, 0.12), stone)
	box(stadium, Vector3(2.86, 1.67, 0), Vector3(1.38, 0.14, 6.96), Color("#557d86"))
	for z in [-3.20, -1.62, 0, 1.62, 3.20]:
		box(stadium, Vector3(2.86, 1.75, z), Vector3(1.38, 0.045, 0.08), Color("#9ab5b4"))
	for row in range(3):
		box(stadium, Vector3(-2.95 + row * 0.27, 0.10 + row * 0.08, 0), Vector3(0.27, 0.12 + row * 0.16, 0.88), stone.lightened(0.2))

func _flat_patch(points: PackedVector2Array, height: float, color: Color) -> MeshInstance3D:
	var indices := Geometry2D.triangulate_polygon(points)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, indices.size(), 3):
		var a := Vector3(points[indices[i]].x, height, points[indices[i]].y)
		var b := Vector3(points[indices[i + 1]].x, height, points[indices[i + 1]].y)
		var c := Vector3(points[indices[i + 2]].x, height, points[indices[i + 2]].y)
		if (c - a).cross(b - a).y > 0:
			_triangle(surface, a, b, c)
		else:
			_triangle(surface, a, c, b)
	return _mesh(self, Vector3.ZERO, surface.commit(), _material(color))

func _palm(position: Vector3, height: float) -> void:
	_shadow(self, position + Vector3(0.10, 0.05, 0.12), Vector2(1.6, 1.4))
	for segment in range(5):
		var y := height * (segment + 0.5) / 5.0
		var width := 0.18 - segment * 0.018
		var trunk := box(self, position + Vector3(segment * 0.035, y, -segment * 0.025), Vector3(width, height / 5.0 + 0.025, width), Color("#b49c76").darkened(segment * 0.025))
		trunk.rotation_degrees.z = -5
	var crown := position + Vector3(0.15, height, -0.10)
	for i in range(7):
		var angle := i * TAU / 7.0
		var direction := Vector3(sin(angle), 0, cos(angle))
		var frond := rounded(self, crown + direction * 0.31, Vector3(0.19, 0.11, 0.82), Color("#5f9c67").lightened(0.05 * (i % 3)), 0.04)
		frond.rotation.y = angle
		frond.rotation.x = 12
		rounded(self, crown + direction * 0.67 - Vector3.UP * 0.09, Vector3(0.15, 0.105, 0.33), Color("#77b77b"), 0.035).rotation.y = angle
	_ellipsoid(self, crown + Vector3(0, 0.10, 0), Vector3(0.30, 0.22, 0.30), Color("#557f50"))

func _coastal_beach() -> void:
	var sand := PackedVector2Array([Vector2(6.2,-WORLD_EXTENT),Vector2(6.2,-14.3),Vector2(6.6,-10.7),Vector2(6.3,-8.8),Vector2(6.8,-6.5),Vector2(8.2,-5.20),Vector2(11.4,-5.0),Vector2(14.0,-5.55),Vector2(WORLD_EXTENT,-5.4),Vector2(WORLD_EXTENT,-WORLD_EXTENT)])
	var shallow := PackedVector2Array([Vector2(8.45,-WORLD_EXTENT),Vector2(8.45,-14.4),Vector2(9.05,-11.2),Vector2(8.65,-9.25),Vector2(9.5,-7.6),Vector2(11.05,-7.0),Vector2(14.0,-7.3),Vector2(WORLD_EXTENT,-7.10),Vector2(WORLD_EXTENT,-WORLD_EXTENT)])
	var ocean := PackedVector2Array([Vector2(9.55,-WORLD_EXTENT),Vector2(9.55,-14.4),Vector2(10.1,-11.5),Vector2(9.75,-9.65),Vector2(10.45,-8.6),Vector2(11.6,-8.05),Vector2(14.2,-8.35),Vector2(WORLD_EXTENT,-8.1),Vector2(WORLD_EXTENT,-WORLD_EXTENT)])
	_flat_patch(sand, 0.018, Color("#f0d69c"))
	_flat_patch(shallow, 0.025, Color("#9ed8d1"))
	_flat_patch(ocean, 0.032, Color("#60b5c9"))
	for i in range(shallow.size() - 2):
		var a := shallow[i].lerp(shallow[i + 1], 0.10)
		var b := shallow[i].lerp(shallow[i + 1], 0.88)
		_flat_line(self, Vector3(a.x, 0.045, a.y), Vector3(b.x, 0.045, b.y), 0.085, Color("#eef3d7"))
	var random := RandomNumberGenerator.new()
	random.seed = 8187
	for i in range(42):
		var spot := Vector2(random.randf_range(9.5, 19.0), random.randf_range(-17.0, -8.0))
		if Geometry2D.is_point_in_polygon(spot, ocean) and _visible_scenery(Vector3(spot.x, 0, spot.y)):
			box(self, Vector3(spot.x, 0.045, spot.y), Vector3(random.randf_range(0.40, 1.1), 0.015, 0.065), Color("#a7dfe1") if i % 3 == 0 else Color("#83c6d4"))
	# Keep the scenic objects on dry sand, including the colorful umbrellas.
	var colors := [Color("#e58a60"), Color("#6caeb5"), Color("#ebba62")]
	var spots := [Vector3(7.35, 0.04, -8.05), Vector3(7.55, 0.04, -10.6), Vector3(9.35, 0.04, -6.15), Vector3(11.6, 0.04, -6.15)]
	for i in range(spots.size()):
		var at: Vector3 = spots[i]
		_parasol(self, at, colors[i % 3])
		box(self, at + Vector3(0.28, 0.035, 0.48), Vector3(0.34, 0.035, 0.71), colors[(i + 1) % 3])
		box(self, at + Vector3(-0.33, 0.12, 0.35), Vector3(0.23, 0.19, 0.30), Color("#f3e5c0"))
	for at in [Vector3(6.85,0.035,-7.0), Vector3(6.85,0.035,-11.9), Vector3(9.9,0.035,-5.75), Vector3(13.0,0.035,-6.0)]:
		_palm(at, 1.52)
	# The boardwalk borders the beach next to the street, rather than
	# crossing the swimming area.
	box(self, Vector3(11.3, 0.10, -5.25), Vector3(4.7, 0.17, 0.56), Color("#bd9c75"))
	for i in range(12):
		box(self, Vector3(9.1 + i * 0.38, 0.199, -5.25), Vector3(0.027, 0.015, 0.54), Color("#a88968"))

func _cargo_container(parent: Node3D, at: Vector3, color: Color) -> void:
	rounded(parent, at + Vector3(0, 0.35, 0), Vector3(0.88, 0.67, 1.74), color, 0.045)
	for z in range(7):
		box(parent, at + Vector3(-0.45, 0.35, -0.75 + z * 0.25), Vector3(0.035, 0.59, 0.045), color.darkened(0.16))
	for x in [-0.22, 0.22]:
		box(parent, at + Vector3(x, 0.35, 0.885), Vector3(0.03, 0.56, 0.035), Color("#b1aa97"))
	box(parent, at + Vector3(0, 0.68, 0), Vector3(0.90, 0.045, 1.77), color.lightened(0.08))

func _weed(parent: Node3D, at: Vector3) -> void:
	for i in range(3):
		var stem := box(parent, at + Vector3((i - 1) * 0.11, 0.17, 0), Vector3(0.065, 0.30, 0.075), Color("#89925f"))
		stem.rotation_degrees.z = (i - 1) * 21

func _vacant_lot(position: Vector3) -> void:
	rounded(self, position + Vector3(0, 0.04, 0), Vector3(2.7, 0.08, 2.50), Color("#a49c90"), 0.05)
	for i in range(3):
		var from := position + Vector3(-1.05 + i * 0.70, 0.09, -0.92)
		_flat_line(self, from, from + Vector3(0.39, 0, 0.59), 0.028, Color("#746f67"))
		_flat_line(self, from + Vector3(0.39, 0, 0.59), from + Vector3(0.18, 0, 1.28), 0.028, Color("#746f67"))
	for at in [Vector3(-0.9, 0.07, 0.9), Vector3(0.9, 0.07, -0.9), Vector3(1.0, 0.07, 0.70)]:
		_weed(self, position + at)
	for x in [-0.95, -0.39, 0.18, 0.95]:
		box(self, position + Vector3(x, 0.30, -1.14), Vector3(0.085, 0.54, 0.085), Color("#8b8270"))
	box(self, position + Vector3(-0.40, 0.34, -1.14), Vector3(1.20, 0.09, 0.055), Color("#a09079"))

func _salvage_yard(position: Vector3) -> void:
	_vacant_lot(position)
	for i in range(3):
		var car := position + Vector3(-0.80 + i * 0.79, 0.18, -0.13 + (i % 2) * 0.12)
		var color: Color = [Color("#a99075"), Color("#879692"), Color("#ae7e68")][i]
		rounded(self, car, Vector3(0.57, 0.22, 0.85), color, 0.04)
		rounded(self, car + Vector3(0, 0.18, -0.10), Vector3(0.42, 0.19, 0.43), color.lightened(0.10), 0.035)
		box(self, car + Vector3(0, 0.19, 0.14), Vector3(0.38, 0.09, 0.035), Color("#acae9c"))
	for i in range(3):
		_cylinder(self, position + Vector3(-0.82, 0.14 + i * 0.11, 0.86), 0.23, 0.10, Color("#6b706c"), 12)
	box(self, position + Vector3(0.83, 0.20, 0.82), Vector3(0.47, 0.30, 0.46), Color("#a58a69"))

func _freight_depot(position: Vector3) -> void:
	var depot := Node3D.new()
	depot.position = position
	add_child(depot)
	_shadow(depot, Vector3(0.22, 0.05, 0.18), Vector2(5.0, 3.5))
	rounded(depot, Vector3(0, 0.055, 0), Vector3(4.55, 0.12, 2.58), Color("#a8a090"), 0.075)
	rounded(depot, Vector3(0, 0.82, -0.20), Vector3(4.12, 1.36, 1.83), Color("#aa7d6a"), 0.045)
	for i in range(12):
		box(depot, Vector3(-1.93 + i * 0.35, 1.58, -0.20), Vector3(0.35, 0.15, 2.05), Color("#7d8581") if i % 4 != 0 else Color("#a38b75"))
	for x in [-1.35, 0.0, 1.35]:
		box(depot, Vector3(x, 0.52, 0.75), Vector3(1.05, 0.90, 0.06), Color("#6e7974"))
		for line in range(5):
			box(depot, Vector3(x, 0.15 + line * 0.18, 0.80), Vector3(1.03, 0.035, 0.03), Color("#9b9e93"))
		box(depot, Vector3(x, 1.22, 0.76), Vector3(0.52, 0.24, 0.05), Color("#67736e"))
	box(depot, Vector3(0, 1.78, -0.20), Vector3(2.85, 0.22, 0.72), Color("#958a7c"))
	_roof_sign(depot, Vector3(0, 1.91, -0.20), "FREIGHT DEPOT", Color("#e7d7b9"), 0.008)
	for x in [-1.65, 1.54]:
		box(depot, Vector3(x, 0.23, 1.02), Vector3(0.46, 0.25, 0.29), Color("#947c61"))

func _harbor_crane(position: Vector3) -> void:
	var crane := Node3D.new()
	crane.position = position
	add_child(crane)
	rounded(crane, Vector3(0, 0.045, 0), Vector3(3.05, 0.10, 2.42), Color("#b7b9a6"), 0.055)
	_cargo_container(crane, Vector3(-0.76, 0.10, 0), Color("#c68d62"))
	_cargo_container(crane, Vector3(0.40, 0.10, 0.25), Color("#7d9fa4"))
	var steel := Color("#dbb56a")
	for x in [-1.26, 1.25]:
		box(crane, Vector3(x, 0.98, -0.73), Vector3(0.15, 1.85, 0.15), steel)
		box(crane, Vector3(x, 0.19, -0.73), Vector3(0.45, 0.26, 0.47), Color("#8f9990"))
	box(crane, Vector3(0, 1.92, -0.73), Vector3(2.68, 0.18, 0.18), steel)
	box(crane, Vector3(0.42, 2.02, -0.73), Vector3(0.36, 0.17, 0.30), Color("#a18d66"))
	box(crane, Vector3(0.42, 1.50, -0.73), Vector3(0.035, 0.88, 0.035), Color("#6f766c"))
	box(crane, Vector3(0.42, 1.05, -0.73), Vector3(0.22, 0.10, 0.17), Color("#806f57"))

func _add_lamps() -> void:
	# Lamps are outside the actual curb and use compact voxel fixtures.
	for crossing in range(board.crossing_count()):
		if board.is_circle(crossing) or crossing in board.gate_crossings or board.automatic_crossing(crossing):
			continue
		if board.multi_lane():
			var center := board.centers[crossing]
			var gate := board.local_gate(crossing)
			var lamp_x := 3.45 if gate != null and gate.kind == "walk" else 2.05
			for side in [-1, 1]:
				var position := center + Vector3(side * lamp_x, 0, -side * 2.05)
				if _clear_of_roads(position, 1.03):
					_street_lamp(position)
		elif board.roads[0].route != null:
			var corners := board.crossing_corners(crossing, 1.38)
			for index in [0, 2]:
				var position := corners[index]
				if _clear_of_roads(position, 1.03):
					_street_lamp(position)
		else:
			var center := board.centers[crossing]
			for side in [-1, 1]:
				_street_lamp(center + Vector3(side * 1.38, 0, -side * 1.38))

func _street_lamp(position: Vector3, parent: Node3D = null) -> void:
	lamp_positions.append(position)
	var root := self if parent == null else parent
	var local := position if parent == null else Vector3.ZERO
	var pole := Color("#506c6b")
	box(root, local + Vector3(0, 0.11, 0), Vector3(0.22, 0.20, 0.22), pole)
	box(root, local + Vector3(0, 0.62, 0), Vector3(0.09, 1.05, 0.09), pole)
	rounded(root, local + Vector3(0, 1.19, 0), Vector3(0.25, 0.25, 0.25), Color("#fff0c3"), 0.035).set_meta("weather_surface", TownConditions.Surface.LAMP)
	box(root, local + Vector3(0, 1.34, 0), Vector3(0.30, 0.07, 0.30), pole)

func _reeds(position: Vector3) -> void:
	for i in range(3):
		var at := position + Vector3(i * 0.14 - 0.14, 0, 0)
		box(self, at + Vector3(0, 0.17, 0), Vector3(0.07, 0.36, 0.07), Color("#73985c"))
		box(self, at + Vector3(0, 0.38, 0), Vector3(0.12, 0.12, 0.12), Color("#b49b6b"))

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

func _bench(pos: Vector3) -> void:
	_shadow(self, pos + Vector3(0.12, 0.058, 0.16), Vector2(1.4, 0.9))
	for x in [-0.38, 0.38]:
		box(self, pos + Vector3(x, 0.18, 0), Vector3(0.10, 0.36, 0.36), Color("#637c76"))
	for z in [-0.14, 0.0, 0.14]:
		rounded(self, pos + Vector3(0, 0.35, z), Vector3(1.02, 0.10, 0.12), Color("#bc885e"), 0.025)
	rounded(self, pos + Vector3(0, 0.56, 0.18), Vector3(1.02, 0.20, 0.09), Color("#bc885e"), 0.025)

func _weather_surface(part: MeshInstance3D, color: Color) -> int:
	if part.has_meta("weather_surface"):
		return int(part.get_meta("weather_surface"))
	if color == ROAD:
		return TownConditions.Surface.ASPHALT
	if color == pavement_color or color == PAVING or color == Color("#e4d4b5"):
		return TownConditions.Surface.PAVING
	if color == ground_color or color == Color("#8eb681"):
		return TownConditions.Surface.GROUND
	if color in tree_colors:
		return TownConditions.Surface.FOLIAGE
	if color == Color("#ead0a0") or color == Color("#f0d69c"):
		return TownConditions.Surface.SAND
	if color == PAINT or color == CURB:
		return TownConditions.Surface.MARKING
	if color in WATER_COLORS:
		return TownConditions.Surface.WATER
	if color in WINDOW_COLORS:
		return TownConditions.Surface.WINDOW
	return TownConditions.Surface.SCENERY

func _colored_batch(parent: Node3D, nodes: Array[MeshInstance3D], bake_light := false) -> MeshInstance3D:
	var light := DistrictLight.new() if bake_light else null
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in nodes:
		var material := part.material_override as StandardMaterial3D
		var surface_kind := _weather_surface(part, material.albedo_color)
		var has_sides := part.has_meta("lane_sides")
		var local := parent.global_transform.affine_inverse() * part.global_transform
		if light:
			light.stamp(part.mesh.get_aabb(),local,surface_kind,material.albedo_color)
		var normals_transform := local.basis.inverse().transposed()
		for number in range(part.mesh.get_surface_count()):
			var arrays := part.mesh.surface_get_arrays(number)
			var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			var sides: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if has_sides else PackedVector2Array()
			var count: int = indices.size() if indices != null and not indices.is_empty() else positions.size()
			for index in range(count):
				var vertex: int = indices[index] if indices != null and not indices.is_empty() else index
				surface.set_color(material.albedo_color)
				surface.set_uv(Vector2(surface_kind, sides[vertex].y if has_sides else 0.0))
				surface.set_normal((normals_transform * normals[vertex]).normalized() if not normals.is_empty() else Vector3.UP)
				surface.add_vertex(local * positions[vertex])
		part.visible = false
		part.queue_free()
	if light: district_mask = light.texture()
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
	_colored_batch(self, solid, true).name = "TownScenery"
	_uniform_batch(self, shadows, shadow_material).name = "TownShadows"

func _make_vehicle_template(units: int, style: String) -> ArrayMesh:
	var length := units * Traffic.UNIT - Traffic.GAP
	var rig := Node3D.new()
	add_child(rig)
	rounded(rig, Vector3(0, 0.14, 0), Vector3(0.65, 0.20, length - 0.05), TIRES)
	rounded(rig, Vector3(0, 0.29, 0), Vector3(0.67, 0.31, length), BODY_SLOT, 0.044)
	if not style.is_empty():
		TourFleet.build(self,rig,style,length)
	elif units == 1:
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
		rounded(rig, Vector3(x, 0.28, -length / 2.0 - 0.008), Vector3(0.14, 0.08, 0.032), Color("#fff1bc"), 0.01).set_meta("weather_surface", TownConditions.Surface.HEADLIGHT)
		rounded(rig, Vector3(x, 0.27, length / 2.0 + 0.008), Vector3(0.14, 0.085, 0.032), BRAKE_SLOT, 0.01).set_meta("weather_surface", TownConditions.Surface.TAILLIGHT)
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

# Release exports prepare the shared geometry and palette indices offline.
# Procedural runs can still create a missing style from the same source.
func _prepare_body(units: int, style: String) -> void:
	var body := str(units) + style
	if not vehicle_templates.has(body):
		# Read back and classify marker vertices just once per body shape.
		var source := _make_vehicle_template(units,style).surface_get_arrays(0)
		var markers: PackedColorArray = source[Mesh.ARRAY_COLOR]
		var slots := [BODY_SLOT,TourFleet.TRIM,ROOF_SLOT,BRAKE_SLOT]
		var indices := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
		for i in markers.size():
			var slot := slots.find(markers[i])
			if slot >= 0: indices[slot].append(i)
		vehicle_templates[body] = {"arrays":source,"indices":indices}

# A separate box material used to trigger shader compilation the first
# time a beacon entered the camera. Batch each accessory like the cars.
func _service_mesh(tow: bool) -> ArrayMesh:
	if service_meshes.has(tow): return service_meshes[tow]
	var rig := Node3D.new()
	add_child(rig)
	var parts: Array[MeshInstance3D] = []
	if tow:
		parts.append(box(rig, Vector3(0, 0.68, -0.40), Vector3(0.37, 0.12, 0.17), Color("#efb94e")))
		var boom := box(rig, Vector3(0, 0.84, 0.16), Vector3(0.14, 0.13, 0.80), Color("#596971"))
		boom.rotation.x = -0.25
		parts.append(boom)
		parts.append(box(rig, Vector3(0, 0.66, 0.54), Vector3(0.08, 0.30, 0.08), Color("#d8dde0")))
	else:
		parts.append(box(rig, Vector3(0, 0.66, 0), Vector3(0.42, 0.10, 0.18), Color("#f4efda")))
		parts.append(box(rig, Vector3(-0.12, 0.72, 0), Vector3(0.16, 0.09, 0.18), Color("#3982ee")))
		parts.append(box(rig, Vector3(0.12, 0.72, 0), Vector3(0.16, 0.09, 0.18), Color("#ef8364")))
	service_meshes[tow] = _colored_batch(rig, parts).mesh
	rig.queue_free()
	return service_meshes[tow]

func bake_vehicle_library() -> Error:
	for units in [1, 2]:
		_prepare_body(units, "")
	for fleet: Array in TourFleet.FLEETS.values():
		_prepare_body(1, fleet[0])
		_prepare_body(2, fleet[3])
	for livery: Array in DriveRecords.Passport.LIVERIES:
		_prepare_body(1, livery[0])
	var library := Resource.new()
	library.set_meta("templates", vehicle_templates)
	_service_mesh(false)
	_service_mesh(true)
	library.set_meta("service_meshes", service_meshes)
	return ResourceSaver.save(library, VEHICLE_LIBRARY, ResourceSaver.FLAG_COMPRESS)

func _vehicle_mesh(units: int, tint: Color, stopped: bool, livery: Array = []) -> ArrayMesh:
	var style := ""
	var trim := tint
	if not livery.is_empty():
		style = livery[0]
		tint = Color(livery[1])
		trim = Color(livery[2])
	var body := str(units) + style
	var key := "%s:%s:%s:%d" % [body, tint.to_html(), trim.to_html(), int(stopped)]
	if vehicle_variants.has(key):
		return vehicle_variants[key]
	if vehicle_templates.is_empty() and ResourceLoader.exists(VEHICLE_LIBRARY):
		var library := load(VEHICLE_LIBRARY)
		vehicle_templates = library.get_meta("templates")
		service_meshes = library.get_meta("service_meshes", {})
	_prepare_body(units, style)
	var template: Dictionary = vehicle_templates[body]
	var arrays: Array = template.arrays.duplicate()
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR].duplicate()
	var paint := [tint,trim,tint.lightened(0.2),BRAKE_ON if stopped else BRAKE_OFF]
	for slot in paint.size():
		for index in template.indices[slot]:
			colors[index] = paint[slot]
	arrays[Mesh.ARRAY_COLOR] = colors
	var variant := ArrayMesh.new()
	variant.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	vehicle_variants[key] = variant
	return variant

func _glow_batch(count: int, color: Color) -> MultiMeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = plane
	instances.instance_count = count
	instances.visible_instance_count = 0
	var material := StandardMaterial3D.new()
	material.albedo_texture = shadow_material.albedo_texture
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = instances
	batch.material_override = material
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	return batch

func _make_atmosphere() -> void:
	for item: Node in find_children("*", "MeshInstance3D", true, false):
		var part := item as MeshInstance3D
		if part.visible and part.material_override == vertex_material:
			town_solids.append(part)
			if part.name == "TownScenery":
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	atmosphere_material = ShaderMaterial.new()
	atmosphere_material.shader = WEATHER_SHADER
	atmosphere_material.set_shader_parameter("district",district_mask)
	atmosphere_material.set_shader_parameter("district_scale",1.0 / DistrictLight.SPAN)
	atmosphere_material.set_shader_parameter("skyline_height",DistrictLight.HEIGHT)
	if span_bridge:
		var cut := span_bridge.channel
		atmosphere_material.set_shader_parameter("channel",Vector4(cut.position.x,cut.position.y,cut.end.x,cut.end.y))
	if board != null:
		if _has_river():
			atmosphere_material.set_shader_parameter("banks",Vector2(_river_center(),_river_half()))
		elif not board.tour.is_empty() and board.tour.water != null and board.tour.feature != "palm":
			atmosphere_material.set_shader_parameter("banks",Vector2(float(board.tour.water),-1.0))
		elif board.level == 7:
			atmosphere_material.set_shader_parameter("banks",Vector2(0,-2))
		if not board.tour.is_empty() and board.tour.kind in ["city","terminal","works","shops"]:
			atmosphere_material.set_shader_parameter("urban",true)
	vehicle_weather_material = ShaderMaterial.new()
	vehicle_weather_material.shader = WEATHER_SHADER
	vehicle_weather_material.set_shader_parameter("vehicle", true)
	lamp_glows = _glow_batch(lamp_positions.size(), Color(1.0, 0.73, 0.36, 0.30))
	lamp_glows.name = "StreetLightPools"
	for i in range(lamp_positions.size()):
		lamp_glows.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(2.65, 1.0, 2.65)), lamp_positions[i] + Vector3.UP * 0.101))
	headlights = _glow_batch(32, Color(1.0, 0.88, 0.64, 0.25))
	headlights.name = "HeadlightPools"

func set_conditions(time_choice: int, weather_choice: int) -> void:
	time_of_day = time_choice
	weather = weather_choice
	var lighting := TownConditions.lighting(time_of_day, weather)
	environment.ambient_light_color = lighting.ambient
	environment.ambient_light_energy = lighting.fill
	sun.rotation_degrees = lighting.angle
	sun.light_color = lighting.sun
	sun.light_energy = lighting.energy
	# Compatibility adds light in sRGB. Protect the pale paving and
	# sun-facing facades from clipping without dimming night traffic.
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		sun.light_energy *= 0.73 if time_choice == TownConditions.TimeOfDay.NIGHT else 0.48
		environment.ambient_light_energy *= 0.80 if time_choice == TownConditions.TimeOfDay.NIGHT else 0.91
	var snow := 1.0 if weather == TownConditions.Weather.SNOW else 0.0
	var wet := 1.0 if weather == TownConditions.Weather.RAIN else 0.0
	var cloud := 0.0 if weather == TownConditions.Weather.CLEAR else 1.0
	var lamp_strength: float = lighting.lamps
	environment.background_color = ground_color.lerp(Color("#dce9f3"), snow * 0.9).lerp(Color("#283e5c"), 0.68 if time_of_day == TownConditions.TimeOfDay.NIGHT else 0.0)
	shadow_material.albedo_color = Color(0.10, 0.18, 0.18, 0.52 if cloud == 0.0 and lamp_strength < 0.5 else 0.28)
	for material in [atmosphere_material, vehicle_weather_material]:
		material.set_shader_parameter("snow", snow)
		material.set_shader_parameter("wet", wet)
		material.set_shader_parameter("cloud", cloud)
		material.set_shader_parameter("lamps", lamp_strength)
	sun.shadow_opacity = lerpf(0.85, 0.38, cloud)
	var shaded := snow > 0.0 or wet > 0.0 or cloud > 0.0 or lamp_strength > 0.0
	var current: Material = atmosphere_material
	active_vehicle_material = vehicle_weather_material if shaded else vertex_material
	for obstacle in tour_obstacles.values():
		if obstacle is Scramble:
			obstacle.material_override = active_vehicle_material
	for part in town_solids:
		part.material_override = current
	for collection in [vehicles.values(), departing, pool[1], pool[2]]:
		for node: CarVisual in collection:
			node.solid.material_override = active_vehicle_material
			if node.police_marker: node.police_marker.material_override = active_vehicle_material
			if node.tow_marker: node.tow_marker.material_override = active_vehicle_material
	lights_on = lamp_strength >= 0.2
	var street_material := lamp_glows.material_override as StandardMaterial3D
	street_material.albedo_color.a = lamp_strength * 0.28
	lamp_glows.multimesh.visible_instance_count = lamp_positions.size() if lights_on else 0
	var headlight_material := headlights.material_override as StandardMaterial3D
	headlight_material.albedo_color.a = lamp_strength * 0.22
	# Dispatch scenes have their own vehicles and no road shadow batch.
	if not lights_on or vehicle_shadows == null:
		headlights.multimesh.visible_instance_count = 0
	else:
		_update_vehicle_lighting()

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

func _update_vehicle_lighting() -> void:
	var instances := vehicle_shadows.multimesh
	var beams := headlights.multimesh
	var total := active_cars.size() + departing.size()
	if total > instances.instance_count:
		instances.instance_count = maxi(total, instances.instance_count * 2)
	if lights_on and total > beams.instance_count:
		beams.instance_count = maxi(total, beams.instance_count * 2)
	var index := 0
	for collection in [active_cars, departing]:
		for node: CarVisual in collection:
			var pose := node.transform
			instances.set_instance_transform(index, pose * node.local_shadow)
			if lights_on: beams.set_instance_transform(index, pose * node.local_beam)
			index += 1
	instances.visible_instance_count = total
	if lights_on: beams.visible_instance_count = total

func _vehicle(car: Traffic.Vehicle) -> CarVisual:
	var node: CarVisual
	var livery := [] if board.tour.is_empty() else TourFleet.vehicle(board.tour.name,car.units,car.id,car.local_service)
	match car.role:
		"ambulance": livery = ["shuttle" if car.units==2 else "wagon","fff9e8","ec3d39"]
		"fire": livery = ["shuttle" if car.units==2 else "wagon","dd3930","ffe3ae"]
		"school": livery = ["bus","ffc125","2a3237"]
		"double": livery = ["double","e33836","ffe4bb"]
		"delivery": livery = ["shuttle","c47e4e","f3d5ab"]
		"taxi": livery = ["cab","ffd322","20694c"]
		_:
			if not car.local_service and car.units==1 and car.id%5==1 and board.city.regional_ride!="":
				livery = DriveRecords.Passport.LIVERIES[DriveRecords.Passport.RIDES.find(board.city.regional_ride)]
	var beacon := car.service==1 or car.role in ["ambulance","fire"]
	if not pool[car.units].is_empty():
		node = pool[car.units].pop_back()
		node.visible = true
	else:
		node = CarVisual.new()
		node.units = car.units
		add_child(node)
		node.rig = Node3D.new()
		node.add_child(node.rig)
		node.solid = _mesh(node.rig, Vector3.ZERO, null, active_vehicle_material)
	node.solid.material_override = active_vehicle_material
	node.lane = car.lane
	node.length = car.length
	node.local_shadow = Transform3D(Basis.from_scale(Vector3(0.96, 1, node.length + 0.42)), Vector3(0.035, -0.009, 0.045))
	node.local_beam = Transform3D(Basis.from_scale(Vector3(0.88, 1.0, 1.55)), Vector3(0, -0.004, -node.length / 2.0 - 0.47))
	node.tint = car.tint
	if board.city.seasonal_color >= 0 and car.role.is_empty() and car.id%3==0 and car.service==0:
		node.tint = DriveRecords.Passport.COLORS[board.city.seasonal_color]
		livery = ["sport" if car.units==1 else "shuttle",node.tint.to_html(false),"fff7da"]
	node.livery = livery
	node.exit_offset = 0.0
	node.rotation = Vector3(0, [0.0, -PI / 2.0, PI / 2.0, PI][board.roads[car.lane].direction], 0)
	node.last_speed = car.speed
	node.pitch = 0.0
	node.rig.rotation.x = 0.0
	node.stopped = car.speed < 0.2
	_set_brake(node, node.stopped)
	if beacon and node.police_marker == null:
		node.police_marker = _mesh(node.rig, Vector3.ZERO, _service_mesh(false), active_vehicle_material)
	if car.service == 2 and node.tow_marker == null:
		node.tow_marker = _mesh(node.rig, Vector3.ZERO, _service_mesh(true), active_vehicle_material)
	if node.police_marker != null:
		node.police_marker.visible = beacon
	if node.tow_marker != null:
		node.tow_marker.visible = car.service == 2
	return node

func _set_brake(node: CarVisual, stopped: bool) -> void:
	node.solid.mesh = _vehicle_mesh(node.units, node.tint, stopped,node.livery)

func sync(model: Traffic, alpha: float, reduced_motion: bool = false, delta: float = 0.0) -> void:
	if model.city.mode != "preview": road_arrows.sync(model)
	var stamp := 0 if reduced_motion else model.tick/3
	if stamp != drift_frame:
		drift_frame = stamp
		atmosphere_material.set_shader_parameter("drift",stamp*0.05)
	if activity: activity.sync(self,model,reduced_motion)
	if weather==TownConditions.Weather.SNOW:
		atmosphere_material.set_shader_parameter("snow",0.26+0.74*smoothstep(0.0,2700.0,model.tick))
	if time_of_day==TownConditions.TimeOfDay.SUNSET:
		atmosphere_material.set_shader_parameter("lamps",0.22+0.68*smoothstep(0.0,2400.0,model.tick))
	var reflections_used := 0
	_sync_gate(model, reduced_motion)
	frame_id += 1
	active_cars.clear()
	for lane in toll_arms.size():
		var owner := model.owners[Traffic.MERGE_CROSSING]
		var raised: bool = owner != null and owner.lane == lane
		toll_arms[lane].rotation.z = (1.45 if lane == 1 else -1.45) if raised else 0.0
	for lane in range(model.lane_count()):
		for car: Traffic.Vehicle in model.lanes[lane]:
			if not vehicles.has(car.id):
				vehicles[car.id] = _vehicle(car)
			var node: CarVisual = vehicles[car.id]
			node.last_frame = frame_id
			active_cars.append(node)
			if node.lane != lane:
				node.lane = lane
				node.rotation = Vector3(0, [0.0, -PI / 2.0, PI / 2.0, PI][model.roads[lane].direction], 0)
			var front := lerpf(car.previous, car.front, alpha)
			# Meet the simulated bumper at the queue boundary with matching
			# speed. The same monotone mapping keeps following cars behind.
			if car.segment == Traffic.INCOMING_SEGMENT and entry_extensions[lane] > 0:
				var remaining := (model.entrance_boundary(lane) - front) / model.entry_length(lane)
				front -= entry_extensions[lane] * remaining * remaining
			var progress := front - car.length / 2.0
			node.position = model.world(lane, progress)
			node.position.y += 0.10
			if model.roads[lane].turn != null or model.roads[lane].bend != null or model.roads[lane].route != null:
				var heading := model.heading_at(lane, progress)
				node.rotation.y = atan2(-heading.x, -heading.z)
				node.rotation.x = asin(heading.y)
			if weather==TownConditions.Weather.RAIN and reflections_used<48:
				var shine := node.position + Vector3.DOWN*0.003 + Vector3(0.15,0,0.18)
				var basis := Basis(Vector3.UP,node.rotation.y)*Basis.from_scale(Vector3(0.75,1.0,car.length+0.84))
				reflections.multimesh.set_instance_transform(reflections_used,Transform3D(basis,shine))
				reflections_used += 1
			var stopped := car.speed < 0.2
			if node.stopped != stopped:
				node.stopped = stopped
				_set_brake(node, stopped)
			var pitch := clampf((node.last_speed - car.speed) * 0.35, -0.075, 0.075)
			node.pitch = lerpf(node.pitch, pitch, 0.24)
			node.rig.rotation.x = 0.0 if reduced_motion else node.pitch
			node.last_speed = car.speed
	reflections.multimesh.visible_instance_count = reflections_used
	retired_ids.clear()
	for id in vehicles:
		var node: CarVisual = vehicles[id]
		if node.last_frame != frame_id:
			if delta > 0.0 and model.started:
				var curve := exit_paths[node.lane]
				node.exit_offset = curve.get_closest_offset(node.position)
				node.rig.rotation.x = 0.0
				departing.append(node)
			else:
				_retire_vehicle(node)
			retired_ids.append(id)
	for id in retired_ids: vehicles.erase(id)
	if delta > 0.0:
		_advance_departures(delta)
	_update_vehicle_lighting()

func clear_vehicles() -> void:
	active_cars.clear()
	for node: CarVisual in vehicles.values():
		_retire_vehicle(node)
	for node in departing:
		_retire_vehicle(node)
	vehicles.clear()
	departing.clear()
	vehicle_shadows.multimesh.visible_instance_count = 0
	if headlights != null:
		headlights.multimesh.visible_instance_count = 0
