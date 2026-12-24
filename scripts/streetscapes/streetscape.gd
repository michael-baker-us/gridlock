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
var skipped_sites: Array[Dictionary] = []
var planting: Array[Dictionary] = []
var deferring_trees := true
var role_counts: Dictionary = {}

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
	if town.span_bridge and town.span_bridge.channel.grow(margin).has_point(Vector2(at.x,at.z)):
		return false
	if not board.tour.is_empty() and board.tour.feature=="palm" and absf(at.x)+margin>3.95:
		var on_frond := Town.PALM_BREAKWATER.grow(-margin).has_point(Vector2(at.x,at.z))
		on_frond = on_frond or Town.PALM_MARINA.grow(-margin).has_point(Vector2(at.x,at.z))
		for center in board.centers:
			if absf(at.z-center.z)+margin<2.59:
				on_frond=true
				break
		if not on_frond:
			return false
	# Keep Copacabana's beach and seaward promenade completely free of
	# apartment plots. The promenade itself is built as continuous scenery.
	if not board.tour.is_empty() and board.tour.feature == "rio" and at.z - margin < -1.75:
		return false
	if not board.tour.is_empty() and board.tour.water != null and not town._has_river() and at.z - margin < float(board.tour.water) + 1.8:
		return false
	if town._has_river() and absf(at.z - town._river_center()) < town._river_half() + margin:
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
	for circle in [board.roundabout, board.second_circle]:
		if circle < 0:
			continue
		var offset := (board.centers[circle] - at).rotated(Vector3.UP, -yaw)
		if Vector2(maxf(0, absf(offset.x) - half.x), maxf(0, absf(offset.z) - half.y)).length() < Town.ROUNDABOUT_RADIUS * board.circle_scale + 0.10:
			return false
	if not board.tour.is_empty():
		for gate in board.local_gates:
			if gate.kind=="walk" and height>0.76:
				var center := board.centers[gate.crossing]
				for x in [-1,1]:
					for z in [-1,1]:
						var corner := center+Vector3(x*2.41,0,z*2.41)
						var local := (corner-at).rotated(Vector3.UP,-yaw)
						if absf(local.x)<half.x+0.79 and absf(local.z)<half.y+0.79:
							return false
			if gate.kind in ["train", "tram", "plane", "herd"]:
				var z := board.centers[gate.crossing].z
				var bounds := _bounds(_corners(at, size, yaw))
				var corridor_half := 1.6 if gate.kind == "plane" else 1.0
				if bounds.position.y < z + corridor_half and bounds.end.y > z - corridor_half:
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

func conflicts(at: Vector3, size: Vector2, yaw: float, height: float) -> PackedStringArray:
	var poly := _corners(at, size, yaw)
	var bounds := _bounds(poly)
	var reasons := PackedStringArray()
	if not _road_clear(at, size, yaw, height):
		reasons.append("road")
	if _occludes_queue(at, size, yaw, height):
		reasons.append("queue")
	if town.span_bridge and town.span_bridge.channel.intersects(bounds):
		reasons.append("river")
	if town._has_river() and bounds.position.y < town._river_center() + town._river_half() and bounds.end.y > town._river_center() - town._river_half():
		reasons.append("river")
	for p in poly:
		var corner := Vector3(p.x, at.y, p.y)
		if not _land(corner) or absf(town._terrain_height(corner) - at.y) > 0.04:
			reasons.append("terrain")
			break
	for support in town.support_bounds:
		if bounds.intersects(support.grow(0.04)):
			reasons.append("support")
			break
	for name: String in town.landmark_bounds:
		if bounds.intersects(town.landmark_bounds[name].grow(0.08)):
			reasons.append(name)
	for other in footprints:
		if at.y + height <= other.position.y or at.y >= other.position.y + other.height:
			continue
		if not Geometry2D.intersect_polygons(poly, other.polygon).is_empty():
			reasons.append(other.role)
	return reasons

func site(id: String, at: Vector3, size: Vector2, height: float, yaw: float = 0.0, offshore := false) -> Node3D:
	var reasons := conflicts(at, size, yaw, height)
	# A water parcel must lie entirely seaward. Keep all road, support,
	# footprint and queue checks even when the foundation is a pier.
	if offshore:
		if board.tour.get("plan","") != "quay" or _bounds(_corners(at,size,yaw)).end.y > float(board.tour.water):
			return null
		reasons.erase("terrain")
	if not reasons.is_empty():
		rejected.append(id)
		skipped_sites.append({"role": id, "position": at, "size": size, "height": height, "yaw": yaw, "reasons": reasons})
		return null
	var poly := _corners(at, size, yaw)
	var group := Node3D.new()
	var occurrence: int = role_counts.get(id, 0)
	role_counts[id] = occurrence + 1
	group.name = "%s_%d" % [id, occurrence]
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
		slices = [Vector2(z0, minf(z1, town._river_center() - town._river_half())), Vector2(maxf(z0, town._river_center() + town._river_half()), z1)]
	elif board.level == 6:
		slices = [Vector2(z0, minf(z1, Town.TERRACE_EDGE)), Vector2(maxf(z0, Town.TERRACE_EDGE), z1)]
	for span in slices:
		if span.y <= span.x:
			continue
		var at := point((x0 + x1) / 2.0, (span.x + span.y) / 2.0)
		town._flat_patch(PackedVector2Array([Vector2(x0, span.x), Vector2(x1, span.x), Vector2(x1, span.y), Vector2(x0, span.y)]), at.y + 0.003 + layer * 0.004, color).set_meta("weather_surface",TownConditions.Surface.GROUND if color.g > color.r else TownConditions.Surface.PAVING)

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
	var shade := GLASS.lightened(0.035 * posmod(roundi(at.x * 13 + at.y * 17 + at.z * 19), 4))
	town.box(parent, at, size, shade).set_meta("weather_surface", TownConditions.Surface.WINDOW)

