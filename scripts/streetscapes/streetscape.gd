class_name Streetscape
extends RefCounted
## Shared scenery primitives. Neighborhoods choose actual sites and use these
## to join their buildings, walks, vegetation and ground materials.
const WALK := Color("#e4d4b5")
const STONE := Color("#b8b7a2")
const SOIL := Color("#a48c69")
const LAWN := Color("#8eb681")
const HEDGE := Color("#638b69")
const GLASS := Color("#638c9a")
const WATER := Color("#69b3c6")
const WALL := Color("#e2d5ba")

var town: Town
var board: Traffic
var roads := PackedVector3Array()
var queues := PackedVector3Array()
var footprints: Array[Dictionary] = []
var rejected := PackedStringArray()
var access_links: Array[Dictionary] = []

func _init(owner: Town) -> void:
	town = owner
	board = town.board
	for lane in range(board.lane_count()):
		var limits := town._road_limits(lane)
		var count := ceili((limits.y - limits.x) / 0.28)
		for i in range(count + 1):
			roads.append(board.world(lane, lerpf(limits.x, limits.y, float(i) / count)))
		for segment in range(board.segment_count(lane)):
			var stop := board.stop_for(lane, segment)
			var start := stop - board.capacity_for(lane, segment) * Traffic.UNIT
			var finish := board.clearance_for(lane, segment) + 0.8
			for i in range(ceili((finish - start) / 0.40) + 1):
				var p := minf(start + i * 0.40, finish)
				var centre := board.world(lane, p)
				var normal := board.heading_at(lane, p).cross(Vector3.UP).normalized()
				for side in [-0.34, 0.0, 0.34]:
					queues.append(centre + normal * side + Vector3.UP * 0.28)

func point(x: float, z: float) -> Vector3:
	var at := Vector3(x, 0, z)
	at.y = town._terrain_height(at)
	return at

func _land(at: Vector3, margin: float = 0.0) -> bool:
	if town._has_river() and absf(at.z - town._river_center()) < Town.RIVER_HALF + margin:
		return false
	if board.level == 6 and absf(at.z - Town.TERRACE_EDGE) < margin:
		return false
	if board.level == 7 and at.x + margin >= 6.2 and at.z - margin <= -5.0:
		return false
	return true

func _corners(at: Vector3, size: Vector2, yaw: float) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for p in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var local: Vector2 = p * size / 2.0
		var world := at + Vector3(local.x, 0, local.y).rotated(Vector3.UP, yaw)
		corners.append(Vector2(world.x, world.z))
	return corners

func _bounds(poly: PackedVector2Array) -> Rect2:
	var bounds := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		bounds = bounds.expand(p)
	return bounds

func _road_clear(at: Vector3, size: Vector2, yaw: float, height: float) -> bool:
	var half := size / 2.0
	var radius := half.length() + 1.2
	for sample in roads:
		if sample.y + 0.65 < at.y or sample.y - 0.34 > at.y + height:
			continue
		var offset := sample - at
		if Vector2(offset.x, offset.z).length_squared() > radius * radius:
			continue
		var local := offset.rotated(Vector3.UP, -yaw)
		var gap := Vector2(maxf(0, absf(local.x) - half.x), maxf(0, absf(local.z) - half.y))
		if gap.length_squared() < 1.15 * 1.15:
			return false
	if board.roundabout >= 0:
		var offset := (board.centers[board.roundabout] - at).rotated(Vector3.UP, -yaw)
		if Vector2(maxf(0, absf(offset.x) - half.x), maxf(0, absf(offset.z) - half.y)).length() < Town.ROUNDABOUT_RADIUS + 0.10:
			return false
	if board.gate_kind == Traffic.RAILWAY or board.level == Traffic.TRAM:
		var z := board.centers[1].z
		var bounds := _bounds(_corners(at, size, yaw))
		if bounds.position.y < z + 0.95 and bounds.end.y > z - 0.95:
			return false
	return true

func _occludes_queue(at: Vector3, size: Vector2, yaw: float, height: float) -> bool:
	if height < 0.33:
		return false
	var view := town.camera.global_basis.z.rotated(Vector3.UP, -yaw)
	var volume := AABB(Vector3(-size.x / 2.0, 0.0, -size.y / 2.0), Vector3(size.x, height, size.y))
	for queue in queues:
		if queue.y > at.y + height:
			continue
		var local := (queue - at).rotated(Vector3.UP, -yaw)
		if volume.intersects_segment(local, local + view * 20.0) != null:
			return true
	return false

