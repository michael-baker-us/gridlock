extends SceneTree
## Check geometry, accounting and capacity at each fixed step across layouts.

## Check oriented vehicle bodies where a curved centerline changes their
## relative angle. Long vans must remain clear of the landscaped island.
func curved_overlap(run: Traffic, a: Traffic.Vehicle, b: Traffic.Vehicle) -> bool:
	var pa := a.front - a.length / 2.0
	var pb := b.front - b.length / 2.0
	var ha := run.heading_at(a.lane, pa)
	var hb := run.heading_at(b.lane, pb)
	var na := ha.cross(Vector3.UP)
	var nb := hb.cross(Vector3.UP)
	var difference := run.world(a.lane, pa) - run.world(b.lane, pb)
	if run.level in [Traffic.SKYWAY, Traffic.SPIRAL] or run.is_coastal_ring() or run.custom_network() or WorldTour.contains(run.level):
		# The taller van body and vehicle pitch must fit below the deck.
		if absf(difference.y) >= 0.82 + absf(ha.y) * a.length / 2.0 + absf(hb.y) * b.length / 2.0:
			return false
		# A climb compresses the apparent bumper distance in plan view.
		# Before flattening the headings, check for a separating axis
		# along either vehicle. Include the full roof and front trim.
		if a.lane == b.lane and (absf(ha.y) > 0.01 or absf(hb.y) > 0.01):
			var right_a := na.normalized()
			var right_b := nb.normalized()
			var up_a := right_a.cross(ha)
			var up_b := right_b.cross(hb)
			var centers := difference + (up_a - up_b) * 0.60
			for axis in [ha, hb]:
				var radius_a := absf(axis.dot(ha)) * (a.length / 2 + 0.08) + absf(axis.dot(right_a)) * 0.35 + absf(axis.dot(up_a)) * 0.65
				var radius_b := absf(axis.dot(hb)) * (b.length / 2 + 0.08) + absf(axis.dot(right_b)) * 0.35 + absf(axis.dot(up_b)) * 0.65
				if absf(centers.dot(axis)) > radius_a + radius_b:
					return false
		difference.y = 0.0
		ha = Vector3(ha.x, 0, ha.z).normalized()
		hb = Vector3(hb.x, 0, hb.z).normalized()
		na = ha.cross(Vector3.UP)
		nb = hb.cross(Vector3.UP)
	for axis in [ha, hb, na, nb]:
		var extent_a := absf(axis.dot(ha)) * a.length / 2.0 + absf(axis.dot(na)) * 0.335
		var extent_b := absf(axis.dot(hb)) * b.length / 2.0 + absf(axis.dot(nb)) * 0.335
		if absf(difference.dot(axis)) >= extent_a + extent_b - 0.008:
			return false
	return true

func validate(run: Traffic) -> String:
	if run.score != 10 * run.cleared + run.wait_points + run.nonstop_points + run.streak_points + run.city.points or run.wait_points < 0 or run.wait_points > 10 * run.cleared or run.nonstop_points != 5 * run.nonstop or run.nonstop > run.cleared:
		return "Score does not match cleared vehicles"
	for lane in range(run.lane_count()):
		if run.occupancy(lane) > run.capacity_for(lane):
			return "External approach capacity exceeded"
		var preceding: Traffic.Vehicle = null
		for car: Traffic.Vehicle in run.lanes[lane]:
			if preceding != null and preceding.rear - car.front < Traffic.GAP - 0.001:
				return "Bumpers overlap"
			if car.segment == Traffic.INCOMING_SEGMENT and car.front > run.entrance_boundary(lane) + 0.001:
				return "An incoming vehicle crossed the boundary without queue capacity"
			if car.segment >= 0 and car.segment < run.segment_count(lane) and not car.granted and car.front > run.stop_for(lane, car.segment) + 0.001:
				return "Car passed a closed crossing"
			if car.segment > 0 and car.rear < run.clearance_for(lane, car.segment - 1) - 0.001:
				return "Vehicle advanced before its rear cleared the previous crossing"
			var road := run.roads[lane]
			if road.route != null and preceding != null and curved_overlap(run, preceding, car):
				return "Vehicle bodies overlap on the shaped street"
			if road.bend != null and car.front > road.bend_start and car.rear < road.bend_end:
				if preceding != null and curved_overlap(run, preceding, car):
					return "Vehicle bodies overlap on a curved approach"
			if road.turn != null and car.front > road.turn_start and car.rear < road.turn_end:
				if preceding != null and curved_overlap(run, preceding, car):
					return "Vehicle bodies overlap on the curve"
				var progress := car.front - car.length / 2.0
				var position := run.world(lane, progress)
				var heading := run.heading_at(lane, progress)
				var normal := heading.cross(Vector3.UP)
				var to_island := run.centers[road.crossings.back()] - position
				var nearest := position + heading * clampf(to_island.dot(heading), -car.length / 2.0, car.length / 2.0) + normal * clampf(to_island.dot(normal), -0.335, 0.335)
				if nearest.distance_to(run.centers[road.crossings.back()]) < 0.92:
					return "Vehicle reaches the roundabout island"
			preceding = car
	for crossing in range(run.crossing_count()):
		var owner := run.owners[crossing]
		var closure := run.local_gate(crossing)
		for reservation in run.reservations_at(crossing):
			if (run.gate_state == Traffic.CLOSED and crossing in run.gate_crossings) or (closure != null and closure.kind != "convert" and closure.state == Traffic.CLOSED and (closure.lane_filter.is_empty() or reservation.lane in closure.lane_filter)):
				return "A timed crossing closed on traffic"
		for lane in range(run.lane_count()):
			var segment := run.roads[lane].crossings.find(crossing)
			if segment < 0:
				continue
			var stop := run.stop_for(lane, segment)
			for car: Traffic.Vehicle in run.lanes[lane]:
				if car.front > stop + 0.001 and car.rear < run.clearance_for(lane, segment) - 0.001:
					if not run.reservations_at(crossing).any(func(reservation: Traffic.Reservation) -> bool: return reservation.lane == lane and car in reservation.cars):
						return "Unreserved intersection occupancy"
	# A skewed junction can overlap another vehicle outside an axis-aligned
	# square. Check actual oriented bodies on separate routes whenever close.
	if run.multi_lane() or run.roads[0].route != null or run.level in [Traffic.HIGHWAY, Traffic.EXPRESS]:
		var positions: Array[PackedVector3Array] = []
		for lane in range(run.lane_count()):
			var points := PackedVector3Array()
			for car: Traffic.Vehicle in run.lanes[lane]:
				points.append(run.world(lane, car.front - car.length / 2.0))
			positions.append(points)
		for lane in range(run.lane_count()):
			for other in range(lane + 1, run.lane_count()):
				for i in range(positions[lane].size()):
					for j in range(positions[other].size()):
						if positions[lane][i].distance_squared_to(positions[other][j]) < 4.0 and curved_overlap(run, run.lanes[lane][i], run.lanes[other][j]):
							return "Vehicle bodies intersect across skewed streets"
	return ""