func tree(at: Vector3, scale_value: float = 1.0, pine: bool = false) -> void:
	if deferring_trees:
		planting.append({"at": at, "scale": scale_value, "pine": pine})
		return
	var group := site("Tree", at, Vector2.ONE * scale_value, 1.65 * scale_value)
	if group == null:
		return
	town._shadow(group, Vector3(0.13, 0.037, 0.13), Vector2(1.55, 1.45) * scale_value)
	town.box(group, Vector3(0, 0.37, 0) * scale_value, Vector3(0.16, 0.74, 0.16) * scale_value, Color("#86694e"))
	# Keep the crown inside the original sightline-tested lot. Vary the
	# silhouette and sunlit side using the planting position, never traffic RNG.
	var variant := posmod(roundi(at.x*27.0+at.z*17.0),7)
	var height := scale_value * (0.83+variant*0.027)
	var leaf := town.tree_colors[0].lerp(town.tree_colors[1],0.085*variant)
	if pine:
		for i in 3:
			var radius := (0.49-0.103*i)*scale_value
			var key := "fir-%s" % Vector2(radius,height)
			if not town.meshes.has(key):
				var tier := CylinderMesh.new()
				tier.height = 0.68*height
				tier.bottom_radius = radius
				tier.top_radius = radius*0.08
				tier.radial_segments = 7
				tier.rings = 0
				town.meshes[key] = tier
			var tint := leaf.lerp(town.tree_colors[2],i*0.19)
			var crown := town._mesh(group,Vector3.UP*(0.64+i*0.32)*height,town.meshes[key],town._material(tint))
			crown.set_meta("weather_surface",TownConditions.Surface.FOLIAGE)
	else:
		var flip := 1.0 if variant%2==0 else -1.0
		for i in 3:
			var offset: Vector3 = [Vector3(0,0.89,0),Vector3(-0.14*flip,1.28,-0.11),Vector3(0.22*flip,1.05,0.20)][i]
			var size: Vector3 = [Vector3(0.91,0.70,0.87),Vector3(0.65,0.64,0.64),Vector3(0.51,0.53,0.50)][i]
			var color := leaf.lerp(town.tree_colors[2],i*0.35)
			town.rounded(group,offset*height,size*height,color,0.14*height).set_meta("weather_surface",TownConditions.Surface.FOLIAGE)

## Extend the authored district along its real streets. Candidates follow
## straight runs of frontage and share the walk. Their scale and use come from
## the neighborhood. Lots are evaluated before any mesh or incidental tree.
func extend_frontage(kind: String, maximum: int) -> void:
	var residential := kind in ["homes", "coast"]
	var planted := kind in ["forest", "park", "farm"]
	var commercial := kind in ["city", "shops", "terminal"]
	var industrial := kind == "works"
	var candidates: Array[Dictionary] = []
	var right := town.camera.global_basis.x
	var up := town.camera.global_basis.y
	# Reserve adjoining parcels through the cropped edges as well as inside
	# the union of the supported portrait views.
	var frame := town.scenery_bounds.grow(1.55)
	for lane in range(board.lane_count()):
		var limits := town._road_limits(lane)
		var progress := ceilf((limits.x + 2.5) / 2.25) * 2.25
		while progress < limits.y - 2.5:
			var center := board.world(lane, progress)
			var forward := board.heading_at(lane, progress)
			var before := board.heading_at(lane, progress - 1.9)
			var after := board.heading_at(lane, progress + 1.9)
			if absf(forward.y) > 0.02 or before.dot(after) < 0.996 or absf(center.y - town._terrain_height(center)) > 0.04:
				progress += 2.25
				continue
			for side in [-1, 1]:
				var normal: Vector3 = forward.cross(Vector3.UP).normalized() * side
				var facing: Vector3 = -normal
				var yaw := atan2(facing.x, facing.z)
				var depth := 3.0 if industrial or commercial else 2.65
				for row in range(2):
					var front_anchor := center + normal * (1.62 + depth / 2)
					var at: Vector3 = front_anchor + normal * row * (depth + 0.55)
					var projected := Vector2(at.dot(right), at.dot(up))
					if not frame.has_point(projected):
						continue
					if absf(at.x) > Town.WORLD_EXTENT - 4 or absf(at.z) > Town.WORLD_EXTENT - 4:
						continue
					# Favor actual visible frontage first, then the next row of
					# properties and the partly cropped continuation.
					var focus := town.scenery_focus
					var normalized := (projected - focus.get_center()).abs() / focus.size
					var edge_distance := maxf(normalized.x, normalized.y)
					var priority := 1.0 - absf(edge_distance - 0.39) * 2.0 - row * 0.18
					candidates.append({"position": at, "yaw": yaw, "depth": depth, "priority": priority, "row": row, "front_anchor": front_anchor, "order": candidates.size()})
			progress += 2.25
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.order < b.order if is_equal_approx(a.priority, b.priority) else a.priority > b.priority)
	var added := 0
	var open_courts: Array[Dictionary] = []
	for candidate in candidates:
		if added >= maximum:
			break
		var at: Vector3 = candidate.position
		var yaw: float = candidate.yaw
		var depth: float = candidate.depth
		if candidate.row == 1:
			var connected := false
			for existing in footprints:
				if existing.height > 0.3 and existing.position.distance_to(candidate.front_anchor) < 2.7:
					connected = true
					break
			if not connected:
				continue
		var height := frontage_height(kind, at, int(candidate.row), added)
		if planted:
			height = 1.65 if kind == "forest" or (kind == "park" and added % 3 == 2) else 0.62
		var width := 4.35 if commercial or industrial or residential else 3.85
		var size := Vector2(width, depth)
		if not conflicts(at, size, yaw, height).is_empty() or _hides_approach(at, size, yaw, height):
			height = frontage_fallback_height(kind, height)
			width = 2.6
			size.x = width
			if not conflicts(at, size, yaw, height).is_empty() or _hides_approach(at, size, yaw, height):
				if not planted and candidate.row == 0:
					open_courts.append(candidate)
				continue
		var group := site("Outer" + kind.capitalize(), at, size, height, yaw)
		if group == null:
			continue
		if planted:
			planting_lot(group, size, kind, added)
		else:
			frontage_lot(group, size, kind, height, added)
			if candidate.row == 1:
				var from := group.to_global(Vector3(-size.x / 2, 0.0, size.y / 2 + 0.20))
				var to := group.to_global(Vector3(size.x / 2, 0.0, size.y / 2 + 0.20))
				if _road_clear((from + to) / 2, Vector2(size.x, 0.38), yaw, 0.05):
					path(from, to, 0.38, Color("#c8c5af"), 4)
		added += 1
	# Fill the low spaces where a building would obscure traffic. A broad
	# planted or paved forecourt continues the same frontage and leaves the
	# sightline above it open. It never competes with a required building.
	var courts := 0
	for candidate in open_courts:
		if courts >= 8:
			break
		var size := Vector2(3.0, candidate.depth)
		if not conflicts(candidate.position, size, candidate.yaw, 0.29).is_empty():
			continue
		var court := site("OuterCourtyard", candidate.position, size, 0.29, candidate.yaw)
		if court:
			courtyard_lot(court, size, kind, courts)
			courts += 1

