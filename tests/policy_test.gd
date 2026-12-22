extends SceneTree
## Identical swipe cadence for three simple policies on held-out seeds.

const CADENCE := 45 # One swipe opportunity per 0.75 seconds.
const SEEDS := 20

func median(values: Array) -> float:
	values.sort()
	var middle := values.size() / 2
	return (float(values[middle - 1]) + float(values[middle])) / 2.0

func _initialize() -> void:
	var failures := 0
	var modes := [true] if "--flow-only" in OS.get_cmdline_user_args() else [false, true]
	for flow in modes:
		for difficulty in range(ArrivalDirector.DIFFICULTY_NAMES.size()):
			failures += compare_policies(difficulty, flow)
	quit(1 if failures else 0)

func compare_policies(difficulty: int, flow: bool) -> int:
	var failures := 0
	var control := "Continuous flow" if flow else "Single release"
	var levels := [4, 5] if "--gates-only" in OS.get_cmdline_user_args() else range(Traffic.LEVEL_COUNT)
	for level in levels:
		if "--two-lanes" in OS.get_cmdline_user_args() and level < Traffic.MAPLE:
			continue
		if "--spiral-only" in OS.get_cmdline_user_args() and level != Traffic.SPIRAL:
			continue
		if "--new-routes" in OS.get_cmdline_user_args() and level < Traffic.CLASSIC_LEVEL_COUNT:
			continue
		var cars := [[], [], []]
		var durations := [[], [], []]
		var completions := [0, 0, 0]
		var survivals := [0, 0, 0]
		var multi := [0, 0, 0]
		for seed_value in range(1725, 1725 + SEEDS):
			for policy in range(3):
				var run := Traffic.new(seed_value, level, difficulty, flow)
				var headings: Array[int] = []
				for road in run.roads:
					for heading in road.stop_directions:
						if heading not in headings:
							headings.append(heading)
				for t in range(9000):
					if t % CADENCE == 0:
						var direction := -1
						if policy == 0:
							direction = headings[int(t / CADENCE) % headings.size()]
						elif policy == 1:
							for heading in headings:
								if run.available(heading):
									direction = heading
									break
						else:
							direction = GapPolicy.choose(run)
						multi[policy] += int(run.swipe(direction) > 1)
					run.step()
					run.take_events()
					if run.completed or run.failed_lane >= 0:
						break
				cars[policy].append(run.cleared)
				durations[policy].append(run.tick * Traffic.DT)
				completions[policy] += int(run.completed)
				survivals[policy] += int(not run.completed and run.failed_lane < 0)
		# Finite levels must remain beatable at the benchmark cadence.
		# Coastal Loop is endless, so compare score and survival without
		# treating a 150-second survival as a required level clear.
		if Traffic.GOALS[level] > 0 and completions[2] < 18:
			failures += 1
		var median_cars := [median(cars[0]), median(cars[1]), median(cars[2])]
		var median_duration := [median(durations[0]), median(durations[1]), median(durations[2])]
		if Traffic.GOALS[level] == 0 and median_duration[2] <= median_duration[1]:
			failures += 1
		print("%s / %s level %d / %d seeds: median cars %s, median time %s, completions %s, sustained runs %s, multi-release %s (rotation / first available / pressure-aware)" % [control, ArrivalDirector.DIFFICULTY_NAMES[difficulty], level + 1, SEEDS, median_cars, median_duration, completions, survivals, multi])
	return failures
