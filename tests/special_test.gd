extends SceneTree
## Fixed-tick fixtures, held-out manifest comparison and exact-once awards.
const Policy = preload("res://tests/special_policy.gd")
var failures := 0
var checks := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func make_shift(key: String, seed_value: int, difficulty: int) -> SpecialShift:
	match key:
		"canal": return CanalShift.new(seed_value, difficulty)
		"pine_pass": return RailShift.new(seed_value, difficulty)
		_: return AirShift.new(seed_value, difficulty)

func move_to(shift: SpecialShift, target: int) -> void:
	shift.started = true
	while shift.tick < target and not shift.terminal():
		shift.step()


func run_policy(key: String, seed_value: int, difficulty: int, policy: int) -> Dictionary:
	var shift := make_shift(key, seed_value, difficulty)
	shift.started = true
	var ids := {}
	var score := 0
	var safe := true
	var cadence := 3 if policy == 4 else 45
	while not shift.terminal():
		if shift.tick % cadence == 0:
			var direction := Policy.choose(shift, policy)
			if direction >= 0:
				shift.dispatch(direction)
		shift.step()
		for event in shift.take_events():
			if event.kind == "score":
				safe = safe and not ids.has(event.id) and event.value >= 10 and event.value <= 25
				ids[event.id] = true
				score += event.value
		if shift is CanalShift:
			var boat := shift as CanalShift
			var spaces := 0
			for unit in boat.batch:
				spaces += unit.length
			safe = safe and spaces <= 3
			safe = safe and (boat.gate_open(false, shift.tick) == 0 or boat.gate_open(true, shift.tick) == 0)
		elif shift is RailShift:
			var train := shift as RailShift
			for id in train.owners.values():
				if id >= 0:
					safe = safe and shift.units[id].state in ["moving", "parked"]
		elif shift is AirShift:
			var active := 0
			for unit in shift.units:
				active += int(unit.state == "moving")
			safe = safe and active <= 1
	check(safe and score == shift.score and ids.size() == shift.cleared, "%s accounting and reservations, seed %d" % [key, seed_value])
	return {"clear": int(shift.completed), "score": shift.score, "tick": shift.tick, "summary": shift.summary()}

func fixtures() -> void:
	var boat := CanalShift.new(1725, 0)
	var opening := boat.preview(Traffic.NORTH)
	check(opening.ok and opening.ids.size() == 1, "Opening barge fits two spaces")
	move_to(boat, 60)
	check(boat.preview(Traffic.NORTH).ids.size() == 2, "Wait for launch to fill chamber")
	check(boat.dispatch(Traffic.NORTH), "Start full batch")
	check(not boat.dispatch(Traffic.SOUTH), "Occupied lock cannot reverse")
	move_to(boat, 120)
	check(is_zero_approx(boat.gate_open(false, boat.tick)) and is_zero_approx(boat.gate_open(true, boat.tick)), "Both gates close during lift")
	move_to(boat, 300)
	check(boat.cleared == 2 and boat.high and boat.skill_points == 10, "Both boats score after the cycle")
	check(boat.dispatch(Traffic.SOUTH), "Opposing trip uses matching level")
	move_to(boat, 540)
	check(boat.empty_ticks == 0, "Alternating does not reposition")
	var early := CanalShift.new(1725, 0)
	early.dispatch(Traffic.NORTH)
	move_to(early, 240)
	early.dispatch(Traffic.NORTH)
	check(early.empty_ticks == 120 and early.load_finish == 600, "Same direction incurs empty return")
	var rail := RailShift.new(1725, 0)
	check(rail.dispatch(Traffic.NORTH), "Divert local")
	move_to(rail, 120)
	check(rail.parked >= 0 and rail.units[rail.parked].state == "parked", "Local tail clear of main")
	check(rail.dispatch(Traffic.WEST), "Freight starts on main")
	check(not rail.dispatch(Traffic.EAST), "East switch held by freight")
	move_to(rail, 300)
	check(rail.dispatch(Traffic.EAST), "Local exits after tail")
	move_to(rail, 480)
	check(rail.cleared == 2 and rail.rolling_passes == 2 and rail.meets == 1, "Both rolling trains score")
	var late := RailShift.new(1725, 0)
	late.dispatch(Traffic.EAST)
	move_to(late, 240)
	check(late.dispatch(Traffic.WEST) and late.units[1].braked, "Late freight loses rolling credit")
	var air := AirShift.new(1725, 0)
	check(air.dispatch(Traffic.NORTH) and air.dispatch(Traffic.EAST), "Future landing allows short departure")
	move_to(air, 360)
	check(air.cleared == 2 and air.first_pass == 1 and air.fitted_departures == 1, "Fitted departure and landing finish")
	var busy := AirShift.new(1725, 0)
	busy.units[1].kind = "heavy"
	check(busy.dispatch(Traffic.NORTH) and not busy.dispatch(Traffic.EAST), "Protected landing rejects heavy")
	var missed := AirShift.new(1725, 0)
	missed.units[1].kind = "heavy"
	missed.dispatch(Traffic.EAST)
	move_to(missed, 240)
	check(missed.circuits == 1 and missed.units[0].laps == 1 and missed.units.size() == 10, "Go-around reuses aircraft ID")
	check(missed.wake_until == 300, "Wake lasts beyond takeoff")
	var edge := AirShift.new(1725, 0)
	edge.units[0].slot = 300
	edge.units[0].approach = 300
	edge.units[1].kind = "heavy"
	check(edge.dispatch(Traffic.NORTH) and edge.dispatch(Traffic.EAST), "Wake ending at landing tick fits")
	move_to(edge, 420)
	check(edge.cleared == 2, "Landing on wake boundary clears")
	var idle := CanalShift.new(1725, 0)
	move_to(idle, idle.deadline)
	check(idle.failed and idle.cleared == 0, "Idle expires")