func frontage_height(kind: String, _at: Vector3, _row: int, _variant: int) -> float:
	return 1.75 if kind in ["homes", "coast"] else (2.35 if kind in ["city", "shops", "terminal"] else 1.55)

func frontage_fallback_height(_kind: String, height: float) -> float:
	return height

func courtyard_lot(group: Node3D, size: Vector2, kind: String, variant: int) -> void:
	var residential := kind in ["homes", "coast"]
	var w := size.x
	var d := size.y
	var tint := LAWN.lightened(0.10) if residential else Color("#c5c4b2")
	town.box(group, Vector3(0, 0.027, 0), Vector3(w, 0.045, d), tint)
	town.box(group, Vector3(0, 0.057, d * 0.16), Vector3(w - 0.12, 0.04, d * 0.62), WALK)
	for side in [-1, 1]:
		town.box(group, Vector3(side * (w / 2 - 0.18), 0.13, -d * 0.10), Vector3(0.27, 0.24, d * 0.70), HEDGE)
	town.box(group, Vector3(0, 0.13, -d / 2 + 0.15), Vector3(w, 0.25, 0.25), HEDGE)
	if variant % 2 == 0:
		for x in [-0.62, 0.62]:
			town.box(group, Vector3(x, 0.16, 0.03), Vector3(0.83, 0.25, 0.62), SOIL if residential else STONE)
			town.box(group, Vector3(x, 0.26, 0.03), Vector3(0.65, 0.05, 0.46), HEDGE.lightened(0.12))
			if residential:
				for j in 3:
					var flower := Color("#f3a633") if x<0 else Color("#de5747")
					town.box(group,Vector3(x+(j-1)*0.20,0.281,0.03),Vector3(0.15,0.018,0.26),flower)
	else:
		town.box(group, Vector3(0, 0.08, -d * 0.02), Vector3(1.12, 0.12, 0.82), STONE)
		town.box(group, Vector3(0, 0.15, -d * 0.02), Vector3(0.93, 0.018, 0.64), WATER).set_meta("weather_surface", TownConditions.Surface.WATER)

## Protect incoming and departing cars wherever the new street wall is seen
## in the supported crops. The existing queue check remains stricter.
func _hides_approach(at: Vector3, size: Vector2, yaw: float, height: float) -> bool:
	if height < 0.60:
		return false
	var view_direction := town.camera.global_basis.z.rotated(Vector3.UP, -yaw)
	var volume := AABB(Vector3(-size.x / 2, 0, -size.y / 2), Vector3(size.x, height, size.y))
	for sample in roads:
		if sample.distance_squared_to(at) > 90.0:
			continue
		if not town._visible_scenery(sample):
			continue
		var local := (sample + Vector3.UP * 0.32 - at).rotated(Vector3.UP, -yaw)
		if volume.intersects_segment(local, local + view_direction * 12.0) != null:
			return true
	return false

