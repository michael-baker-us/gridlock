extends "res://tests/endurance_test.gd"
## A quick tour-wide clear and geometry check.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var flow := "--single" not in args
	var difficulty := 0
	var seed_value := 1725
	for arg in args:
		if arg.begins_with("--difficulty="):
			difficulty = int(arg.trim_prefix("--difficulty="))
		if arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
	var failures := 0
	var levels := range(WorldTour.FIRST,Traffic.LEVEL_COUNT)
	if "--advanced" in args: levels = [26,55,66]
	elif "--conversion" in args: levels = [38,62,67]
	elif "--expansion" in args: levels = range(69,Traffic.LEVEL_COUNT)
	var samples := 0
	for level in levels:
		var model := Traffic.new(seed_value, level, difficulty, flow)
		var result := ""
		for step in range(10800):
			if step % 45 == 0:
				model.swipe(GapPolicy.choose(model))
			model.step()
			model.take_events()
			if "--every-tick" in args or step % 5 == 0:
				result = validate(model)
				samples += 1
			if not result.is_empty() or model.completed or model.failed_lane >= 0:
				break
		var clear := result.is_empty() and model.completed
		failures += int(not clear)
		print("%d %s %d/%d @ %d %s" % [level, Traffic.LEVEL_NAMES[level], model.cleared, model.goal(), model.tick, result if not result.is_empty() else ("CLEAR" if model.completed else "FAIL %d/%d" % [model.failed_lane, model.failed_segment])])
	print("Tour %s difficulty %d: %d/%d clear, %d validated ticks" % ["Flow" if flow else "Single", difficulty, levels.size()-failures, levels.size(), samples])
	quit(int(failures > 0))