func site(id: String, at: Vector3, size: Vector2, height: float, yaw: float = 0.0) -> Node3D:
	var poly := _corners(at, size, yaw)
	var bounds := _bounds(poly)
	var clear := _road_clear(at, size, yaw, height) and not _occludes_queue(at, size, yaw, height)
	for p in poly:
		clear = clear and _land(Vector3(p.x, at.y, p.y))
	for support in town.support_bounds:
		if bounds.intersects(support.grow(0.04)):
			clear = false
	for name: String in town.landmark_bounds:
		if bounds.intersects(town.landmark_bounds[name].grow(0.08)):
			clear = false
	for other in footprints:
		if at.y + height <= other.position.y or at.y >= other.position.y + other.height:
			continue
		if not Geometry2D.intersect_polygons(poly, other.polygon).is_empty():
			clear = false
	if not clear:
		rejected.append(id)
		return null
	var group := Node3D.new()
	group.name = "%s_%d" % [id, footprints.size()]
	group.position = at
	group.rotation.y = yaw
	town.add_child(group)
	footprints.append({"id": str(group.name), "role": id, "position": at, "size": size, "height": height, "yaw": yaw, "polygon": poly})
	return group

## Broad painted ground shapes sit below the existing street surfaces. Split
## at terrain edges so no grass or paved court covers a river or retaining wall.
func zone(x0: float, z0: float, x1: float, z1: float, color: Color, layer: int = 0) -> void:
	# Outer land-use regions continue to the edge of the existing terrain.
	x0 = -Town.WORLD_EXTENT if x0 <= -24 else x0
	x1 = Town.WORLD_EXTENT if x1 >= 24 else x1
	z0 = -Town.WORLD_EXTENT if z0 <= -24 else z0
	z1 = Town.WORLD_EXTENT if z1 >= 24 else z1
	var slices: Array[Vector2] = [Vector2(z0, z1)]
	if town._has_river():
		slices = [Vector2(z0, minf(z1, town._river_center() - Town.RIVER_HALF)), Vector2(maxf(z0, town._river_center() + Town.RIVER_HALF), z1)]
	elif board.level == 6:
		slices = [Vector2(z0, minf(z1, Town.TERRACE_EDGE)), Vector2(maxf(z0, Town.TERRACE_EDGE), z1)]
	for span in slices:
		if span.y <= span.x:
			continue
		var at := point((x0 + x1) / 2.0, (span.x + span.y) / 2.0)
		town._flat_patch(PackedVector2Array([Vector2(x0, span.x), Vector2(x1, span.x), Vector2(x1, span.y), Vector2(x0, span.y)]), at.y + 0.003 + layer * 0.004, color)

func path(from: Vector3, to: Vector3, width: float, color: Color = WALK, layer: int = 5) -> void:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	if a.distance_squared_to(b) < 0.001:
		return
	var normal := (b - a).normalized().orthogonal() * width / 2.0
	town._flat_patch(PackedVector2Array([a + normal, b + normal, b - normal, a - normal]), from.y + 0.003 + layer * 0.004, color)

func frontage(color: Color = WALK, width: float = 0.48) -> void:
	# Paving follows the real road centreline. The road surface masks joins at
	# the intersections. Keep it clear of water, tracks and elevated deck edges.
	for lane in range(board.lane_count()):
		var limits := town._road_limits(lane)
		var count := ceili((limits.y - limits.x) / 0.33)
		for side in [-1, 1]:
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			var previous := PackedVector3Array()
			var added := false
			for i in range(count + 1):
				var progress := lerpf(limits.x, limits.y, float(i) / count)
				var at := board.world(lane, progress)
				var normal: Vector3 = board.heading_at(lane, progress).cross(Vector3.UP).normalized() * side
				var near := at + normal * 1.08
				var far := at + normal * (1.08 + width)
				var height := town._terrain_height(at)
				if absf(at.y - height) > 0.04 or not _land(far, 0.05) or not _land(near, 0.05):
					previous.clear()
					continue
				near.y = height + 0.029
				far.y = near.y
				if not previous.is_empty() and absf(previous[0].y - near.y) < 0.01:
					var vertices := PackedVector3Array([previous[0], previous[1], far, near])
					for triangle in [PackedInt32Array([0, 1, 2]), PackedInt32Array([0, 2, 3])]:
						var a := vertices[triangle[0]]
						var b := vertices[triangle[1]]
						var c := vertices[triangle[2]]
						if (c - a).cross(b - a).y > 0:
							town._triangle(surface, a, b, c)
						else:
							town._triangle(surface, a, c, b)
					added = true
				previous = PackedVector3Array([near, far])
			if added:
				town._mesh(town, Vector3.ZERO, surface.commit(), town._material(color))

