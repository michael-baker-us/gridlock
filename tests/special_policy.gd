extends RefCounted
## Test policies share the exact same dispatch interface.

static func choose(shift: SpecialShift, policy: int) -> int:
	if policy == 3:
		return -1
	if policy == 2:
		var directions := [Traffic.NORTH, Traffic.EAST, Traffic.WEST, Traffic.SOUTH]
		return directions[int(shift.tick / 45) % 4]
	if policy == 1 or policy == 4:
		for direction in [Traffic.EAST, Traffic.NORTH, Traffic.WEST, Traffic.SOUTH]:
			if shift.preview(direction).ok:
				return direction
		return -1
	if shift is CanalShift:
		var canal := shift as CanalShift
		if not canal.batch.is_empty():
			return -1
		var direction := Traffic.SOUTH if canal.high else Traffic.NORTH
		for candidate in [direction, Traffic.OPPOSITE[direction]]:
			var preview := shift.preview(candidate)
			if not preview.ok:
				continue
			var used := 0
			for id in preview.ids:
				used += shift.units[id].length
			var soon := false
			for unit in shift.units:
				if unit.state == "incoming" and unit.direction == candidate and unit.due - shift.tick <= 135 and used + unit.length <= 3:
					soon = true
			if soon and shift.deadline - shift.tick > 480:
				return -1
			return candidate
		return -1
	if shift is RailShift:
		var rail := shift as RailShift
		if rail.preview(Traffic.WEST).ok:
			return Traffic.WEST
		if rail.parked >= 0:
			if rail.parked_ready >= 0 and rail.preview(Traffic.EAST).ok:
				return Traffic.EAST
			if rail.preview(Traffic.EAST).ok and rail.owners.main >= 0:
				return Traffic.EAST
			return -1
		var freight_due := false
		for unit in shift.units:
			if unit.kind == "freight" and unit.state in ["incoming", "waiting"] and unit.brake_at - shift.tick <= 240:
				freight_due = true
		if freight_due and rail.preview(Traffic.NORTH).ok:
			return Traffic.NORTH
		if rail.preview(Traffic.EAST).ok and not freight_due:
			return Traffic.EAST
		return -1
	if shift.preview(Traffic.NORTH).ok:
		return Traffic.NORTH
	if shift.preview(Traffic.EAST).ok:
		var air := shift as AirShift
		var next := air.next_arrival()
		var departure := air.waiting(Traffic.EAST)[0]
		var protection := AirShift.DEPARTURE + (AirShift.WAKE if departure.kind == "heavy" else 0)
		if next == null or air.tick + protection <= next.slot:
			return Traffic.EAST
	return -1

