extends MultiMeshInstance3D
## Four groups on the two painted diagonals. All positions are relative to
## the junction and derived from the signal clock, including after a pause.
const PEOPLE := 12
const PARTS := 6
const CURB := 2.8
const SPACING := 0.46
const SIDE := 0.22
const COATS := [Color("#e14742"), Color("#2b6fac"), Color("#ffc637"), Color("#197969"),
	Color("#a2498b"), Color("#fd7142"), Color("#22435d"), Color("#e69b26")]
const SKIN := [Color("#da9770"), Color("#a46b51"), Color("#f3c496")]

func _init() -> void:
	name = "Scramble"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	multimesh.mesh = cube
	multimesh.instance_count = PEOPLE * PARTS
	for person in range(PEOPLE):
		var coat: Color = COATS[person % COATS.size()]
		var hair := Color("#352834") if person % 4 else Color("#59362d")
		var pants := Color("#263648")
		var colors := [pants, pants, coat, SKIN[person % SKIN.size()], hair, coat.darkened(0.43)]
		for part in range(PARTS):
			multimesh.set_instance_color(person * PARTS + part, colors[part])

static func diagonal(index: int) -> Vector3:
	return Vector3(1, 0, 1 if index == 0 else -1).normalized()

func sync(gate: Traffic.LocalGate, tick: int, reduced: bool) -> void:
	var crossing := gate.state == Traffic.CLOSED
	var phase := clampf(float(tick - gate.started) / gate.duration, 0, 1)
	if reduced: phase = 0.5
	var setback := 0.0
	if gate.state == Traffic.OPEN and not reduced:
		var gather := smoothstep(0.0, 180.0, gate.due - tick)
		var leave := smoothstep(0.0, 90.0, tick - gate.deadline) if gate.cycle > 0 else 1.0
		setback = 0.38 * minf(gather, leave)
	for i in range(PEOPLE):
		var stripe := i / 6
		var direction := 1 if i % 6 < 3 else -1
		var rank := i % 3
		# Arriving at the opposite corner reverses the queue for the next
		# cycle. No one jumps back across the intersection on green.
		var axis := diagonal(stripe) * direction
		var side := axis.cross(Vector3.UP) * SIDE
		if gate.cycle % 2:
			axis = -axis
			rank = 2 - rank
		# Offset the second diagonal so the two waves miss each other
		# in the middle. Everyone reaches pavement before the light changes.
		var start := stripe * 44 + rank * 4
		var progress := clampf((phase * 180 - start) / 116.0, 0, 1) if crossing else 0.0
		var distance := lerpf(-CURB - rank * SPACING - setback, CURB + (2 - rank) * SPACING, progress)
		var stride := sin(progress * TAU * 6) if not reduced else 0.0
		_pose(i, axis * distance + side + Vector3.UP * 0.116, axis, stride)

func _pose(person: int, feet: Vector3, forward: Vector3, stride: float) -> void:
	var facing := Basis(Vector3.UP, atan2(-forward.x, -forward.z))
	var base := Transform3D(facing, feet)
	var first := person * PARTS
	for leg in range(2):
		var sign_x := 1 if leg else -1
		var pivot := Transform3D(Basis(Vector3.RIGHT, 0.49 * stride * sign_x), Vector3(sign_x * 0.055, 0.19, 0))
		_block(first + leg, base * pivot, Vector3(0,-0.095,0), Vector3(0.08,0.19,0.10))
	base.origin.y += absf(stride) * 0.018
	_block(first + 2, base, Vector3(0,0.29,0), Vector3(0.24,0.24,0.16))
	_block(first + 3, base, Vector3(0,0.47,-0.01), Vector3(0.17,0.16,0.17))
	_block(first + 4, base, Vector3(0,0.55,0), Vector3(0.19,0.073,0.19))
	_block(first + 5, base, Vector3(0,0.31,0.10), Vector3(0.16,0.17,0.07))

func _block(index: int, base: Transform3D, center: Vector3, size: Vector3) -> void:
	multimesh.set_instance_transform(index, base * Transform3D(Basis.from_scale(size), center))
