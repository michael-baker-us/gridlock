class_name GapPolicy
extends RefCounted
## Bounded directional policy used by tests and the optional stress runner.

static func choose(model: Traffic) -> int:
	if model.continuous_flow:
		# Keep a high-pressure selection while the previous reservation
		# drains. Its bar is frozen, but the queue still needs the next green.
		var priority := -1
		var highest := model.warning_fraction()
		for lane in range(model.lane_count()):
			for segment in range(model.segment_count(lane)):
				var crossing := model.roads[lane].crossings[segment]
				var pressure := _service_pressure(model, lane, segment)
				if pressure < highest or model.gate_blocked(crossing,lane) or model.blocked_crossings[crossing] or model.automatic_crossing(crossing):
					continue
				if pressure < Traffic.CRITICAL_FRACTION and _feeds_dangerous_gate(model, lane, segment):
					continue
				var relief := model.held_exit_direction(lane, segment)
				priority = relief if relief >= 0 else model.direction_at(lane, segment)
				highest = pressure
		if priority >= 0:
			return priority
	var best := -1
	var best_value := -1.0
	var directions := [Traffic.NORTH, Traffic.EAST] if model.continuous_flow else range(Traffic.DIRECTIONS.size())
	for direction in directions:
		var value := 0.0
		for crossing in range(model.crossing_count()):
			for plan in model.swipe_groups(crossing, direction):
				var group := plan.cars
				var lead: Traffic.Vehicle = group.front()
				var pressure := _service_pressure(model, lead.lane, lead.segment)
				value += pressure * pressure * 80.0
				value += 3.0 + group.size() + model.warning[lead.lane][lead.segment] * 0.18
				value -= 12.0 * model.spill_risk(group)
				if pressure < Traffic.CRITICAL_FRACTION and _feeds_dangerous_gate(model, lead.lane, lead.segment):
					value -= 65.0
				if lead.segment > 0 and model.blocked_crossings[model.roads[lead.lane].crossings[lead.segment - 1]]:
					value += 12.0
				if lead.segment + 1 == model.segment_count(lead.lane):
					value += 1.5
		if value > best_value and value > 0.0:
			best = direction
			best_value = value
	# With a persistent light, stop feeding a closed approach even when
	# there is currently no cross traffic waiting for the other phase.
	if best < 0 and model.continuous_flow and (model.gate_state != Traffic.OPEN or not model.local_gates.is_empty()):
		for lane in range(model.lane_count()):
			if model.is_green(model.roads[lane].direction) and _feeds_dangerous_gate(model, lane, 0):
				return Traffic.EAST if Traffic.same_phase(model.roads[lane].direction, Traffic.NORTH) else Traffic.NORTH
	return best

static func _service_pressure(model: Traffic, lane: int, segment: int) -> float:
	var amount := model.queue_pressure(lane, segment)
	if not model.is_receiver(lane):
		return amount
	# Serve a receiver before the automatic transfer fills upstream.
	if model.level == Traffic.HIGHWAY:
		return maxf(amount, maxf(model.queue_pressure(0, 0), model.queue_pressure(1, 1)) * 0.95)
	if model.level == Traffic.EXPRESS:
		for car: Traffic.Vehicle in model.lanes[0]:
			if car.segment == 1 and not car.granted:
				if car.destination == lane:
					return maxf(amount, model.queue_pressure(0, 1) * 0.95)
				break
	return amount

static func _feeds_dangerous_gate(model: Traffic, lane: int, segment: int) -> bool:
	var next := segment + 1
	if next >= model.segment_count(lane) or not model.gate_blocked(model.roads[lane].crossings[next],lane):
		return false
	var remaining := model.closure_remaining(model.roads[lane].crossings[next])
	var load := model.occupancy(lane, next)
	var incoming := model.occupancy(lane, segment)
	# Conservative forecast for a potentially long queue. Allow about two
	# seconds of travel before newly released traffic reaches the stop.
	var projected: int = model.pressure[lane][next] + load * remaining + incoming * maxi(0, remaining - 120)
	return projected >= model.pressure_limit(lane, next) * Traffic.CRITICAL_FRACTION