func glass(parent: Node3D, at: Vector3, size: Vector3) -> void:
	town.box(parent, at, size, GLASS).set_meta("weather_surface", TownConditions.Surface.WINDOW)

func tree(at: Vector3, scale_value: float = 1.0, pine: bool = false) -> void:
	var group := site("Tree", at, Vector2.ONE * scale_value, 1.65 * scale_value)
	if group == null:
		return
	town._shadow(group, Vector3(0.13, 0.037, 0.13), Vector2(1.55, 1.45) * scale_value)
	town.box(group, Vector3(0, 0.37, 0) * scale_value, Vector3(0.16, 0.74, 0.16) * scale_value, Color("#86694e"))
	if pine:
		for i in range(3):
			var breadth := (1.0 - i * 0.22) * scale_value
			town.rounded(group, Vector3(0, 0.66 + i * 0.35, 0) * scale_value, Vector3(breadth, 0.52 * scale_value, breadth), town.tree_colors[i], 0.055)
	else:
		town.rounded(group, Vector3(0, 0.92, 0) * scale_value, Vector3(0.92, 0.78, 0.90) * scale_value, town.tree_colors[0], 0.05)
		town.rounded(group, Vector3(-0.15, 1.28, -0.12) * scale_value, Vector3(0.64, 0.50, 0.63) * scale_value, town.tree_colors[1], 0.04)
		town.box(group, Vector3(0.19, 0.88, 0.14) * scale_value, Vector3(0.58, 0.49, 0.55) * scale_value, town.tree_colors[2])

func trees(from: Vector3, to: Vector3, count: int, scale_value: float = 1.0, pine: bool = false) -> void:
	for i in range(count):
		tree(from.lerp(to, float(i) / maxf(1, count - 1)), scale_value, pine)

func bed(id: String, at: Vector3, size: Vector2, tint: Color = HEDGE, height: float = 0.18) -> void:
	var group := site(id, at, size, height)
	if group == null:
		return
	town.box(group, Vector3(0, height * 0.30, 0), Vector3(size.x, height * 0.6, size.y), STONE)
	town.box(group, Vector3(0, height * 0.73, 0), Vector3(size.x - 0.10, height * 0.54, size.y - 0.10), tint)
	if size.x > 1.5 and size.y > 0.55:
		for x in range(1, floori(size.x / 0.60)):
			town.box(group, Vector3(-size.x / 2.0 + x * 0.60, height - 0.01, 0), Vector3(0.18, 0.04, 0.22), tint.lightened(0.18))

func wall(id: String, from: Vector3, to: Vector3, height: float, tint: Color = STONE) -> void:
	var difference := to - from
	var width := difference.length()
	if width < 0.10:
		return
	var yaw := atan2(-difference.z, difference.x)
	var at := (from + to) / 2.0
	var group := site(id, at, Vector2(width, 0.18), height, yaw)
	if group == null:
		return
	town.box(group, Vector3(0, height / 2.0, 0), Vector3(width, height, 0.14), tint)
	town.box(group, Vector3(0, height - 0.035, 0), Vector3(width, 0.07, 0.18), tint.lightened(0.16))
	for i in range(floori(width / 1.05) + 1):
		town.box(group, Vector3(-width / 2.0 + 0.07 + i * maxf(0.01, width - 0.14) / maxf(1, floori(width / 1.05)), height / 2, 0), Vector3(0.13, height, 0.18), tint.darkened(0.08))