func _initialize() -> void:
	if "--trials-only" in OS.get_cmdline_user_args():
		quit(0 if run_trials() else 1)
		return
	var modes := [true] if "--flow-only" in OS.get_cmdline_user_args() else [false, true]
	for flow in modes:
		if not run_mode(flow):
			quit(1)
			return
	quit()

func run_trials() -> bool:
	var runs := 0
	var ticks := 0
	for level in Traffic.City.TRIALS:
		for flow in [true, false]:
			for difficulty in ArrivalDirector.DIFFICULTY_NAMES.size():
				var model := Traffic.new(23001 + level, level, difficulty, flow, true, "trial")
				for tick in 18000:
					if tick % 40 == 0:
						var heading := GapPolicy.choose(model)
						if heading >= 0:
							model.swipe(heading)
					model.step()
					model.take_events()
					var issue := validate(model)
					if not issue.is_empty():
						push_error("Trial %d flow %s difficulty %d tick %d: %s" % [level, flow, difficulty, tick, issue])
						return false
					if model.completed or model.failed_lane >= 0:
						break
				if not model.completed:
					push_error("Trial %d flow %s difficulty %d failed to finish" % [level, flow, difficulty])
					return false
				runs += 1
				ticks += model.tick
	print("Network trials: %d runs, %d validated ticks" % [runs, ticks])
	return true

func run_mode(flow: bool) -> bool:
	var control := "Continuous flow" if flow else "Single release"
	for difficulty in range(ArrivalDirector.DIFFICULTY_NAMES.size()):
		var total_ticks := 0
		var multi := 0
		var completions := 0
		var runs := 0
		for seed_value in range(10 * Traffic.LEVEL_COUNT):
			var level := seed_value % Traffic.LEVEL_COUNT
			if "--two-lanes" in OS.get_cmdline_user_args() and level < Traffic.MAPLE:
				continue
			if "--spiral-only" in OS.get_cmdline_user_args() and level != Traffic.SPIRAL:
				continue
			if "--new-routes" in OS.get_cmdline_user_args() and level < Traffic.CLASSIC_LEVEL_COUNT:
				continue
			if "--gates-only" in OS.get_cmdline_user_args() and level not in [4, 5]:
				continue
			runs += 1
			var model := Traffic.new(10000 + seed_value, level, difficulty, flow)
			var random := RandomNumberGenerator.new()
			random.seed = seed_value
			for t in range(10800):
				if t % 15 == 0:
					var heading := GapPolicy.choose(model) if seed_value % 5 != 0 else random.randi_range(0, 3)
					multi += int(model.swipe(heading) > 1)
				model.step()
				model.take_events()
				var error := validate(model)
				if not error.is_empty():
					push_error("%s difficulty %d seed %d level %d tick %d: %s" % [control, difficulty, seed_value, level + 1, model.tick, error])
					return false
				total_ticks += 1
				if model.completed or model.failed_lane >= 0:
					completions += int(model.completed)
					break
		print("Endurance %s / %s: %d runs, %d validated ticks, %d multi-crossing swipes, %d completed levels" % [control, ArrivalDirector.DIFFICULTY_NAMES[difficulty], runs, total_ticks, multi, completions])
	return true
