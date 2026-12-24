extends SceneTree

var checks := 0
var failures := 0
func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)

func _initialize() -> void:
	var one := ArrivalDirector.new(1701)
	var two := ArrivalDirector.new(1701)
	for tick in range(200, 7200, 120):
		one.next(2, tick)
		for lane in [0, 1]:
			check(one.next(lane, tick) == two.next(lane, tick), "Road sequences remain independent")
	for difficulty in range(ArrivalDirector.DIFFICULTY_NAMES.size()):
		for flow in [false, true]:
			_replay_difficulty(difficulty, flow)
	print("Playtest: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _replay_difficulty(difficulty: int, flow: bool) -> void:
	var model := Traffic.new(6, 3, difficulty, flow, difficulty != ArrivalDirector.Difficulty.BUSY)
	var path := "user://gridlock-global-replay-%d-%d.jsonl" % [difficulty, int(flow)]
	var session := PlaytestSession.new("global", path)
	session.begin_run(model)
	if difficulty == ArrivalDirector.Difficulty.BUSY:
		for frame in range(Traffic.START_DELAY + 30):
			model.step()
	for i in range(1500):
		if i % 15 == 0:
			var heading := GapPolicy.choose(model)
			if heading >= 0:
				var before := model.commands.size()
				var accepted := model.swipe(heading)
				session.gesture(model, heading, "accepted" if model.commands.size() > before else "unavailable", "touch", accepted)
		model.step()
		for event in model.take_events():
			session.event(model, event)
		if model.failed_lane >= 0:
			break
	session.end_run(model, "quit")
	session.close()
	var file := FileAccess.open(path, FileAccess.READ)
	check(file != null, "Log saved")
	if file != null:
		var replay: Traffic
		while not file.eof_reached():
			var line := file.get_line()
			if line.is_empty():
				continue
			var value: Variant = JSON.parse_string(line)
			check(value is Dictionary, "Valid JSONL record")
			if not value is Dictionary:
				continue
			if value.type == "run_start":
				check(int(value.difficulty) == difficulty, "Log records the run's difficulty")
				check(bool(value.continuous_flow) == flow, "Log records the traffic control mode")
				check(value.queue_overload == model.queue_overload, "Log records the loss rule")
				replay = Traffic.new(int(value.seed), int(value.level) - 1, int(value.difficulty), bool(value.continuous_flow), bool(value.queue_overload))
			elif value.type == "gesture" and value.outcome == "accepted":
				while replay.tick < int(value.tick) and replay.failed_lane < 0 and not replay.completed:
					replay.step()
				check(replay.tick == int(value.tick) and replay.swipe(int(value.direction)) == int(value.crossings), "Replay accepted global swipe")
			elif value.type == "run_end":
				while replay.tick < int(value.tick) and replay.failed_lane < 0 and not replay.completed:
					replay.step()
				check(replay.tick == int(value.tick) and replay.score == int(value.score) and replay.green_direction == model.green_direction, "Replay matches ending")
		file.close()