func basin(id: String, at: Vector3, size: Vector2) -> void:
	var group := site(id, at, size, 0.19)
	if group == null:
		return
	town.rounded(group, Vector3(0, 0.085, 0), Vector3(size.x, 0.17, size.y), STONE, 0.06)
	town.rounded(group, Vector3(0, 0.165, 0), Vector3(size.x - 0.25, 0.018, size.y - 0.25), WATER, 0.045).set_meta("weather_surface", TownConditions.Surface.WATER)
	for i in range(floori(size.y)):
		town.box(group, Vector3(-size.x * 0.15, 0.18, -size.y / 2 + 0.5 + i), Vector3(size.x * 0.35, 0.01, 0.035), Color("#a0cbd0")).set_meta("weather_surface", TownConditions.Surface.WATER)

## Build a connected facade. X is frontage breadth, Z is depth; angle rotates
## the whole building, including its entrance, eaves and windows.
func building(id: String, at: Vector3, size: Vector2, height: float, yaw: float, walls: Color, roof: Color, style: String, access: float = 0.0) -> bool:
	var gable := style in ["house", "terrace", "shed"]
	var roof_height := 0.50 if gable else 0.22
	var extent := size + Vector2(0.24, 0.26 if style not in ["hall", "shop"] else 0.76)
	var group := site(id, at, extent, height + roof_height + 0.12, yaw)
	if group == null:
		return false
	var w := size.x
	var d := size.y
	var front := d / 2.0
	town._shadow(group, Vector3(0.18, 0.047, 0.24), size + Vector2(0.85, 0.85))
	town._shadow(group, Vector3(height * 0.32, 0.048, height * 0.36), size + Vector2(height * 0.8, height * 0.9))
	town.box(group, Vector3(0, 0.10, 0), Vector3(w + 0.05, 0.18, d + 0.05), walls.darkened(0.20))
	town.rounded(group, Vector3(0, height / 2 + 0.12, 0), Vector3(w, height, d), walls, 0.035)
	var top := height + 0.12
	if gable:
		var rise := 0.36 if style != "shed" else 0.26
		var half_depth := (d + 0.18) / 2.0
		var slope := atan2(rise, half_depth)
		for side in [-1, 1]:
			var roof_plane := town.box(group, Vector3(0, top + rise / 2.0 + 0.06, side * half_depth / 2.0), Vector3(w + 0.20, 0.10, Vector2(half_depth, rise).length()), roof.lightened(0.06 if side > 0 else 0.0))
			roof_plane.rotation.x = side * slope
		# Triangular gable faces fill the opening below the pitched roof.
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side in [-1, 1]:
			var a := Vector3(side * w / 2.0, top, -d / 2.0)
			var b := Vector3(side * w / 2.0, top + rise, 0)
			var c := Vector3(side * w / 2.0, top, d / 2.0)
			if side > 0:
				town._triangle(surface, a, c, b)
			else:
				town._triangle(surface, a, b, c)
		town._mesh(group, Vector3.ZERO, surface.commit(), town._material(walls.darkened(0.07)))
		town.box(group, Vector3(0, top + rise + 0.105, 0), Vector3(w + 0.20, 0.065, 0.09), roof.darkened(0.05))
		if style == "house" or style == "terrace":
			town.box(group, Vector3(-w * 0.28, top + 0.28, -d * 0.20), Vector3(0.20, 0.34, 0.21), walls.darkened(0.22))
			town.box(group, Vector3(-w * 0.28, top + 0.46, -d * 0.20), Vector3(0.24, 0.06, 0.25), roof.darkened(0.18))
	else:
		town.box(group, Vector3(0, top + 0.07, 0), Vector3(w + 0.20, 0.14, d + 0.20), roof)
		town.box(group, Vector3(0, top + 0.15, 0), Vector3(w - 0.14, 0.06, d - 0.14), roof.lightened(0.13))
	var bays := maxi(1, roundi(w / (0.70 if style != "shed" else 1.35)))
	var bay := w / bays
	for i in range(bays):
		var x := -w / 2.0 + (i + 0.5) * bay
		if style == "shed":
			town.box(group, Vector3(x, height * 0.43 + 0.12, front + 0.014), Vector3(bay * 0.74, height * 0.75, 0.04), roof.darkened(0.20))
			for line in range(4):
				town.box(group, Vector3(x, 0.24 + line * height * 0.16, front + 0.042), Vector3(bay * 0.72, 0.025, 0.018), roof.lightened(0.18))
		else:
			var window_height := height * 0.58 if style == "hall" else minf(0.38, height * 0.42)
			town.box(group, Vector3(x, height * 0.63 + 0.12, front + 0.022), Vector3(bay * 0.76, window_height + 0.08, 0.06), WALL)
			glass(group, Vector3(x, height * 0.63 + 0.12, front + 0.062), Vector3(bay * 0.62, window_height, 0.025))
			if style in ["terrace", "office"] and height > 1.1:
				glass(group, Vector3(x, 0.42, front + 0.044), Vector3(bay * 0.60, 0.38, 0.028))
		if style == "hall":
			town.box(group, Vector3(x, top + 0.19, -d * 0.10), Vector3(bay * 0.75, 0.06, d * 0.48), GLASS).set_meta("weather_surface", TownConditions.Surface.WINDOW)
	if style != "shed":
		town.box(group, Vector3(0, 0.37, front + 0.065), Vector3(minf(0.39, w * 0.27), 0.56, 0.06), roof.darkened(0.25))
		town.box(group, Vector3(0, 0.115, front + 0.065), Vector3(minf(0.60, w * 0.38), 0.14, 0.13), STONE)
	if style == "office":
		for y in [0.16, top - 0.12]:
			town.box(group, Vector3(0, y, 0), Vector3(w + 0.08, 0.075, d + 0.08), roof.lightened(0.20))
	if style in ["hall", "shop"]:
		town.box(group, Vector3(0, top - 0.11, front + 0.19), Vector3(w + 0.12, 0.10, 0.35), roof.lightened(0.12))
		for i in range(bays + 1):
			town.box(group, Vector3(-w / 2 + i * bay, (top - 0.13) / 2, front + 0.27), Vector3(0.065, top - 0.13, 0.065), WALL)
	for side in [-1, 1]:
		for i in range(maxi(1, floori(d / 0.75))):
			var z := -d / 2.0 + (i + 0.5) * d / maxi(1, floori(d / 0.75))
			glass(group, Vector3(side * (w / 2 + 0.024), height * 0.63 + 0.12, z), Vector3(0.025, minf(0.40, height * 0.5), minf(0.43, d * 0.38)))
	if access > 0.0:
		var door := at + Vector3(0, 0, front).rotated(Vector3.UP, yaw)
		var end := door + Vector3(0, 0, access).rotated(Vector3.UP, yaw)
		path(door, end, minf(w * 0.8, 0.85), WALK)
		access_links.append({"id": str(group.name), "door": door, "end": end})
	return true