func frontage_lot(group: Node3D, size: Vector2, kind: String, height: float, variant: int) -> void:
	var residential := kind in ["homes", "coast"]
	var industrial := kind == "works"
	var w := size.x
	var d := size.y
	var tone: Color = [Color("#d9c3a6"), Color("#bac7bd"), Color("#bb9179"), Color("#e1d3b7")][variant % 4]
	var roof: Color = [Color("#738b86"), Color("#a76850"), Color("#708994"), Color("#8c8870")][variant % 4]
	if kind == "coast":
		tone = [Color("#e4d0ac"), Color("#dfc1a5"), Color("#c5d5cd")][variant % 3]
		roof = [Color("#669ba4"), Color("#bc7b5e"), Color("#6f9997")][variant % 3]
	var base_color := Color("#a5bc90") if residential else Color("#c7c5b3")
	town.box(group, Vector3(0, 0.018, 0), Vector3(w, 0.036, d), base_color)
	town.box(group, Vector3(0, 0.046, d / 2 - 0.23), Vector3(w, 0.05, 0.43), WALK)
	var width := w - 0.24
	var depth := d - 0.83
	var z := -0.27
	var wall_height := height - 0.38
	if kind == "city":
		wall_height = height - 0.24
	elif kind in ["shops", "terminal"]:
		wall_height = height * 0.63
	elif industrial:
		wall_height = height - 0.22
	var divisions := 2 if (residential or kind == "shops") and width > 3.6 else 1
	var bay := width / divisions
	for i in range(divisions):
		var x := (i - (divisions - 1) / 2.0) * bay
		var h := wall_height * (0.88 if divisions > 1 and i == variant % 2 else 1.0)
		var color := tone.lightened(0.10 * i)
		var body_width := bay - (0.18 if residential else 0.035)
		town.box(group, Vector3(x, h / 2 + 0.05, z), Vector3(body_width, h, depth), color)
		if residential or kind == "shops":
			var rise := 0.25
			var roof_depth := depth / 2 + 0.05
			var style := posmod(variant+i+roundi(group.position.x*3+group.position.z*5),5)
			# The roof details sit below the ridge, on the street-facing pitch.
			var slope_angle := atan2(rise,roof_depth)
			if style in [0,1]:
				for panel in 3:
					var px := x+(panel-1)*body_width*0.20
					var tint := Color("#355572") if style==0 else Color("#477d87")
					town.box(group,Vector3(px,h+0.245,z+roof_depth*0.53),Vector3(body_width*0.18,0.045,roof_depth*0.48),tint).rotation.x=slope_angle
			elif style==2:
				town.box(group,Vector3(x-0.23*body_width,h+0.17,z+depth*0.25),Vector3(0.25,0.30,0.22),Color("#97564a"))
				town.box(group,Vector3(x-0.23*body_width,h+0.33,z+depth*0.25),Vector3(0.31,0.065,0.28),STONE)
			for slope in [-1, 1]:
				var plane := town.box(group, Vector3(x, h + rise / 2 + 0.065, z + slope * roof_depth / 2), Vector3(body_width + 0.05, 0.07, Vector2(roof_depth, rise).length()), roof.lightened(i * 0.08))
				plane.rotation.x = slope * slope_angle
				plane.set_meta("weather_surface",TownConditions.Surface.TERRACOTTA)
			# A low ridge and inset eaves keep the roof silhouette varied.
			town.box(group, Vector3(x, h + 0.30, z), Vector3(body_width + 0.05, 0.06, 0.07), roof.darkened(0.08))
			var gable := SurfaceTool.new()
			gable.begin(Mesh.PRIMITIVE_TRIANGLES)
			for side in [-1, 1]:
				var edge: float = x + side * body_width / 2
				var a := Vector3(edge, h + 0.045, z - depth / 2)
				var b := Vector3(edge, h + rise + 0.045, z)
				var c := Vector3(edge, h + 0.045, z + depth / 2)
				if side > 0:
					town._triangle(gable, a, c, b)
				else:
					town._triangle(gable, a, b, c)
			town._mesh(group, Vector3.ZERO, gable.commit(), town._material(color))
		else:
			town.box(group, Vector3(x, h + 0.10, z), Vector3(body_width + 0.10, 0.12, depth + 0.13), roof)
			town.box(group, Vector3(x + body_width * 0.20, h + 0.18, z - depth * 0.20), Vector3(0.50, 0.10, 0.36), STONE)
		var front := z + depth / 2
		if industrial:
			for door in range(maxi(1, floori(body_width / 1.33))):
				var offset := -body_width / 2 + 0.68 + door * 1.33
				town.box(group, Vector3(x + offset, 0.55, front + 0.025), Vector3(1.0, 1.0, 0.05), roof.darkened(0.21))
				town.box(group, Vector3(x + offset, 0.13, front + 0.18), Vector3(1.12, 0.12, 0.35), STONE)
		else:
			town.box(group, Vector3(x, 0.36, front + 0.025), Vector3(0.33, 0.62, 0.05), roof.darkened(0.25))
			for face in [-1, 1]:
				for wx in [-0.36, 0.36]:
					glass(group, Vector3(x + wx * body_width, h * 0.62, z + face * (depth / 2 + 0.025)), Vector3(minf(0.42, body_width * 0.22), 0.34, 0.035))
				if kind in ["city", "terminal"]:
					glass(group, Vector3(x, h - 0.35, z + face * (depth / 2 + 0.025)), Vector3(body_width * 0.78, 0.39, 0.035))
			if not residential and i % 2 == 0:
				town.box(group, Vector3(x, 0.94, front + 0.15), Vector3(body_width * 0.86, 0.08, 0.25), roof.lightened(0.12))
			if residential:
				var awning := Color("#e8c26a") if variant%2==0 else Color("#438880")
				if h > 0.86:
					town.box(group,Vector3(x,0.78,front+0.16),Vector3(0.68,0.07,0.31),awning).rotation.x=0.14
				for side in [-1,1]:
					glass(group,Vector3(x+side*(body_width/2+0.01),h*0.58,z),Vector3(0.025,0.31,depth*0.37))
				town.box(group, Vector3(x + body_width * 0.28, 0.14, front + 0.14), Vector3(0.40, 0.23, 0.22), HEDGE)
		if variant % 3 == 0 and i == 0 and not industrial:
			person(town, group, Vector3(x + 0.25, 0.06, d / 2 - 0.19), Color("#87949a"))
	# Every frontage entry meets this common strip inside the parcel. The
	# strip meets the street sidewalk at the reserved lot edge.
	var door := group.to_global(Vector3(0, 0, z + depth / 2))
	var end := group.to_global(Vector3(0, 0, d / 2))
	access_links.append({"id": str(group.name), "door": door, "end": end})

