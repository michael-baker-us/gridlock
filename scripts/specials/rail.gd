class_name RailShift
extends SpecialShift
## Routes reserve the relevant switch and track sections until the tail clears.
var owners := {"west": -1, "main": -1, "siding": -1, "east": -1}
var parked := -1
var parked_ready := -1
var rolling_passes := 0
var meets := 0

func _init(run_seed: int, mode: int) -> void:
	super(run_seed, mode)
	key = "pine_pass"
	deadline = [48, 44, 42][difficulty] * 60
	var offset := random.randi_range(0, 2) * 15
	for i in range(3):
		var start_at := i * 540 + (offset if i > 0 else 0)
		var local := add_unit("local", Traffic.EAST, 2, start_at)
		local.brake_at = start_at + 180
		var mark := start_at + 180 - difficulty * 15
		var freight := add_unit("freight", Traffic.WEST, 4, maxi(0, mark - 105))
		freight.brake_at = mark
	for t in [1620, 1800]:
		var local := add_unit("local", Traffic.EAST, 2, t)
		local.brake_at = t + 180
	admit()

func sections_free(sections: Array) -> bool:
	for section in sections:
		if owners[section] >= 0:
			return false
	return true

func preview(direction: int) -> Dictionary:
	if direction == Traffic.WEST:
		var queue := waiting(Traffic.WEST)
		if queue.is_empty():
			return denied("No freight ready")
		if not sections_free(["east", "main", "west"]):
			return denied("Main line locked until the tail clears")
		return allowed("Freight through · %s" % ("braking" if tick > queue[0].brake_at else "rolling pass"), [queue[0]])
	if direction == Traffic.EAST and parked >= 0:
		var local := units[parked]
		if local.state != "parked" or not sections_free(["east"]):
			return denied("Wait for the last wagon at the east switch")
		return allowed("Local leaves the siding", [local])
	if direction in [Traffic.NORTH, Traffic.EAST]:
		var queue := waiting(Traffic.EAST)
		if queue.is_empty():
			return denied("No local ready")
		if parked >= 0:
			return denied("Siding occupied")
		if direction == Traffic.NORTH:
			if not sections_free(["west", "siding"]):
				return denied("West switch locked")
			return allowed("Park the two-car local", [queue[0]])
		if not sections_free(["west", "main", "east"]):
			return denied("Main line locked until the tail clears")
		return allowed("Local straight through", [queue[0]])
	return denied("↑ Siding · ← Freight · → Local")

func reserve(unit: Unit, sections: Array) -> void:
	for section in sections:
		owners[section] = unit.id

func release(unit: Unit, section: String) -> void:
	if owners[section] == unit.id:
		owners[section] = -1

func _commit(direction: int, next: Dictionary) -> void:
	var unit := units[next.ids[0]]
	var leaving := unit.state == "parked"
	var duration := 120
	if leaving:
		unit.delay += maxi(0, tick - parked_ready - 45) if parked_ready >= 0 else 0
		unit.bonus = unit.bonus and (parked_ready < 0 or tick <= parked_ready + 45)
		unit.track = "exit"
		reserve(unit, ["east"])
	elif direction == Traffic.NORTH:
		unit.track = "siding"
		parked = unit.id
		parked_ready = -1
		reserve(unit, ["west", "siding"])
	else:
		unit.track = "main"
		duration = 360 if unit.kind == "freight" else 240
		reserve(unit, ["west", "main", "east"])
		if unit.kind == "freight" and parked >= 0:
			meets += 1
	if not leaving:
		unit.origin = approach_distance(unit, tick)
		unit.braked = tick > unit.brake_at
		var recovery := mini(120, maxi(0, tick - unit.brake_at))
		unit.delay = maxi(0, tick - unit.brake_at) + recovery
		duration += recovery
		unit.bonus = not unit.braked
	unit.state = "moving"
	unit.start = tick
	unit.finish = tick + duration

func advance_actions() -> void:
	for unit in units:
		if unit.state != "moving":
			continue
		if unit.track == "main":
			var tail := path_pose(unit, tick, (unit.length - 1) * 1.13 + 0.54)
			if unit.kind == "freight" and tail.position.x < 4.9:
				release(unit, "east")
			elif unit.kind == "local" and tail.position.x > -4.9:
				release(unit, "west")
		if tick < unit.finish:
			continue
		if unit.track == "siding":
			release(unit, "west")
			unit.state = "parked"
		else:
			for section in owners:
				release(unit, section)
			if parked == unit.id:
				parked = -1
				parked_ready = -1
			rolling_passes += int(unit.bonus)
			bank(unit)
	if parked >= 0 and units[parked].state == "parked" and parked_ready < 0 and sections_free(["east"]):
		# A local waiting for the approaching freight gets a planned dwell.
		var inbound := waiting(Traffic.WEST)
		if inbound.is_empty() or inbound[0].brake_at < tick - 180:
			parked_ready = tick

