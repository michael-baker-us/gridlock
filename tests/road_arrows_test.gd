extends SceneTree
## The exported scenery and local roads share the same dynamic arrow batch.
const Arrows = preload("res://scripts/road_arrows.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func verify(model: Traffic, paint: Arrows, selected: int) -> void:
	paint.sync(model)
	var count := 0
	for i in range(paint.approaches.size()):
		var mark := paint.approaches[i]
		var direction := model.direction_at(mark.x, mark.y)
		var enabled: bool = direction == selected or (model.continuous_flow and selected >= 0 and Traffic.OPPOSITE[direction] == selected)
		var visible: bool = enabled and model.lane_enabled(mark.x) and not model.gate_blocked(mark.z, mark.x) and not model.blocked_crossings[mark.z]
		count += int(visible)
		check(bool(paint.shown & (1 << i)) == visible, "Unexpected arrow on board %d at %s" % [model.level, mark])
	check(paint.multimesh.visible_instance_count == count, "Only active arrows are rendered")

func _initialize() -> void:
	for board in range(Traffic.LEVEL_COUNT):
		var model := Traffic.new(1725, board, 2, true)
		var paint := Arrows.new()
		paint.setup(model)
		check(paint.marks.size() > 0 and paint.marks.size() < 64, "Every approach group fits the visibility mask")
		verify(model, paint, -1)
		for direction in range(4):
			model.phase.target = direction
			verify(model, paint, direction)
		model.blocked_crossings.fill(true)
		verify(model, paint, Traffic.SOUTH)
		model.blocked_crossings.fill(false)
		model.continuous_flow = false
		model.commands.append(Vector2i(model.tick, Traffic.NORTH))
		verify(model, paint, Traffic.NORTH)
		model.tick += Arrows.FLASH_TICKS
		verify(model, paint, -1)
		paint.free()
	var tokyo := Traffic.new(1725, 23, 2, true)
	var signs := Arrows.new()
	signs.setup(tokyo)
	tokyo.swipe(Traffic.NORTH)
	verify(tokyo, signs, Traffic.NORTH)
	tokyo.swipe(Traffic.WEST)
	verify(tokyo, signs, -1)
	for tick in Traffic.CHANGE_TICKS[2]:
		tokyo.step()
	verify(tokyo, signs, Traffic.WEST)
	tokyo.local_gates[0].state = Traffic.CLOSED
	verify(tokyo, signs, Traffic.WEST)
	verify(Traffic.new(1726, 23, 2, true), signs, -1)
	signs.free()
	print("Road arrows: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))
