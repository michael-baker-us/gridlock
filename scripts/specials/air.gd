class_name AirShift
extends SpecialShift
## Protect a future landing window while fitting taxi departures ahead of it.
const DEPARTURE := 180
const WAKE := 120
const LANDING := 120
const CIRCUIT := 480
const SPACING := 240
const NOTICE := 360
var runway_until := 0
var wake_until := 0
var reserved_id := -1
var circuits := 0
var first_pass := 0
var fitted_departures := 0

func _init(run_seed: int, mode: int) -> void:
	super(run_seed, mode)
	key = "beacon"
	deadline = [50, 46, 44][difficulty] * 60
	var offset := random.randi_range(0, 2) * 15
	for i in range(5):
		var mark: int = ([240, 750, 1125, 1530, 1920] if difficulty == 0 else [240, 780, 1200, 1560, 1980])[i]
		if i in [2, 3]:
			mark += offset
		var incoming := add_unit("arrival", Traffic.NORTH, 1, maxi(0, mark - NOTICE))
		incoming.slot = mark
		incoming.approach = mark
		var ready: int = ([0, 345, 780, 1200, 1560] if difficulty == 0 else [0, 900, 1320, 1710, 2160])[i]
		var heavy := (i == 1 if difficulty == 0 else i == 0) or (difficulty == 2 and i == 3)
		add_unit("heavy" if heavy else "departure", Traffic.EAST, 2 if heavy else 1, ready)
	admit()

func next_arrival() -> Unit:
	var next: Unit
	for unit in units:
		if unit.kind != "arrival" or unit.state not in ["waiting", "incoming"]:
			continue
		if next == null or unit.slot < next.slot:
			next = unit
	return next

func preview(direction: int) -> Dictionary:
	if direction == Traffic.NORTH:
		var next := next_arrival()
		if next == null or next.slot - tick > NOTICE:
			return denied("No arrival in view")
		if next.reserved:
			return denied("Landing already reserved")
		if reserved_id >= 0:
			return denied("Previous landing reserved")
		if maxi(runway_until, wake_until) > next.slot or tick >= next.slot:
			return denied("Runway occupied at arrival · go-around")
		return allowed("Protect landing in %.1fs" % ((next.slot - tick) / 60.0), [next])
	if direction == Traffic.EAST:
		var queue := waiting(Traffic.EAST)
		if queue.is_empty():
			return denied("No aircraft at taxi hold")
		if tick < maxi(runway_until, wake_until):
			return denied("Wait for runway and wake clearance")
		var plane := queue[0]
		var end := tick + DEPARTURE + (WAKE if plane.kind == "heavy" else 0)
		var next := next_arrival()
		if reserved_id >= 0 and end > units[reserved_id].slot:
			return denied("Landing reserved · hold departure")
		if next != null and next.slot - tick <= NOTICE and end > next.slot:
			return allowed("Departure forces arrival around", [plane])
		return allowed("%s departure · %.0fs clear" % ["Heavy" if plane.kind == "heavy" else "Light", (end - tick) / 60.0], [plane])
	return denied("→ Depart · ↑ Land")

func _commit(direction: int, next: Dictionary) -> void:
	var unit := units[next.ids[0]]
	if direction == Traffic.NORTH:
		unit.reserved = true
		reserved_id = unit.id
		return
	unit.start = tick
	unit.finish = tick + DEPARTURE
	unit.delay = maxi(0, tick - unit.due)
	unit.state = "moving"
	runway_until = unit.finish
	wake_until = unit.finish + (WAKE if unit.kind == "heavy" else 0)
	unit.bonus = reserved_id >= 0 and units[reserved_id].slot - wake_until <= 120
	fitted_departures += int(unit.bonus)

func go_around(unit: Unit) -> void:
	unit.laps += 1
	circuits += 1
	unit.reserved = false
	if reserved_id == unit.id:
		reserved_id = -1
	unit.start = tick
	var slot := tick + CIRCUIT
	var conflict := true
	while conflict:
		conflict = false
		for other in units:
			if other != unit and other.kind == "arrival" and other.state in ["waiting", "incoming"] and absi(slot - other.slot) < SPACING:
				slot = other.slot + SPACING
				conflict = true
	unit.slot = slot
	unit.due = slot - NOTICE
	unit.state = "incoming"
	events.append({"kind": "go_around", "id": unit.id, "tick": tick, "return": slot})

