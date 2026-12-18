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
const TOWN_FONT := preload("res://assets/Nunito-Black.ttf")

class CarVisual:
	extends Node3D
	var rig: Node3D
	var body: MeshInstance3D
	var roof: MeshInstance3D
	var brake_l: MeshInstance3D
	var brake_r: MeshInstance3D
	var stopped := false
	var units: int
	var last_speed := 0.0
	var pitch := 0.0

var materials: Dictionary = {}
var meshes: Dictionary = {}
var vehicles: Dictionary = {}
var pool: Dictionary = {1: [], 2: []}
var camera: Camera3D
var board: Traffic
var shadow_material: StandardMaterial3D
var vertex_material: StandardMaterial3D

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
	_make_shadow_material()
	vertex_material = StandardMaterial3D.new()
	vertex_material.vertex_color_use_as_albedo = true
	vertex_material.vertex_color_is_srgb = true
	vertex_material.roughness = 0.8
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = GRASS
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
	camera.current = true

	box(self, Vector3(0, -0.22, 0), Vector3(48, 0.40, 48), GRASS.darkened(0.10))
	_build_streets()
	_decorate()
	_batch_static()

func fit_board(viewport: Vector2, top: float, bottom: float) -> void:
	var right := camera.global_basis.x
	var up := camera.global_basis.y
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for lane in range(board.lane_count()):
		var travel: Vector3 = Traffic.DIRECTIONS[board.roads[lane].direction]
		var across := travel.cross(Vector3.UP)
		for progress in [board.stop_for(lane) - Traffic.CAPACITY * Traffic.UNIT - 0.3, board.exit_for(lane) + 0.45]:
			for side in [-1, 1]:
				var point: Vector3 = board.world(lane, progress) + across * 1.45 * side
				var projected := Vector2(point.dot(right), point.dot(up))
				minimum = minimum.min(projected)
				maximum = maximum.max(projected)
	var span := maximum - minimum
	camera.size = maxf(span.x * viewport.y / maxf(1.0, viewport.x - 38.0), span.y * viewport.y / maxf(1.0, viewport.y - top - bottom))
	var center := (minimum + maximum) / 2.0
	var offset := (top - bottom) * 0.5 * camera.size / viewport.y
	var target := right * center.x + up * (center.y + offset)
	camera.position = target + camera.global_basis.z * 36.0

func _build_streets() -> void:
	for lane in range(board.lane_count()):
		var road := board.roads[lane]
		var direction: Vector3 = Traffic.DIRECTIONS[road.direction]
		var normal := direction.cross(Vector3.UP)
		var start := board.stop_for(lane) - Traffic.CAPACITY * Traffic.UNIT - 0.45
		var finish := board.exit_for(lane) + 0.7
		var length := finish - start
		var middle := board.world(lane, (start + finish) / 2.0)
		var horizontal := absf(direction.x) > 0.5
		var pavement := Vector3(length, 0.10, 2.13) if horizontal else Vector3(2.13, 0.10, length)
		var asphalt := Vector3(length, 0.06, 1.56) if horizontal else Vector3(1.56, 0.06, length)
		box(self, middle, pavement, PAVING)
		box(self, middle + Vector3(0, 0.05, 0), asphalt, ROAD)
		# Curbs stop at every junction, keeping the intersection surface open.
		for side in [-1, 1]:
			var cursor := start
			for stop in road.stops:
				_road_curb(lane, cursor, stop + Traffic.CROSS_HALF - 1.12, normal * side * 0.96, horizontal)
				cursor = stop + Traffic.CROSS_HALF + 1.12
			_road_curb(lane, cursor, finish, normal * side * 0.96, horizontal)
		for segment in range(board.segment_count(lane)):
			var stop := board.stop_for(lane, segment)
			var paint := Vector3(0.075, 0.014, 1.25) if horizontal else Vector3(1.25, 0.014, 0.075)
			box(self, board.world(lane, stop) + Vector3(0, 0.09, 0), paint, PAINT)
			for i in range(1, Traffic.CAPACITY + 1):
				for side in [-1, 1]:
					var mark: Vector3 = board.world(lane, stop - i * Traffic.UNIT) + normal * side * 0.65
					var dash := Vector3(0.045, 0.014, 0.20) if horizontal else Vector3(0.20, 0.014, 0.045)
					box(self, mark + Vector3(0, 0.09, 0), dash, PAINT)
			# Painted arrow near the approach tail reinforces road travel direction.
			var arrow := board.world(lane, stop - 3.55) + Vector3(0, 0.091, 0)
			var stem := box(self, arrow, Vector3(0.10, 0.013, 0.45), PAINT)
			stem.rotation.y = [0.0, -PI / 2, PI / 2, PI][road.direction]
			for side in [-1, 1]:
				var tip := box(self, arrow + direction * 0.17 + normal * side * 0.10, Vector3(0.085, 0.013, 0.30), PAINT)
				tip.rotation.y = stem.rotation.y + side * PI / 4.0
	for center in board.centers:
		box(self, center + Vector3(0, 0.058, 0), Vector3(1.68, 0.064, 1.68), ROAD)
		for x in [-1, 1]:
			for z in [-1, 1]:
				var corner := center + Vector3(x * 1.09, 0.18, z * 1.09)
				rounded(self, corner, Vector3(0.14, 0.32, 0.14), Color("#536f6d"), 0.035)
				box(self, corner + Vector3(0, 0.09, 0), Vector3(0.15, 0.08, 0.15), PAINT)