func planting_lot(group: Node3D, size: Vector2, kind: String, variant: int) -> void:
	var w := size.x
	var d := size.y
	var ground := Color("#9db681") if kind != "farm" else Color("#aeae76")
	town.box(group, Vector3(0, 0.018, 0), Vector3(w, 0.036, d), ground)
	if kind == "park" and variant % 3 == 1:
		town.box(group, Vector3(0, 0.055, 0), Vector3(w - 0.18, 0.06, d - 0.18), WALK)
		town.box(group, Vector3(0, 0.17, -d * 0.20), Vector3(w - 0.48, 0.28, 0.58), HEDGE)
		for side in [-1, 1]:
			town.box(group, Vector3(side * w * 0.25, 0.19, d * 0.17), Vector3(0.82, 0.11, 0.30), SOIL)
			town.box(group, Vector3(side * w * 0.25, 0.09, d * 0.17), Vector3(0.65, 0.18, 0.20), STONE)
		person(town, group, Vector3(0, 0.05, d * 0.16), Color("#a18d76"))
	elif kind == "forest" or (kind == "park" and variant % 3 == 2):
		for i in range(3):
			var x := (i - 1) * w * 0.27
			var z := (-0.24 if (i + variant) % 2 == 0 else 0.25) * d
			var h := 1.05 + 0.18 * ((i + variant) % 3)
			town.box(group, Vector3(x, 0.27, z), Vector3(0.15, 0.54, 0.15), Color("#836b52"))
			town.rounded(group, Vector3(x, h * 0.58, z), Vector3(0.72, h * 0.64, 0.76), town.tree_colors[0],0.16)
			town.rounded(group, Vector3(x, h, z), Vector3(0.48, h * 0.40, 0.47), town.tree_colors[1],0.12)
	elif kind == "park":
		town.box(group, Vector3(0, 0.045, 0), Vector3(0.52, 0.06, d), WALK)
		for side in [-1, 1]:
			town.box(group, Vector3(side * w * 0.27, 0.10, 0), Vector3(w * 0.33, 0.18, d - 0.3), HEDGE)
			for i in range(3):
				town.box(group, Vector3(side * w * 0.27, 0.27, (i - 1) * d * 0.26), Vector3(w * 0.22, 0.17, d * 0.16), [Color("#af9c76"), Color("#8dad79"), Color("#c7ae93")][(i + variant) % 3])
	else:
		for row in range(3):
			var z := (row - 1) * d * 0.27
			town.box(group, Vector3(0, 0.045, z), Vector3(w - 0.25, 0.06, d * 0.21), SOIL if kind == "farm" else ground.darkened(0.12))
			for i in range(floori(w / 0.69)):
				var x := -w / 2 + 0.39 + i * 0.69
				town.box(group, Vector3(x, 0.23, z), Vector3(0.47, 0.35, 0.37), HEDGE.lightened(0.09 * ((row + i) % 3)))
		town.box(group, Vector3(0, 0.12, d / 2 - 0.10), Vector3(w, 0.22, 0.18), HEDGE.darkened(0.04))

func finish_planting() -> void:
	deferring_trees = false
	for request in planting:
		tree(request.at, request.scale, request.pine)
	planting.clear()

