extends SceneTree
## Compare bounded global directional policies, including multi-release rates.

func _initialize() -> void:
	var failures := 0
	for level in range(4):
		var totals := [0, 0, 0]
		var completions := [0, 0, 0]
		var multi := [0, 0, 0]
		for seed_value in range(20):
			for policy in range(3):
				var run := Traffic.new(1701 + seed_value, level)
				for t in range(7200):
					if t % 15 == 0:
						var direction := -1
						if policy == 0:
							direction = int(t / 15) % 4
						elif policy == 1:
							for heading in range(4):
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
				totals[policy] += run.cleared
				completions[policy] += int(run.completed)
		if level < 3 and completions[2] < 18:
			failures += 1
		print("Level %d / 20 seeds: cars %s, completions %s, multi-release %s (rotation / first available / pressure-aware)" % [level + 1, totals, completions, multi])
	quit(1 if failures else 0)