func _road_curb(lane: int, start: float, finish: float, offset: Vector3, horizontal: bool) -> void:
	if finish <= start:
		return
	var length := finish - start
	var center := board.world(lane, (start + finish) / 2.0) + offset + Vector3(0, 0.06, 0)
	var dimensions := Vector3(length, 0.06, 0.13) if horizontal else Vector3(0.13, 0.06, length)
	box(self, center, dimensions, CURB)

func _clear_of_roads(at: Vector3, margin: float) -> bool:
	for lane in range(board.lane_count()):
		var road := board.roads[lane]
		var direction: Vector3 = Traffic.DIRECTIONS[road.direction]
		var along := (at - road.origin).dot(direction)
		var nearest := board.world(lane, clampf(along, board.stop_for(lane) - Traffic.CAPACITY * Traffic.UNIT - 0.45, board.exit_for(lane) + 0.7))
		if at.distance_to(nearest) < margin:
			return false
	return true

func _decorate() -> void:
	# Scatter compact, original town pieces around the actual road geometry.
	# A separate scenery seed preserves stability while traffic changes.
	var random := RandomNumberGenerator.new()
	random.seed = 519 + board.level * 317
	var walls := [Color("#e4b77e"), Color("#cbd9aa"), Color("#b9d7c4"), Color("#e9bf8b"), Color("#d9ccd9")]
	var roofs := [Color("#c86f62"), Color("#699ca0"), Color("#a77b6f"), Color("#70958c"), Color("#ad8a9d")]
	var shops := ["CAFÉ", "BOOKS", "BAKERY", "MARKET", "POST", "FLORIST"]
	var shop_index := board.level
	var shops_left := 4
	for x in range(-12, 13, 3):
		for z in range(-12, 13, 3):
			var position := Vector3(x + random.randf_range(-0.22, 0.22), 0, z + random.randf_range(-0.22, 0.22))
			if not _clear_of_roads(position, 2.75):
				if _clear_of_roads(position, 1.78):
					_tree(position)
				continue
			var choice := random.randi_range(0, 4)
			if choice == 0 and shops_left > 0:
				_shop(position, walls[shop_index % walls.size()], roofs[shop_index % roofs.size()], shops[shop_index % shops.size()], 1.15)
				shop_index += 1
				shops_left -= 1
			elif choice <= 2:
				_cottage(position, walls[random.randi_range(0, 4)], roofs[random.randi_range(0, 4)])
			elif choice == 3:
				_tree(position)
				_bench(position + Vector3(0.8, 0, 0.65))
			else:
				_plaza(position)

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
	rounded(self, pos + Vector3(0, 0.90, 0), Vector3(0.91, 0.76, 0.87), Color("#4d995d"), 0.035)
	rounded(self, pos + Vector3(-0.20, 1.20, -0.18), Vector3(0.63, 0.49, 0.64), Color("#6bb66a"), 0.035)
	rounded(self, pos + Vector3(0.26, 0.73, 0.12), Vector3(0.55, 0.50, 0.55), Color("#75b970"), 0.025)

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

func _batch_vehicle(node: CarVisual) -> void:
	var solid: Array[MeshInstance3D] = []
	for item in node.rig.get_children():
		var part := item as MeshInstance3D
		if part != null and part != node.body and part != node.roof and part != node.brake_l and part != node.brake_r:
			solid.append(part)
	var key := "vehicle-%d-details" % node.units
	if meshes.has(key):
		for part in solid:
			part.queue_free()
		_mesh(node.rig, Vector3.ZERO, meshes[key], vertex_material)
	else:
		var detail := _colored_batch(node.rig, solid)
		meshes[key] = detail.mesh
	var lamps: Array[MeshInstance3D] = [node.brake_l, node.brake_r]
	var brake := _uniform_batch(node.rig, lamps, _material(BRAKE_OFF))
	node.brake_l = brake
	node.brake_r = brake

