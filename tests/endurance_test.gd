extends SceneTree
## Check geometry, accounting and capacity at each fixed step across layouts.

func validate(run: Traffic) -> String:
	if run.score != 10 * run.cleared:
		return "Score does not match cleared vehicles"
	for lane in range(run.lane_count()):
		for segment in range(run.segment_count(lane)):
			if run.occupancy(lane, segment) > Traffic.CAPACITY:
				return "Queue capacity exceeded"
		var preceding: Traffic.Vehicle = null
		for car: Traffic.Vehicle in run.lanes[lane]:
			if preceding != null and preceding.rear - car.front < Traffic.GAP - 0.001:
				return "Bumpers overlap"
			if car.segment < run.segment_count(lane) and not car.granted and car.front > run.stop_for(lane, car.segment) + 0.001:
				return "Car passed a closed crossing"
			preceding = car
	for crossing in range(run.crossing_count()):
		var owner := run.owners[crossing]
		for lane in range(run.lane_count()):
			var segment := run.roads[lane].crossings.find(crossing)
			if segment < 0:
				continue
			var stop := run.stop_for(lane, segment)
			for car: Traffic.Vehicle in run.lanes[lane]:
				if car.front > stop + 0.001 and car.rear < stop + Traffic.CROSS_HALF * 2 - 0.001:
					if owner == null or owner.lane != lane or car not in owner.cars:
						return "Unreserved intersection occupancy"
	return ""

func _initialize() -> void:
	var total_ticks := 0
	var multi := 0
	var completions := 0
	for seed_value in range(60):
		var level := seed_value % 4
		var model := Traffic.new(10000 + seed_value, level)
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
				push_error("Seed %d level %d tick %d: %s" % [seed_value, level + 1, model.tick, error])
				quit(1)
				return
			total_ticks += 1
			if model.completed or model.failed_lane >= 0:
				completions += int(model.completed)
				break
	print("Endurance: 60 runs, %d validated ticks, %d multi-crossing swipes, %d completed levels" % [total_ticks, multi, completions])
	quit()