func homes(id: String, from: Vector3, to: Vector3, count: int, yaw: float, walls: Color, roof: Color, height: float = 0.92) -> void:
	for i in range(count):
		var at := from.lerp(to, float(i) / maxf(1, count - 1))
		var wall_color := walls.lightened(0.04 * (i % 3))
		var roof_color := roof.lightened(0.035 * (i % 2))
		var storey := height + (0.13 if i % 3 == 1 else 0.0)
		if board.level == 1:
			suburban_house(id + str(i), at, yaw, wall_color, roof_color, storey)
		else:
			building(id + str(i), at, Vector2(1.58, 1.63), storey, yaw, wall_color, roof_color, "house", 0.95)

func suburban_house(id: String, at: Vector3, yaw: float, walls: Color, roof: Color, height: float) -> void:
	var group := site(id, at, Vector2(2.28, 1.98), height + 0.52, yaw)
	if group == null:
		return
	town._shadow(group, Vector3(0.12, 0.046, 0.20), Vector2(2.65, 2.4))
	town.box(group, Vector3(-0.34, height / 2 + 0.08, -0.08), Vector3(1.32, height, 1.50), walls)
	for side in [-1, 1]:
		var plane := town.box(group, Vector3(-0.34, height + 0.24, -0.08 + side * 0.44), Vector3(1.56, 0.13, 0.96), roof)
		plane.rotation_degrees.x = side * 22
	town.box(group, Vector3(-0.34, height + 0.44, -0.08), Vector3(1.56, 0.08, 0.12), roof.darkened(0.08))
	town.box(group, Vector3(0.69, 0.35, -0.08), Vector3(0.72, 0.70, 1.35), walls.darkened(0.05))
	town.box(group, Vector3(0.69, 0.76, -0.08), Vector3(0.83, 0.13, 1.50), roof)
	town.box(group, Vector3(0.69, 0.32, 0.613), Vector3(0.59, 0.53, 0.04), Color("#d5d0be"))
	for i in range(3):
		town.box(group, Vector3(0.69, 0.15 + i * 0.15, 0.638), Vector3(0.58, 0.023, 0.017), Color("#a9aea5"))
	town.box(group, Vector3(-0.37, 0.36, 0.69), Vector3(0.30, 0.62, 0.05), roof.darkened(0.24))
	glass(group, Vector3(-0.79, height * 0.67, 0.69), Vector3(0.31, 0.34, 0.035))
	glass(group, Vector3(0.07, height * 0.67, 0.69), Vector3(0.30, 0.34, 0.035))
	glass(group, Vector3(-1.01, height * 0.67, -0.14), Vector3(0.035, 0.34, 0.48))
	var driveway := at + Vector3(0.69, 0, 0.65).rotated(Vector3.UP, yaw)
	var end := driveway + Vector3(0, 0, 1.13).rotated(Vector3.UP, yaw)
	path(driveway, end, 0.79, Color("#c6c7b9"))
	var door := at + Vector3(-0.37, 0, 0.68).rotated(Vector3.UP, yaw)
	var walk := door + Vector3(0, 0, 1.1).rotated(Vector3.UP, yaw)
	path(door, walk, 0.40)
	access_links.append({"id":str(group.name),"door":door,"end":walk})