func trees(from: Vector3, to: Vector3, count: int, scale_value: float = 1.0, pine: bool = false) -> void:
	for i in range(count):
		var fraction := float(i) / maxf(1, count - 1)
		# Keep an intentional row, with gaps for canopy size and access.
		if i > 0 and i < count - 1:
			fraction += [0.0, 0.16, -0.13, 0.08][i % 4] / (count - 1)
		tree(from.lerp(to, fraction), scale_value * [1.08, 0.85, 1.0, 1.17][i % 4], pine)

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
	town.box(group, Vector3(0, 0.08, 0), Vector3(w + 0.18, 0.14, d + 0.20), walls.darkened(0.20))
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
	var bays := maxi(1, roundi(w / (0.82 if style != "shed" else 1.50)))
	var bay := w / bays
	for i in range(bays):
		var x := -w / 2.0 + (i + 0.5) * bay
		if style == "shed":
			town.box(group, Vector3(x, height * 0.45 + 0.12, front + 0.014), Vector3(bay * 0.74, minf(height - 0.03, maxf(0.72, height * 0.89)), 0.04), roof.darkened(0.20))
			for line in range(4):
				town.box(group, Vector3(x, 0.24 + line * height * 0.16, front + 0.042), Vector3(bay * 0.72, 0.025, 0.018), roof.lightened(0.18))
		else:
			var window_height := height * 0.58 if style == "hall" else minf(0.38, height * 0.42)
			town.box(group, Vector3(x, height * 0.63 + 0.12, front + 0.022), Vector3(bay * 0.76, window_height + 0.08, 0.06), WALL)
			glass(group, Vector3(x, height * 0.63 + 0.12, front + 0.062), Vector3(bay * 0.62, window_height, 0.025))
			if style in ["terrace", "office"] and height > 1.1:
				glass(group, Vector3(x, 0.42, front + 0.044), Vector3(bay * 0.60, 0.38, 0.028))
		if style == "terrace" and i > 0 and i % 2 == 0:
			town.box(group, Vector3(x - bay / 2, height / 2 + 0.12, front + 0.03), Vector3(0.085, height, 0.075), walls.darkened(0.10))
		if style == "hall":
			town.box(group, Vector3(x, top + 0.19, -d * 0.10), Vector3(bay * 0.75, 0.06, d * 0.48), GLASS).set_meta("weather_surface", TownConditions.Surface.WINDOW)
	if style != "shed":
		town.box(group, Vector3(0, 0.43, front + 0.065), Vector3(minf(0.46, w * 0.30), 0.62, 0.06), roof.darkened(0.25))
		town.box(group, Vector3(0, 0.115, front + 0.065), Vector3(minf(0.60, w * 0.38), 0.14, 0.13), STONE)
	if style == "office":
		for y in [0.16, top - 0.12]:
			town.box(group, Vector3(0, y, 0), Vector3(w + 0.08, 0.075, d + 0.08), roof.lightened(0.20))
	if style in ["hall", "shop"]:
		if style == "shop":
			var stripes := maxi(4, roundi(w / 0.25))
			for i in range(stripes):
				var stripe_width := (w + 0.12) / stripes
				town.box(group, Vector3(-(w + 0.12) / 2 + (i + 0.5) * stripe_width, top - 0.11, front + 0.19), Vector3(stripe_width, 0.10, 0.35), roof if i % 2 == 0 else WALL)
		else:
			town.box(group, Vector3(0, top - 0.11, front + 0.19), Vector3(w + 0.12, 0.10, 0.35), roof.lightened(0.12))
		for i in range(bays + 1):
			town.box(group, Vector3(-w / 2 + i * bay, (top - 0.13) / 2, front + 0.27), Vector3(0.065, top - 0.13, 0.065), WALL)
	for side in [-1, 1]:
		for i in range(maxi(1, floori(d / 0.75))):
			var z := -d / 2.0 + (i + 0.5) * d / maxi(1, floori(d / 0.75))
			glass(group, Vector3(side * (w / 2 + 0.024), height * 0.63 + 0.12, z), Vector3(0.025, minf(0.40, height * 0.5), minf(0.43, d * 0.38)))
	# Visible rear elevations have utility doors, occupied windows and roof equipment.
	if style != "shed":
		for x in [-w * 0.25, w * 0.25]:
			glass(group, Vector3(x, 0.12 + height * 0.64, -front - 0.022), Vector3(minf(0.46, w * 0.28), minf(0.38, height * 0.45), 0.035))
		if style == "office" or style == "terrace":
			for floor in range(1, floori(height / 0.68)):
				for x in [-w * 0.26, w * 0.26]:
					glass(group, Vector3(x, 0.43 + floor * 0.68, front + 0.044), Vector3(minf(0.48, w * 0.24), 0.38, 0.028))
		else:
			town.box(group, Vector3(0, 0.39, -front - 0.03), Vector3(0.32, 0.61, 0.055), roof.darkened(0.20))
		if not gable and height > 1.05:
			town.box(group, Vector3(w * 0.24, top + 0.18, -d * 0.23), Vector3(minf(w * 0.28, 0.65), 0.16, 0.40), STONE.darkened(0.13))
	if style == "shop" or style == "hall":
		town.box(group, Vector3(0, 0.035, front + 0.18), Vector3(w + 0.10, 0.055, 0.34), WALK)
	if access > 0.0:
		var door := at + Vector3(0, 0, front).rotated(Vector3.UP, yaw)
		var end := access_end(door, yaw, access)
		path(door, end, minf(w * 0.8, 0.85), WALK)
		access_links.append({"id": str(group.name), "door": door, "end": end})
	return true

func access_end(door: Vector3, yaw: float, length: float) -> Vector3:
	var facing := Vector3(0, 0, 1).rotated(Vector3.UP, yaw)
	var end := door + facing * length
	# Align an entrance to the nearest sampled walk lying ahead. Keep the
	# authored local approach if this building serves a courtyard instead.
	var best := INF
	for sample in roads:
		if absf(sample.y - door.y) > 0.05:
			continue
		var offset := sample - door
		var along := offset.dot(facing)
		var across := (offset - facing * along).length()
		var distance := along - 1.40
		if across > 0.35 or distance < 0.30 or distance > length + 0.9:
			continue
		var candidate := door + facing * distance
		if not _land(candidate) or not _road_clear((door + candidate) / 2, Vector2(0.32, maxf(0.02, distance - 0.52)), yaw, 0.06):
			continue
		var error := absf(distance - length)
		if error < best:
			best = error
			end = candidate
	return end