func replay_trace(key: String, render_rate: int) -> Dictionary:
	var shift := make_shift(key, 1725, 0)
	shift.started = true
	var trace := []
	while not shift.terminal():
		if shift.tick % 45 == 0:
			var direction := Policy.choose(shift, 0)
			if direction >= 0:
				shift.dispatch(direction)
		shift.step()
		trace.append_array(shift.take_events())
		# Vary the number of presentation samples between simulation ticks.
		if render_rate != 30 or shift.tick % 2 == 0:
			for unit in shift.units:
				shift.pose(unit, shift.tick)
				if render_rate == 120:
					shift.pose(unit, shift.tick + 0.5)
		for direction in range(4):
			shift.preview(direction)
	var final_tick := shift.tick
	shift.step()
	check(shift.tick == final_tick and shift.take_events().is_empty(), key + " terminal state freezes")
	return {"commands": shift.commands.duplicate(), "events": trace, "score": shift.score, "tick": shift.tick}

func _initialize() -> void:
	fixtures()
	for key in SpecialShift.KEYS:
		var normal := replay_trace(key, 60)
		check(normal == replay_trace(key, 30) and normal == replay_trace(key, 120), key + " rendering cadence reproduces dispatch trace")
		for difficulty in range(3):
			var aggregate := []
			for policy in range(5):
				var totals := {"wins": 0, "held_out": 0, "score": 0, "ticks": 0}
				for i in range(40):
					var seed_value := 1725 + i if i < 20 else 9001 + i
					var result := run_policy(key, seed_value, difficulty, policy)
					totals.wins += result.clear
					if i >= 20:
						totals.held_out += result.clear
					totals.score += result.score
					totals.ticks += result.tick
				aggregate.append(totals)
			print("%s %d (informed / immediate / rotation / idle / spam): %s" % [key, difficulty, aggregate])
			check(aggregate[0].held_out >= 18 and aggregate[0].wins - aggregate[0].held_out >= 18 and aggregate[3].wins == 0, "Informed success and idle failure on " + key)
			for comparison in [1, 2, 4]:
				check(aggregate[0].wins > aggregate[comparison].wins or aggregate[0].score > aggregate[comparison].score, "Planning beats policy %d on %s" % [comparison, key])
	print("Specials: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