func fence(id: String, from: Vector3, to: Vector3, tint: Color = Color("#e5d9b7")) -> void:
	var d := to - from
	var length := d.length()
	var group := site(id, (from + to) / 2.0, Vector2(length, 0.12), 0.36, atan2(-d.z, d.x))
	if group == null:
		return
	town.box(group, Vector3(0, 0.22, 0), Vector3(length, 0.065, 0.065), tint)
	for i in range(ceili(length / 0.58) + 1):
		var x := lerpf(-length / 2.0 + 0.045, length / 2.0 - 0.045, float(i) / maxf(1, ceili(length / 0.58)))
		town.box(group, Vector3(x, 0.18, 0), Vector3(0.085, 0.36, 0.085), tint)

func stalls(id: String, at: Vector3, yaw: float, roof: Color) -> void:
	var group := site(id, at, Vector2(1.65, 1.20), 1.0, yaw)
	if group == null:
		return
	town.box(group, Vector3(0, 0.30, 0), Vector3(1.4, 0.49, 0.70), Color("#b78659"))
	for x in [-0.70, 0.70]:
		for z in [-0.42, 0.42]:
			town.box(group, Vector3(x, 0.50, z), Vector3(0.07, 1.0, 0.07), WALL)
	for i in range(6):
		town.box(group, Vector3(-0.69 + i * 0.276, 0.96, 0), Vector3(0.276, 0.10, 1.18), roof if i % 2 == 0 else WALL)
	for i in range(3):
		town.box(group, Vector3(-0.45 + i * 0.45, 0.59, 0.1), Vector3(0.36, 0.15, 0.30), Color("#d8ab60").lightened(i * 0.10))

## Raised gardens and retaining walls supply a real silhouette, even in snow.
## The front of each tier runs along X; the steps recede along local -Z.
func terraces(id: String, at: Vector3, size: Vector2, yaw: float, rise: float, tint: Color = LAWN) -> void:
	var group := site(id, at, size, rise * 3.0 + 0.28, yaw)
	if group == null:
		return
	for i in range(3):
		var depth := size.y * (1.0 - i * 0.26)
		var height := rise * (i + 1)
		var z := (depth - size.y) / 2.0
		town.box(group, Vector3(0, height / 2.0 - 0.015, z), Vector3(size.x - i * 0.22, height, depth), STONE.darkened(0.11 + 0.05 * i))
		town.box(group, Vector3(0, height - 0.015, z), Vector3(size.x - i * 0.22, 0.055, depth), tint.lightened(i * 0.05))
		town.box(group, Vector3(0, height - 0.065, z + depth / 2.0), Vector3(size.x - i * 0.22, 0.07, 0.07), STONE.lightened(0.13))
		for joint in range(1, floori(size.x / 0.8)):
			var x := -size.x / 2.0 + 0.8 * joint
			town.box(group, Vector3(x, height - rise / 2, z + depth / 2 + 0.003), Vector3(0.025, rise - 0.035, 0.012), STONE.darkened(0.14))
	# Low shrubs in the top layer, using the same silhouette as the terraces.
	for i in range(floori(size.x / 1.25)):
		var x := -size.x / 2.0 + 0.7 + i * 1.25
		town.rounded(group, Vector3(x, rise * 3.0 + 0.12, -size.y / 2 + 0.40), Vector3(0.68, 0.27, 0.56), HEDGE, 0.04)

