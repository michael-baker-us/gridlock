class_name GapPolicy
extends RefCounted
## Bounded directional policy used by tests and the optional stress runner.

static func choose(model: Traffic) -> int:
	if model.continuous_flow:
		# Keep a high-pressure selection while the previous reservation
		# drains. Its bar is frozen, but the queue still needs the next green.
		var priority := -1
		var highest := Traffic.ALERT_FRACTION
		for lane in range(model.lane_count()):
			for segment in range(model.segment_count(lane)):
				var crossing := model.roads[lane].crossings[segment]
				var pressure := model.queue_pressure(lane, segment)
				if pressure < highest or model.gate_blocked(crossing) or model.blocked_crossings[crossing]:
					continue
				priority = model.roads[lane].direction
				highest = pressure
		if priority >= 0:
			return priority
	var best := -1
	var best_value := -1.0
	var directions := [Traffic.NORTH, Traffic.EAST] if model.continuous_flow else range(Traffic.DIRECTIONS.size())
	for direction in directions:
		var value := 0.0
		for crossing in range(model.crossing_count()):
			var group := model.swipe_candidates(crossing, direction)
			if group.is_empty():
				continue
			var lead: Traffic.Vehicle = group.front()
			var pressure := model.queue_pressure(lead.lane, lead.segment)
			value += pressure * pressure * 80.0
			value += 3.0 + group.size() + model.warning[lead.lane][lead.segment] * 0.18
			value -= 12.0 * model.spill_risk(group)
			if lead.segment > 0 and model.blocked_crossings[model.roads[lead.lane].crossings[lead.segment - 1]]:
				value += 12.0
			if lead.segment + 1 == model.segment_count(lead.lane):
				value += 1.5
		if value > best_value and value > 0.0:
			best = direction
			best_value = value
	return best