func advance_actions() -> void:
	for unit in units:
		if unit.state == "moving" and tick >= unit.finish:
			bank(unit)
	for unit in units:
		if unit.kind != "arrival" or unit.state not in ["waiting", "incoming"] or tick < unit.slot:
			continue
		if unit.reserved and tick >= maxi(runway_until, wake_until):
			unit.state = "moving"
			unit.start = tick
			unit.finish = tick + LANDING
			runway_until = unit.finish
			reserved_id = -1
			unit.reserved = false
			unit.delay = tick - unit.approach
			unit.bonus = unit.laps == 0
			first_pass += int(unit.bonus)
		else:
			go_around(unit)

func status() -> String:
	var next := next_arrival()
	var arrival := "No inbound" if next == null else "Arrival %.1fs%s" % [maxf(0, (next.slot - tick) / 60.0), " ✓" if next.reserved else ""]
	return "%s · %s" % ["Strip clear" if tick >= maxi(runway_until, wake_until) else "Clear in %.1fs" % ((maxi(runway_until, wake_until) - tick) / 60.0), arrival]

func hint() -> String:
	if tick >= runway_until and wake_until > tick:
		return "Wake fades in %.1fs · keep the next landing safe" % ((wake_until - tick) / 60.0)
	var next := next_arrival()
	if next != null and next.laps > 0 and next.slot - tick <= NOTICE:
		return "Returning plane · reserve its next landing ↑"
	var departure := preview(Traffic.EAST)
	if departure.ok:
		return departure.text + " · →"
	var arrival := preview(Traffic.NORTH)
	if arrival.ok:
		return arrival.text + " · ↑"
	return "→ Depart · ↑ Reserve next landing"

func efficient() -> bool:
	return completed and circuits == 0

func summary() -> String:
	return "%d first-pass landings · %d go-arounds" % [first_pass, circuits]

func pose(unit: Unit, at: float) -> Dictionary:
	if unit.state == "cleared":
		var since := at - unit.finish
		if since <= 60:
			if unit.kind == "arrival":
				return view(Vector3(-4.4 - since * 0.115, 0.03, -5.7), PI / 2)
			return view(Vector3(0, 2.83 + since * 0.04, -13.5 - since * 0.15), 0)
		return view(Vector3.ZERO, 0, false)
	if unit.kind == "arrival":
		if unit.state == "moving":
			var progress := fraction(at, unit.start, unit.finish)
			if progress < 0.63:
				return view(Vector3(0, 0.15 * (1.0 - progress), lerpf(5.4, -5.7, progress / 0.63)), 0)
			var turn := (progress - 0.63) / 0.37
			return view(Vector3(lerpf(0, -4.4, turn), 0.03, -5.7), lerpf(0, PI / 2, minf(1, turn * 3.0)))
		if unit.laps > 0 and at < unit.slot - NOTICE:
			var progress := fraction(at, unit.start, unit.slot - NOTICE)
			var points := [Vector3(0, 0.15, 5.4), Vector3(0.5, 1.9, -0.4), Vector3(5.4, 3.2, -3.5), Vector3(7.1, 3.2, 5.2), Vector3(4.5, 3.2, 14.0), Vector3(0, 3.2, 15.0)]
			var segment := mini(points.size() - 2, floori(progress * (points.size() - 1)))
			var t := progress * (points.size() - 1) - segment
			var a: Vector3 = points[maxi(0, segment - 1)]
			var b: Vector3 = points[segment]
			var c: Vector3 = points[segment + 1]
			var d: Vector3 = points[mini(points.size() - 1, segment + 2)]
			var point := b.cubic_interpolate(c, a, d, t)
			var tangent := b.cubic_interpolate(c, a, d, minf(1, t + 0.02)) - b.cubic_interpolate(c, a, d, maxf(0, t - 0.02))
			return view(point, atan2(-tangent.x, -tangent.z))
		if unit.slot - at <= NOTICE:
			var progress := fraction(at, unit.slot - NOTICE, unit.slot)
			return view(Vector3(0, lerpf(3.2, 0.15, progress), lerpf(15.0, 5.4, progress)), 0)
		return view(Vector3.ZERO, 0, false)
	if unit.state == "moving":
		var progress := fraction(at, unit.start, unit.finish)
		if progress < 0.25:
			return view(Vector3(lerpf(-4.3, 0, progress * 4.0), 0.03, 5.4), lerpf(-PI / 2, 0, progress * 4.0))
		return view(Vector3(0, 0.03 + maxf(0, progress - 0.65) * 8, lerpf(5.4, -13.5, (progress - 0.25) / 0.75)), 0)
	if unit.state == "incoming" and unit.due - at > 180:
		return view(Vector3.ZERO, 0, false)
	var index := waiting(Traffic.EAST).find(unit)
	var x := -4.3 - maxi(0, index) * 2.5
	if index < 0:
		x -= 3.0 * (1.0 - fraction(at, unit.due - 180, unit.due))
	return view(Vector3(x, 0.03, 5.4), -PI / 2, x > -12)