## A short retaining-wall section follows one tangent of the climbing curve.
## Small expansion joints keep adjoining sections from intersecting.
func bank_piece(from: Vector3, to: Vector3, width: float, height: float, tint: Color) -> void:
	var delta := to - from
	var length := delta.length() - 0.19
	if length < 0.16:
		return
	var group := site("CurvedBank", (from + to) / 2.0, Vector2(length, width), height, atan2(-delta.z, delta.x))
	if group == null:
		return
	town.box(group, Vector3(0, height / 2.0, 0), Vector3(length, height, width), Color("#a09f8d"))
	town.box(group, Vector3(0, height - 0.022, 0), Vector3(length, 0.044, width), tint)

func paved_court(id: String, at: Vector3, size: Vector2, yaw: float, color: Color, joint: Color, spacing: float = 0.75) -> void:
	var group := site(id, at, size, 0.06, yaw)
	if group == null:
		return
	town.box(group, Vector3(0, 0.017, 0), Vector3(size.x, 0.045, size.y), color)
	for i in range(1, ceili(size.x / spacing)):
		var x := -size.x / 2.0 + i * spacing
		town.box(group, Vector3(x, 0.042, 0), Vector3(0.032, 0.012, size.y), joint)
	for i in range(1, ceili(size.y / spacing)):
		var z := -size.y / 2.0 + i * spacing
		town.box(group, Vector3(0, 0.042, z), Vector3(size.x, 0.012, 0.032), joint)

func allotment(id: String, at: Vector3, size: Vector2, yaw: float, color: Color) -> void:
	var group := site(id, at, size, 0.32, yaw)
	if group == null:
		return
	town.box(group, Vector3(0, 0.04, 0), Vector3(size.x, 0.08, size.y), SOIL)
	var count := maxi(1, floori(size.x / 0.56))
	for i in range(count):
		var x := -size.x / 2 + (i + 0.5) * size.x / count
		town.box(group, Vector3(x, 0.105, 0), Vector3(0.34, 0.13, size.y - 0.18), color.darkened(0.12))
		for j in range(maxi(1, floori(size.y / 0.65))):
			var z := -size.y / 2 + 0.33 + j * 0.65
			town.rounded(group, Vector3(x, 0.19, z), Vector3(0.32, 0.23, 0.36), color.lightened(0.05 * (j%3)), 0.035)

func crates(id: String, at: Vector3, yaw: float, tint: Color = Color("#c6a16d")) -> void:
	var group := site(id, at, Vector2(1.10, 0.88), 0.65, yaw)
	if group == null:
		return
	for x in [-0.24, 0.24]:
		town.box(group, Vector3(x, 0.22, 0), Vector3(0.45, 0.42, 0.69), tint)
		for side in [-1, 1]:
			town.box(group, Vector3(x, 0.11, side * 0.355), Vector3(0.43, 0.065, 0.04), tint.darkened(0.19))
			town.box(group, Vector3(x, 0.35, side * 0.355), Vector3(0.43, 0.065, 0.04), tint.lightened(0.12))
	town.box(group, Vector3(-0.24, 0.51, 0), Vector3(0.39, 0.18, 0.56), tint.lightened(0.15))