func _vehicle(car: Traffic.Vehicle) -> CarVisual:
	var node: CarVisual
	if not pool[car.units].is_empty():
		node = pool[car.units].pop_back()
		node.visible = true
	else:
		node = CarVisual.new()
		node.units = car.units
		add_child(node)
		var length := car.length
		_shadow(node, Vector3(0.035, -0.009, 0.045), Vector2(0.96, length + 0.42))
		node.rig = Node3D.new()
		node.add_child(node.rig)
		var rig := node.rig
		rounded(rig, Vector3(0, 0.14, 0), Vector3(0.65, 0.20, length - 0.05), TIRES)
		node.body = rounded(rig, Vector3(0, 0.29, 0), Vector3(0.67, 0.31, length), car.tint, 0.044)
		if car.units == 1:
			node.roof = rounded(rig, Vector3(0, 0.50, 0.035), Vector3(0.52, 0.24, length * 0.65), car.tint.lightened(0.22), 0.04)
			for z in [-0.19, 0.23]:
				rounded(rig, Vector3(0, 0.49, z), Vector3(0.46, 0.145, 0.053), GLASS.lightened(0.22), 0.02)
			for side in [-1, 1]:
				rounded(rig, Vector3(side * 0.258, 0.495, 0.02), Vector3(0.025, 0.13, 0.32), GLASS, 0.01)
		else:
			rounded(rig, Vector3(0, 0.51, -length * 0.31), Vector3(0.57, 0.36, 0.47), Color("#edd4b2"), 0.075)
			rounded(rig, Vector3(0, 0.56, -length * 0.46), Vector3(0.47, 0.18, 0.035), GLASS.lightened(0.28), 0.014)
			node.roof = rounded(rig, Vector3(0, 0.52, 0.24), Vector3(0.66, 0.43, 0.91), Color("#fbecd0"), 0.075)
			# Cargo on the roof makes a two-space bakery van unmistakable.
			_ellipsoid(rig, Vector3(0, 0.78, 0.23), Vector3(0.37, 0.20, 0.75), Color("#e0a052"))
			for i in range(3):
				var mark := box(rig, Vector3(0, 0.87, -0.01 + i * 0.22), Vector3(0.23, 0.022, 0.052), Color("#f6d38c"))
				mark.rotation_degrees.y = 24
		for x in [-0.22, 0.22]:
			rounded(rig, Vector3(x, 0.28, -length / 2.0 - 0.008), Vector3(0.14, 0.08, 0.032), Color("#fff1bc"), 0.01)
			var lamp := rounded(rig, Vector3(x, 0.27, length / 2.0 + 0.008), Vector3(0.14, 0.085, 0.032), BRAKE_OFF, 0.01)
			if x < 0:
				node.brake_l = lamp
			else:
				node.brake_r = lamp
		for x in [-0.30, 0.30]:
			for z in [-length * 0.31, length * 0.31]:
				_wheel(rig, Vector3(x, 0.115, z))
		_batch_vehicle(node)
	node.body.material_override = _material(car.tint)
	node.roof.material_override = _material(car.tint.lightened(0.20) if car.units == 1 else Color("#fbecd0"))
	node.rotation.y = [0.0, -PI / 2.0, PI / 2.0, PI][board.roads[car.lane].direction]
	node.last_speed = car.speed
	node.pitch = 0.0
	node.rig.rotation.x = 0.0
	node.stopped = car.speed < 0.2
	_set_brake(node, node.stopped)
	return node

func _set_brake(node: CarVisual, stopped: bool) -> void:
	var mat := _material(BRAKE_ON if stopped else BRAKE_OFF)
	node.brake_l.material_override = mat

func sync(model: Traffic, alpha: float, reduced_motion: bool = false) -> void:
	var live: Dictionary = {}
	for lane in range(model.lane_count()):
		for car: Traffic.Vehicle in model.lanes[lane]:
			live[car.id] = true
			if not vehicles.has(car.id):
				vehicles[car.id] = _vehicle(car)
			var node: CarVisual = vehicles[car.id]
			node.position = model.world(lane, lerpf(car.previous, car.front, alpha) - car.length / 2.0)
			node.position.y = 0.10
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
			node.visible = false
			pool[node.units].append(node)
			vehicles.erase(id)

func clear_vehicles() -> void:
	for node: CarVisual in vehicles.values():
		node.visible = false
		pool[node.units].append(node)
	vehicles.clear()
