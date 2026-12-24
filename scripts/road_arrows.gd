extends MultiMeshInstance3D
## Dynamic road paint. The static neighborhood is shared between control modes.

const FLASH_TICKS := 45
var approaches: Array[Vector3i] = [] # lane, segment, crossing
var marks: Array[Transform3D] = []
var shown := 0

func setup(model: Traffic) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Stem and triangular head face local -Z. Keep the paint on the asphalt
	# so passing vehicles, bridges and buildings naturally occlude it.
	var points := [Vector2(-0.08, 0.39), Vector2(0.08, 0.39),
		Vector2(0.08, -0.02), Vector2(-0.08, -0.02),
		Vector2(-0.27, -0.02), Vector2(0.27, -0.02), Vector2(0, -0.38)]
	for i in [0, 1, 2, 0, 2, 3, 4, 5, 6]:
		surface.add_vertex(Vector3(points[i].x, 0, points[i].y))
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = Color("#87f4bd")
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for lane in range(model.lane_count()):
		for segment in range(model.segment_count(lane)):
			var crossing := model.roads[lane].crossings[segment]
			if model.automatic_crossing(crossing):
				continue
			var stop := model.stop_for(lane, segment)
			_add_mark(model, lane, segment, stop - 0.68)
			# The approach mark remains readable behind a full opening queue.
			if segment == 0 and not model.is_receiver(lane):
				_add_mark(model, lane, segment, model.entrance_boundary(lane) - 0.65)
	multimesh = MultiMesh.new()
	multimesh.mesh = surface.commit()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.instance_count = marks.size()
	multimesh.visible_instance_count = 0

func _add_mark(model: Traffic, lane: int, segment: int, progress: float) -> void:
	var heading := model.heading_at(lane, progress)
	var position_on_road := model.world(lane, progress) + Vector3.UP * 0.107
	approaches.append(Vector3i(lane, segment, model.roads[lane].crossings[segment]))
	marks.append(Transform3D(Basis.looking_at(heading), position_on_road))

func sync(model: Traffic) -> void:
	var selected := -1
	if model.continuous_flow:
		selected = model.phase.current(model.tick)
	elif not model.commands.is_empty() and model.tick - model.commands.back().x < FLASH_TICKS:
		selected = model.commands.back().y
	var mask := 0
	if selected >= 0:
		for i in range(approaches.size()):
			var approach := approaches[i]
			var direction := model.direction_at(approach.x, approach.y)
			if direction != selected and not (model.continuous_flow and Traffic.same_phase(direction, selected)):
				continue
			if model.lane_enabled(approach.x) and not model.gate_blocked(approach.z, approach.x) and not model.blocked_crossings[approach.z]:
				mask |= 1 << i
	if mask == shown:
		return
	shown = mask
	var count := 0
	for i in range(marks.size()):
		if mask & (1 << i):
			multimesh.set_instance_transform(count, marks[i])
			count += 1
	multimesh.visible_instance_count = count