func parking(id: String, at: Vector3, size: Vector2, yaw: float) -> void:
	var group := site(id, at, size, 0.08, yaw)
	if group == null:
		return
	town.box(group, Vector3(0, 0.032, 0), Vector3(size.x, 0.064, size.y), Color("#a5b0ad"))
	for side in [-1, 1]:
		var z: float = side * size.y * 0.29
		town.box(group, Vector3(0, 0.073, z + side * size.y * 0.15), Vector3(size.x - 0.2, 0.012, 0.05), Color("#e1dcc5"))
		for i in range(1, floori(size.x / 0.83)):
			var x := -size.x / 2 + 0.83 * i
			town.box(group, Vector3(x, 0.073, z), Vector3(0.045, 0.012, size.y * 0.30), Color("#e1dcc5"))

func shipping_yard(id: String, at: Vector3, yaw: float) -> void:
	var group := site(id, at, Vector2(3.8, 2.5), 0.95, yaw)
	if group == null:
		return
	town.box(group, Vector3(0, 0.035, 0), Vector3(3.8, 0.07, 2.5), GRAVEL_COLOR)
	for i in range(3):
		var x := -1.14 + i * 1.14
		var tint: Color = [Color("#a7674c"), Color("#829695"), Color("#b89a60")][i]
		town.box(group, Vector3(x, 0.34, 0), Vector3(0.91, 0.60, 1.94), tint)
		for j in range(8):
			var z := -0.82 + j * 0.235
			for side in [-1, 1]:
				town.box(group, Vector3(x + side * 0.47, 0.34, z), Vector3(0.04, 0.57, 0.05), tint.darkened(0.13))
		town.box(group, Vector3(x, 0.36, 0.98), Vector3(0.85, 0.49, 0.035), tint.lightened(0.1))
		town.box(group, Vector3(x, 0.36, 1.009), Vector3(0.025, 0.45, 0.04), tint.darkened(0.30))

const GRAVEL_COLOR := Color("#ada998")

func fuel_station(at: Vector3, yaw: float, tint: Color) -> void:
	var group := site("FuelCanopy", at, Vector2(3.0, 1.60), 1.10, yaw)
	if group == null:
		return
	town._shadow(group, Vector3(0.1, 0.046, 0.15), Vector2(3.65, 2.15))
	town.box(group, Vector3(0, 0.045, 0), Vector3(2.9, 0.09, 1.44), Color("#c2c0ad"))
	for x in [-1.24, 1.24]:
		for z in [-0.48, 0.48]:
			town.box(group, Vector3(x, 0.50, z), Vector3(0.11, 0.93, 0.11), WALL)
	town.box(group, Vector3(0, 0.99, 0), Vector3(3.0, 0.14, 1.60), tint)
	town.box(group, Vector3(0, 1.05, 0), Vector3(2.85, 0.055, 1.45), tint.lightened(0.18))
	for x in [-0.64, 0.64]:
		town.box(group, Vector3(x, 0.12, 0), Vector3(0.77, 0.18, 0.48), STONE)
		town.box(group, Vector3(x, 0.38, 0), Vector3(0.29, 0.45, 0.31), WALL)
		glass(group, Vector3(x, 0.53, 0.168), Vector3(0.21, 0.12, 0.025))
		town.box(group, Vector3(x + 0.17, 0.35, 0.06), Vector3(0.055, 0.28, 0.09), Color("#596c60"))
	path(at + Vector3(0, 0, 0.8).rotated(Vector3.UP, yaw), at + Vector3(0, 0, 1.5).rotated(Vector3.UP, yaw), 1.0, GRAVEL_COLOR)

func lamp(id: String, at: Vector3) -> void:
	var group := site(id, at, Vector2(0.32, 0.32), 1.39)
	if group != null:
		town._street_lamp(at, group)

func mesh_bounds_errors() -> PackedStringArray:
	var errors := PackedStringArray()
	for record in footprints:
		var group := town.get_node(NodePath(record.id)) as Node3D
		var allowed := AABB(Vector3(-record.size.x / 2.0, -0.035, -record.size.y / 2.0), Vector3(record.size.x, record.height + 0.035, record.size.y)).grow(0.075)
		for mesh: MeshInstance3D in group.find_children("*", "MeshInstance3D", true, false):
			if mesh.material_override == town.shadow_material:
				continue
			var bounds: AABB = (group.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
			if not allowed.encloses(bounds):
				errors.append("%s exceeds its reserved footprint (%s)" % [record.id, bounds])
	return errors