func homes(id: String, from: Vector3, to: Vector3, count: int, yaw: float, walls: Color, roof: Color, height: float = 0.92) -> void:
	for i in range(count):
		var fraction := float(i) / maxf(1, count - 1)
		if i > 0 and i < count - 1:
			fraction += [0.0, 0.10, -0.12][i % 3] / (count - 1)
		var at := from.lerp(to, fraction)
		var wall_color := walls.lerp([Color("#cfb89a"), Color("#e4d8b9"), Color("#b7c5ae")][i % 3], 0.43)
		var roof_color := roof.lerp([Color("#9f7359"), Color("#708b8b"), Color("#747b68")][i % 3], 0.38)
		var storey: float = height + [0.0, 0.16, -0.04][i % 3]
		if board.level == 1:
			suburban_house(id + str(i), at, yaw, wall_color, roof_color, storey, i % 3)
		else:
			building(id + str(i), at, Vector2([1.58, 1.72, 1.48][i % 3], [1.63, 1.85, 1.55][i % 3]), storey, yaw, wall_color, roof_color, "house", 0.95)

func suburban_house(id: String, at: Vector3, yaw: float, walls: Color, roof: Color, height: float, variant: int = 0) -> void:
	var width := 1.9 if variant != 1 else 1.84
	var depth := 1.72 if variant != 2 else 2.02
	var garage := variant != 2
	var extent := Vector2(width + (1.06 if garage else 0.0) + 0.18, depth + 0.24)
	var group := site(id, at, extent, height + 0.64, yaw)
	if group == null:
		return
	var side := -1.0 if variant == 1 else 1.0
	var house_x := -side * 0.53 if garage else 0.0
	var garage_x := house_x + side * (width / 2 + 0.51)
	town._shadow(group, Vector3(0.12, 0.046, 0.20), extent + Vector2(0.35, 0.35))
	town.box(group, Vector3(house_x, height / 2 + 0.08, 0), Vector3(width, height, depth), walls)
	var roof_depth := depth / 2 + 0.09
	var rise := 0.39 if variant != 2 else 0.53
	var top := height + 0.08
	for slope in [-1, 1]:
		var plane := town.box(group, Vector3(house_x, top + rise / 2 + 0.06, slope * roof_depth / 2), Vector3(width + 0.16, 0.10, Vector2(roof_depth, rise).length()), roof.lightened(0.06 if slope > 0 else 0.0))
		plane.rotation.x = slope * atan2(rise, roof_depth)
		plane.set_meta("weather_surface",TownConditions.Surface.TERRACOTTA)
	var gable := SurfaceTool.new()
	gable.begin(Mesh.PRIMITIVE_TRIANGLES)
	for edge in [-1, 1]:
		var x: float = house_x + edge * width / 2
		var a := Vector3(x, top, -depth / 2)
		var b := Vector3(x, top + rise, 0)
		var c := Vector3(x, top, depth / 2)
		if edge > 0:
			town._triangle(gable, a, c, b)
		else:
			town._triangle(gable, a, b, c)
	town._mesh(group, Vector3.ZERO, gable.commit(), town._material(walls))
	town.box(group, Vector3(house_x - 0.46, top + 0.33, -0.19), Vector3(0.22, 0.48, 0.24), roof.darkened(0.23))
	if garage:
		town.box(group, Vector3(garage_x, 0.46, -0.08), Vector3(1.02, 0.92, 1.53), walls.darkened(0.05))
		town.box(group, Vector3(garage_x, 0.96, -0.08), Vector3(1.10, 0.12, 1.67), roof)
		town.box(group, Vector3(garage_x, 0.43, 0.70), Vector3(0.86, 0.78, 0.04), Color("#cec8b6"))
		for i in range(3):
			town.box(group, Vector3(garage_x, 0.24 + i * 0.19, 0.726), Vector3(0.84, 0.025, 0.018), STONE)
		var driveway := group.to_global(Vector3(garage_x, 0, 0.72))
		path(driveway, driveway + Vector3(0, 0, 1.22).rotated(Vector3.UP, yaw), 0.96, Color("#c6c7b9"))
	else:
		town.box(group, Vector3(house_x, 0.86, depth / 2 + 0.06), Vector3(1.20, 0.10, 0.22), roof)
	town.box(group, Vector3(house_x, 0.40, depth / 2 + 0.026), Vector3(0.34, 0.64, 0.05), roof.darkened(0.24))
	for face in [-1, 1]:
		for x in [-0.57, 0.57]:
			glass(group, Vector3(house_x + x, height * 0.67, face * (depth / 2 + 0.023)), Vector3(0.38, 0.39, 0.035))
			town.box(group, Vector3(house_x + x, height * 0.38, face * (depth / 2 + 0.033)), Vector3(0.43, 0.07, 0.08), WALL)
		for x in [-1, 1]:
			glass(group, Vector3(house_x + x * width / 2 + x * 0.022, height * 0.67, 0), Vector3(0.035, 0.35, 0.45))
	var door := group.to_global(Vector3(house_x, 0, depth / 2))
	var walk := door + Vector3(0, 0, 1.14).rotated(Vector3.UP, yaw)
	path(door, walk, 0.46)
	access_links.append({"id": str(group.name), "door": door, "end": walk})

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
	town.box(group, Vector3(0, 0.30, -0.12), Vector3(1.4, 0.49, 0.52), Color("#b78659"))
	for x in [-0.70, 0.70]:
		for z in [-0.42, 0.42]:
			town.box(group, Vector3(x, 0.50, z), Vector3(0.07, 1.0, 0.07), WALL)
	for i in range(6):
		town.box(group, Vector3(-0.69 + i * 0.276, 0.96, 0), Vector3(0.276, 0.10, 1.18), roof if i % 2 == 0 else WALL)
	for i in range(3):
		town.box(group, Vector3(-0.45 + i * 0.45, 0.59, -0.08), Vector3(0.36, 0.15, 0.30), Color("#d8ab60").lightened(i * 0.10))

	person(town, group, Vector3(0.43, 0, 0.39), Color("#839589"))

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
	var occupied := size.y >= 2.2 and size.x >= 2.5
	var group := site(id, at, size, 0.62 if occupied else 0.08, yaw)
	if group == null and occupied:
		occupied = false
		group = site(id, at, size, 0.08, yaw)
	if group == null:
		return
	town.box(group, Vector3(0, 0.032, 0), Vector3(size.x, 0.064, size.y), Color("#a5b0ad"))
	for side in [-1, 1]:
		var z: float = side * size.y * 0.29
		town.box(group, Vector3(0, 0.073, z + side * size.y * 0.15), Vector3(size.x - 0.2, 0.012, 0.05), Color("#e1dcc5"))
		for i in range(1, floori(size.x / 0.83)):
			var x := -size.x / 2 + 0.83 * i
			town.box(group, Vector3(x, 0.073, z), Vector3(0.045, 0.012, size.y * 0.30), Color("#e1dcc5"))

	if occupied:
		for i in range(floori(size.x / 0.83)):
			if i % 3 == 1:
				var x := -size.x / 2 + 0.415 + i * 0.83
				parked_car(town, group, Vector3(x, 0.075, -size.y * 0.29), Color("#839999") if i % 2 == 0 else Color("#b8aa91"))

