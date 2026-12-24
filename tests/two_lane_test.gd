extends SceneTree
## Focused regression cases for simultaneous lanes and shared exit storage.
var checks := 0
var failures := 0

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)

func fresh(board: int, flow: bool) -> Traffic:
	var run := Traffic.new(1725, board, 0, flow)
	run.due.fill(999999)
	for lane in run.lanes:
		lane.clear()
	return run

func add_waiting(run: Traffic, lane: int, segment: int = 0, units: int = 1, offset: float = 0.0) -> Traffic.Vehicle:
	var car := run._add_vehicle(lane, units, run.stop_for(lane, segment) - offset)
	car.segment = segment
	return car

func advance(run: Traffic, steps: int) -> void:
	for i in range(steps):
		run.step()

func _initialize() -> void:
	for direction in [Traffic.NORTH, Traffic.SOUTH]:
		var run := fresh(Traffic.MAPLE, true)
		var north := add_waiting(run, 0)
		var south := add_waiting(run, 1, 0, 2)
		var east := add_waiting(run, 2)
		check(run.swipe(direction) == 1 and run.reservations_at(0).size() == 2, "Either vertical swipe admits opposing lanes at one junction")
		check(north.granted and south.granted and not east.granted and run.commands.size() == 1, "Both lanes move on a single command")
		run.swipe(Traffic.EAST)
		check(not east.granted, "A conflicting green waits for both rears")
		for i in range(240):
			run.step()
			if east.granted:
				break
		check(north.scored and south.scored and east.granted, "The requested green starts after the last rear clears")
	var late := fresh(Traffic.MAPLE, true)
	add_waiting(late, 0)
	late.swipe(Traffic.NORTH)
	var arriving := add_waiting(late, 1)
	late.step()
	check(arriving.granted and late.reservations_at(0).size() == 2, "A later opposite arrival joins the active green")
	var single := fresh(Traffic.MAPLE, false)
	var opposite := add_waiting(single, 1)
	check(single.swipe(Traffic.NORTH) == 0 and not opposite.granted, "Single release selects the exact approach direction")
	check(single.swipe(Traffic.SOUTH) == 1 and opposite.granted, "Single release works with the other queue empty")

	for flow in [false, true]:
		var run := fresh(Traffic.STATION, flow)
		var left := add_waiting(run, 0)
		var right := add_waiting(run, 1)
		check(run.swipe(Traffic.NORTH) == 1 and run.reservations_at(0).size() == 2, "One swipe admits both dedicated turns")
		advance(run, 210)
		check(left.scored and left.lane == 3 and right.lane == 2 and right.segment == 1 and not right.scored, "Turn handoff retains IDs, scores only the final stop and shares the through lane")
		run.swipe(Traffic.EAST)
		advance(run, 240)
		check(right.scored and run.cleared == 2 and run.score == 10 * run.cleared + run.wait_points + run.nonstop_points + run.streak_points, "Second real stop scores the right-turning car exactly once")

		var full := fresh(Traffic.STATION, flow)
		var free_turn := add_waiting(full, 0)
		var held := add_waiting(full, 1, 0, 2)
		for i in range(full.capacity_for(2, 1)):
			add_waiting(full, 2, 1, 1, i * Traffic.UNIT)
		check(full.swipe(Traffic.NORTH) == 1 and free_turn.granted and not held.granted, "Full exit holds the right van while the left lane moves")
		check(full.held_exit_direction(1, 0) == Traffic.EAST, "Relief points at the actual downstream direction")
		advance(full, 30)
		check(full.pressure[1][0] > 0 and full.pressure[0][0] == 0 and full.blocked_count() == 0, "Held lane charges independently without a false gridlock")
		full.swipe(Traffic.EAST)
		advance(full, 240)
		full.swipe(Traffic.NORTH)
		check(held.granted, "Draining the downstream queue restores the right turn")
		advance(full, 210)
		check(held.lane == 2 and not held.scored, "Van transfers safely into the shared receiver")

		var small_gap := fresh(Traffic.STATION, flow)
		var van := add_waiting(small_gap, 1, 0, 2)
		for i in range(small_gap.capacity_for(2, 1) - 1):
			add_waiting(small_gap, 2, 1, 1, i * Traffic.UNIT)
		small_gap.swipe(Traffic.NORTH)
		check(not van.granted, "A one-unit hole cannot admit a two-unit van")
	print("Two-lane roads: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