func status() -> String:
	if parked >= 0:
		return "Siding occupied · %s" % ("east switch clear" if sections_free(["east"]) else "tail clearing")
	return "Main line %s · %d local · %d freight" % ["clear" if sections_free(["main"]) else "occupied", waiting(Traffic.EAST).size(), waiting(Traffic.WEST).size()]

func hint() -> String:
	for unit in units:
		if unit.kind == "freight" and unit.state in ["incoming", "waiting"] and unit.brake_at - tick <= 300:
			if tick >= unit.brake_at:
				return "Freight braking · wait for the track to clear"
			return "Freight braking mark in %.1fs · plan the meet" % ((unit.brake_at - tick) / 60.0)
	return "↑ Park local · ← Freight · → Local"

func efficient() -> bool:
	return completed and rolling_passes >= 2

func summary() -> String:
	return "%d rolling trains · %d passing meets" % [rolling_passes, meets]

func path_pose(unit: Unit, at: float, tail_offset: float = 0.0) -> Dictionary:
	var heading := -PI / 2 if unit.direction == Traffic.EAST else PI / 2
	var direction := 1.0 if unit.direction == Traffic.EAST else -1.0
	if unit.state == "cleared":
		var since := at - unit.finish
		if since < 60:
			var end_x := 10.0 + (unit.length - 2) * 0.65
			return view(Vector3(direction * (end_x + since * 0.12 - tail_offset), 0.14, 0), heading)
		return view(Vector3.ZERO, heading, false)
	if unit.state == "parked":
		return view(Vector3(0.85 - tail_offset, 0.14, -2.8), -PI / 2)
	if unit.state == "moving":
		var progress := fraction(at, unit.start, unit.finish)
		if unit.track == "main":
			var x := direction * lerpf(-unit.origin, 10.0 + (unit.length - 2) * 0.65, progress) - direction * tail_offset
			var z := incoming_z(x, direction)
			var slope := (incoming_z(x + 0.05, direction) - incoming_z(x - 0.05, direction)) / 0.1
			return view(Vector3(x, 0.14, z), atan2(-direction, -direction * slope))
		var start_x := -unit.origin if unit.track == "siding" else 0.85
		var end_x := 0.85 if unit.track == "siding" else 10.0
		var x := lerpf(start_x, end_x, progress) - tail_offset
		var z := siding_z(x) + incoming_z(x, 1.0)
		var slope := (siding_z(x + 0.05) + incoming_z(x + 0.05, 1.0) - siding_z(x - 0.05) - incoming_z(x - 0.05, 1.0)) / 0.1
		return view(Vector3(x, 0.14, z), atan2(-1.0, -slope))
	if unit.state == "incoming" and unit.due - at > 180:
		return view(Vector3.ZERO, heading, false)
	var place := waiting(unit.direction).find(unit)
	var distance := approach_distance(unit, at)
	if place > 0:
		distance += place * (unit.length * 1.15 + 0.4)
	return view(Vector3(-direction * (distance + tail_offset), 0.14, 1.6), heading, distance < 12)

func approach_distance(unit: Unit, at: float) -> float:
	if unit.kind == "local":
		return 6.4 + 5.0 * (1.0 - fraction(at, unit.due - 180, unit.due))
	if at < unit.due:
		return lerpf(15.0, 9.2, fraction(at, unit.due - 180, unit.due))
	if at < unit.brake_at:
		return lerpf(9.2, 7.4, fraction(at, unit.due, unit.brake_at))
	var brake := fraction(at, unit.brake_at, unit.brake_at + 120)
	return lerpf(7.4, 6.4, 1.0 - pow(1.0 - brake, 2.0))

func incoming_z(x: float, direction: float) -> float:
	return 1.6 * smoothstep(5.2, 6.4, -direction * x)

func siding_z(x: float) -> float:
	if x < -1.8:
		return -2.8 * smoothstep(-5.2, -1.8, x)
	return -2.8 * (1.0 - smoothstep(1.8, 5.2, x))

func pose(unit: Unit, at: float) -> Dictionary:
	return path_pose(unit, at)