static func parked_car(owner: Town, group: Node3D, at: Vector3, tint: Color) -> void:
	for x in [-0.26, 0.26]:
		for z in [-0.24, 0.24]:
			owner.box(group, at + Vector3(x, 0.09, z), Vector3(0.15, 0.17, 0.16), Color("#52615e"))
	owner.box(group, at + Vector3(0, 0.15, 0), Vector3(0.64, 0.15, 0.78), tint.darkened(0.09))
	owner.box(group, at + Vector3(0, 0.27, 0), Vector3(0.61, 0.22, 0.74), tint)
	owner.box(group, at + Vector3(0, 0.42, -0.04), Vector3(0.48, 0.18, 0.41), tint.lightened(0.16))
	for side in [-1, 1]:
		owner.box(group, at + Vector3(0, 0.39, side * 0.17 - 0.04), Vector3(0.44, 0.12, 0.035), Color("#58737a")).set_meta("weather_surface", TownConditions.Surface.WINDOW)

static func person(owner: Town, group: Node3D, at: Vector3, tint: Color, seated: bool = false) -> void:
	var torso := 0.22 if seated else 0.27
	owner.box(group, at + Vector3(0, torso / 2, 0), Vector3(0.13, torso, 0.11), tint.darkened(0.18))
	owner.box(group, at + Vector3(0, torso + 0.025, 0), Vector3(0.17, 0.16, 0.12), tint)
	owner.box(group, at + Vector3(0, torso + 0.15, 0), Vector3(0.115, 0.13, 0.12), Color("#c9ab8d"))

func visitors(id: String, at: Vector3, yaw: float, count: int = 3) -> void:
	var size := Vector2(count * 0.32 + 0.20, 0.60)
	var group := site(id, at, size, 0.50, yaw)
	if group == null:
		return
	for i in range(count):
		person(town, group, Vector3(-size.x / 2 + 0.25 + i * 0.32, 0, 0.10 * (i % 2)), [Color("#809490"), Color("#b5a082"), Color("#a38c89"), Color("#6f8491")][i % 4])

func garden_yard(id: String, at: Vector3, size: Vector2, yaw: float, variant: int = 0) -> void:
	var group := site(id, at, size, 0.62, yaw)
	if group == null:
		return
	town.box(group, Vector3(0, 0.019, 0), Vector3(size.x, 0.035, size.y), LAWN.lightened(0.06))
	town.box(group, Vector3(0, 0.044, size.y * 0.29), Vector3(size.x - 0.22, 0.05, size.y * 0.37), WALK)
	for side in [-1, 1]:
		town.box(group, Vector3(side * (size.x / 2 - 0.10), 0.16, 0), Vector3(0.17, 0.31, size.y), HEDGE)
	town.box(group, Vector3(0, 0.18, -size.y / 2 + 0.12), Vector3(size.x, 0.35, 0.22), HEDGE)
	if variant % 2 == 0:
		town.box(group, Vector3(0, 0.12, -size.y * 0.08), Vector3(size.x - 0.56, 0.17, size.y * 0.43), SOIL)
		for row in [-1, 1]:
			for i in range(3):
				town.box(group, Vector3((i - 1) * (size.x - 0.60) / 3, 0.24, -size.y * 0.08 + row * size.y * 0.10), Vector3((size.x - 0.60) / 4, 0.22, 0.24), HEDGE.lightened(0.14 * (i % 2)))
	else:
		town.box(group, Vector3(0, 0.34, -size.y * 0.12), Vector3(0.80, 0.08, 0.52), SOIL)
		town.box(group, Vector3(0, 0.18, -size.y * 0.12), Vector3(0.12, 0.32, 0.12), SOIL.darkened(0.10))
		for x in [-0.40, 0.40]:
			town.box(group, Vector3(x, 0.17, -size.y * 0.12), Vector3(0.18, 0.30, 0.46), WALL)
		person(town, group, Vector3(0.20, 0, size.y * 0.27), Color("#7c8f99"))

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
