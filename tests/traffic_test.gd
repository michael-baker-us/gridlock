extends SceneTree

var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func quiet(model: Traffic) -> void:
	model.due.fill(999999)

func advance(model: Traffic, count: int) -> void:
	for i in range(count):
		model.step()

func green_arrivals() -> void:
	# Exercise actual scheduled arrivals for every supported direction.
	# Exclude competing traffic and gates so every stop line stays green.
	for level in range(Traffic.CLASSIC_LEVEL_COUNT):
		for difficulty in range(ArrivalDirector.DIFFICULTY_NAMES.size()):
			for direction in range(Traffic.DIRECTIONS.size()):
				var run := Traffic.new(1725, level, difficulty, true)
				if not run.roads.any(func(road: Traffic.Road) -> bool: return road.direction == direction):
					continue
				var opening := 0
				for lane in range(run.lane_count()):
					if run.roads[lane].direction == direction:
						opening += run.lanes[lane].size()
					else:
						run.lanes[lane].clear()
						run.due[lane] = 999999
				run.gate_due = 999999
				run.swipe(direction)
				var waited := false
				for t in range(1800):
					run.step()
					for lane in range(run.lane_count()):
						for car: Traffic.Vehicle in run.lanes[lane]:
							if car.segment < 0 or car.granted or car.scored:
								continue
							if car.front == car.previous and absf(car.front - run.stop_for(lane, car.segment)) < 0.001:
								waited = true
					if run.completed or run.failed_lane >= 0:
						break
				check(not waited and run.cleared > opening and run.commands.size() == 1,
					"Later arrivals pass open greens on level %d difficulty %d direction %d" % [level + 1, difficulty, direction])

func green_convoys() -> void:
	# A fresh car enters from offscreen every 20 ticks. The spacing is wider
	# than the curved-road gap but shorter than a crossing's clearance time.
	for level in [0, 1, 2, 6, 8, 9, 10]:
		var run := Traffic.new(1725, level, ArrivalDirector.Difficulty.NORMAL, true)
		var lane := 1 if level == 2 else 0
		quiet(run)
		for cars in run.lanes:
			cars.clear()
		var direction := run.roads[lane].direction
		check(run.swipe(direction) == 0 and run.green_direction == direction, "Green can be selected before traffic arrives")
		var spawned := 0
		var stopped := false
		var grants := 0
		for t in range(1200):
			if t < 160 and t % 20 == 0 and run._spawn_incoming(lane, 1):
				spawned += 1
			run.step()
			for car: Traffic.Vehicle in run.lanes[lane]:
				if car.front <= car.previous:
					stopped = true
			for event in run.take_events():
				if event.kind == "release" and event.automatic:
					grants += event.cars
		check(spawned >= 5 and not stopped, "Open green keeps arrivals moving through every stop on level %d" % (level + 1))
		check(grants == spawned * run.segment_count(lane) and run.commands.size() == 1, "One green grants each stop once per car")
		var expected := 0
		for i in range(spawned):
			expected += (20 + (5 if run.segment_count(lane) >= 2 else 0)) * mini(4, 1 + i / 3)
		check(run.cleared == spawned and run.score == expected and run.owners.count(null) == run.crossing_count(), "Convoy scores once per vehicle and releases every crossing")

	# Switch just after a new car joins a moving reservation. A third car
	# farther back must wait for another green, even as the first two clear.
	var light := Traffic.new(65, 0, ArrivalDirector.Difficulty.NORMAL, true)
	quiet(light)
	light.lanes[0].resize(1)
	light.swipe(Traffic.NORTH)
	var convoy := light.owners[0]
	var follower := light._add_vehicle(0, 1, light.stop_for(0) - Traffic.UNIT)
	var distant := light._add_vehicle(0, 1, light.stop_for(0) - 3.0 * Traffic.UNIT)
	light.step()
	check(light.owners[0] == convoy and follower.granted and not distant.granted, "Only a nearby follower joins the same reservation")
	check(light.swipe(Traffic.EAST) == 0, "Conflicting green waits for the convoy")
	var safe := true
	for t in range(300):
		light.step()
		if not follower.scored and light.owners[0] != convoy:
			safe = false
	check(safe and follower.scored and convoy.cars.is_empty(), "The final follower's rear bumper releases the crossing")
	check(light.cleared == 3 and not distant.granted and distant.stalled, "Cross traffic proceeds and the old green accepts no new cars")

	var gate := Traffic.new(74, 4, ArrivalDirector.Difficulty.NORMAL, true)
	quiet(gate)
	for cars in gate.lanes:
		cars.clear()
	var lead := gate._add_vehicle(0, 1, gate.stop_for(0, 1))
	lead.segment = 1
	gate.swipe(Traffic.NORTH)
	var next := gate._add_vehicle(0, 1, gate.stop_for(0, 1) - Traffic.UNIT)
	next.segment = 1
	gate.gate_due = 1
	gate.step()
	check(gate.gate_state == Traffic.DRAINING and not next.granted, "A draining bridge refuses new followers on green")
	advance(gate, 240)
	check(gate.gate_state == Traffic.CLOSED and lead.scored and not next.granted, "Only committed traffic clears before closure")
	advance(gate, 600)
	check(next.scored and gate.commands.size() == 1, "Waiting followers resume on the same green after reopening")

func green_phases() -> void:
	# Downtown's opposite-travel roads are separate streets. Both directions
	# share a phase, and the other pair must wait at red independently.
	for heading in [Traffic.NORTH, Traffic.SOUTH, Traffic.EAST, Traffic.WEST]:
		var run := Traffic.new(1725, 3, 0, true)
		quiet(run)
		var opening := 0
		var green_lanes: Array[int] = []
		for lane in range(run.lane_count()):
			var direction := run.roads[lane].direction
			if Traffic.same_phase(heading, direction):
				opening += run.lanes[lane].size()
				green_lanes.append(lane)
			else:
				run.lanes[lane].clear()
		check(run.swipe(heading) == 2, "Either swipe grants both opposite streets")
		var correct_phase := true
		for lane in range(run.lane_count()):
			correct_phase = correct_phase and run.is_green(run.roads[lane].direction) == (lane in green_lanes)
		check(correct_phase, "Only the two parallel directions are green")
		var seen: Dictionary = {}
		for t in range(720):
			if t == 90:
				for lane in green_lanes:
					check(run._spawn_incoming(lane, 2), "Later van enters the open phase from offscreen")
			run.step()
			for event in run.take_events():
				if event.kind == "release":
					check(Traffic.same_phase(event.direction, heading), "Every grant names an actual green travel direction")
					seen[event.direction] = true
		check(run.commands.size() == 1 and run.cleared == opening + 2 and seen.size() == 2, "One held phase clears both directions through every crossing including new arrivals")
	var switched := Traffic.new(1725, 3, 0, true)
	quiet(switched)
	switched.swipe(Traffic.NORTH)
	check(switched.is_green(Traffic.SOUTH) and not switched.is_green(Traffic.EAST), "Up selects both vertical directions")
	switched.swipe(Traffic.WEST)
	check(switched.is_green(Traffic.EAST) and switched.is_green(Traffic.WEST) and not switched.is_green(Traffic.NORTH) and not switched.is_green(Traffic.SOUTH), "Left switches both horizontal directions green")
	check(switched.owners[0] != null and switched.owners[2] != null, "Committed vertical traffic stays reserved during phase change")
	advance(switched, 240)
	check(not switched.overloaded, "Orthogonal phase change drains safely")

func continuous_flow_rules() -> void:
	var flow := Traffic.new(42, 0, ArrivalDirector.Difficulty.NORMAL, true)
	quiet(flow)
	flow.lanes[1].clear()
	check(flow.swipe(Traffic.NORTH) == 1 and flow.green_direction == Traffic.NORTH, "Swipe changes the global green light")
	advance(flow, 180)
	check(flow.cleared == 3 and flow.commands.size() == 1, "Opening green traffic clears normally")
	flow._admit(0, 1, true)
	advance(flow, 180)
	check(flow.cleared == 4 and flow.commands.size() == 1, "A later car crosses on the same green without another swipe")
	flow._admit(0, 1, true)
	flow.step()
	check(flow.owners[0] != null and flow.owners[0].lane == 0, "Automatic grants use the usual reservation")
	flow._admit(1, 1, true)
	check(flow.pressure_active(1, 0), "Red queues build pressure while a green reservation is moving")
	flow.blocked_crossings[0] = true
	check(not flow.pressure_active(1, 0), "A physical spillback pauses red-queue pressure")
	flow.blocked_crossings[0] = false
	check(flow.swipe(Traffic.EAST) == 0 and flow.green_direction == Traffic.EAST and flow.commands.size() == 2, "A player can preselect the next light during an occupied crossing")
	check(flow.owners[0].lane == 0, "Switching lights preserves the active reservation")
	check(not flow.pressure_active(1, 0), "Preselecting the next light pauses pressure while old traffic clears")
	advance(flow, 240)
	check(flow.cleared == 6 and flow.green_direction == Traffic.EAST, "The next green starts after the previous group clears")
	flow._admit(0, 1, true)
	advance(flow, 60)
	check(not flow.lanes[0].front().granted and flow.pressure[0][0] > 0, "Red traffic waits and builds pressure")
	check(flow.swipe(-1) == 0 and flow.green_direction == Traffic.EAST and flow.commands.size() == 2, "Invalid input does not change the green light")
	check(flow.swipe(Traffic.SOUTH) == 1 and flow.is_green(Traffic.NORTH) and flow.is_green(Traffic.SOUTH), "Down activates up even on an up-only street")
	advance(flow, 180)
	check(flow.cleared == 7 and flow.pressure[0][0] == 0, "Selecting the red road releases it and resets its pressure")
	for difficulty in range(ArrivalDirector.DIFFICULTY_NAMES.size()):
		for level in range(Traffic.LEVEL_COUNT):
			var held := Traffic.new(1725, level, difficulty, true)
			held.swipe(held.roads[0].direction)
			for frame in range(9000):
				held.step()
				if held.failed_lane >= 0 or held.completed:
					break
			# These two-way approaches can physically fill every exit before
			# the first red queue expires. Pin the loss type for this seed.
			var jam := (level in [81,99,111] and difficulty > 0) or (level == 74 and difficulty == 2)
			check(held.failed_lane >= 0 and held.overloaded != jam, "Holding one light ends level %d mode %d with the expected loss" % [level + 1, difficulty])
			if jam:
				check(held.blocked_count()==held.crossing_count(), "Every crossing contains a stopped car")
				for heading in Traffic.DIRECTIONS.size():
					check(not held.available(heading), "No swipe can relieve this gridlock")
	for level in [4, 5]:
		var gated := Traffic.new(61, level, ArrivalDirector.Difficulty.NORMAL, true)
		quiet(gated)
		for lane in range(1, gated.lane_count()):
			gated.lanes[lane].clear()
		gated.gate_due = 1
		gated.swipe(Traffic.NORTH)
		var closed_seen := false
		var closed_clear := true
		var reopened := false
		for frame in range(1800):
			gated.step()
			if gated.gate_state == Traffic.CLOSED:
				closed_seen = true
				for crossing in gated.gate_crossings:
					closed_clear = closed_clear and gated.owners[crossing] == null
			elif closed_seen and gated.gate_state == Traffic.OPEN:
				reopened = true
				break
		check(closed_seen and closed_clear, "Automatic green grants respect a closed gate")
		check(reopened and gated.green_direction == Traffic.NORTH and gated.commands.size() == 1, "Green selection persists through a timed obstacle")
		advance(gated, 300)
		check(gated.cleared == 3 and gated.failed_lane < 0, "Traffic flows automatically after the gate opens")

func nonstop_rules() -> void:
	# Initial waiting is allowed. A held green carries a van through all
	# three straight skewed stops, including the final rear clearance.
	for flow in [false, true]:
		var run := Traffic.new(1725, 8, 0, flow)
		quiet(run)
		for cars in run.lanes:
			cars.clear()
		run._admit(0, 2, true)
		var van: Traffic.Vehicle = run.lanes[0].front()
		run.started = true
		advance(run, 60)
		check(not van.stopped_between, "Initial wait is allowed for nonstop trip")
		run.swipe(Traffic.NORTH)
		if not flow:
			# Let the second stop go red long enough to halt the van.
			advance(run, 190)
			check(van.stopped_between, "Waiting at a later stop ends nonstop trip")
			run.swipe(Traffic.NORTH)
			advance(run, 190)
			run.swipe(Traffic.NORTH)
		advance(run, 500)
		check(run.cleared == 1 and run.score == 10 + Traffic.short_wait_bonus(van.stopped_ticks) + 5 * int(flow) and run.nonstop == int(flow), "Three-stop van scores once, nonstop only if rolling")
	var single := Traffic.new(1725, 0, 0, true)
	quiet(single)
	single.lanes[1].clear()
	single.swipe(Traffic.NORTH)
	advance(single, 240)
	check(single.cleared == 3 and single.nonstop == 0, "Single-crossing cars never earn nonstop credit")
	var simultaneous := Traffic.new(1725, 1, 0, true)
	quiet(simultaneous)
	for cars in simultaneous.lanes:
		cars.clear()
	var a := simultaneous._add_vehicle(0, 1, simultaneous.clearance_for(0, 1) + Traffic.UNIT)
	a.segment = 1
	a.granted = true
	simultaneous.owners[1] = Traffic.Reservation.new(0, 1, [a])
	var b := simultaneous._add_vehicle(1, 1, simultaneous.clearance_for(1, 0) + Traffic.UNIT)
	b.granted = true
	simultaneous.owners[0] = Traffic.Reservation.new(1, 0, [b])
	simultaneous.started = true
	simultaneous.cleared = simultaneous.goal() - 1
	simultaneous.score = simultaneous.cleared * 10
	simultaneous.step()
	check(simultaneous.completed and simultaneous.cleared == simultaneous.goal() + 1 and simultaneous.nonstop == 1 and simultaneous.score == (simultaneous.goal() - 1) * 10 + 45, "Winning tick counts simultaneous finishes exactly once")

func scoring_boundaries() -> void:
	for sample in [[0, 10], [29, 10], [30, 9], [120, 6], [299, 1], [300, 0], [600, 0]]:
		check(Traffic.short_wait_bonus(sample[0]) == sample[1], "Half-second decay boundary %d" % sample[0])
	var run := Traffic.new(1725, 1, 0, true)
	quiet(run)
	for cars in run.lanes:
		cars.clear()
	var car := run._add_vehicle(0, 1, run.stop_for(0))
	advance(run, 30)
	check(car.stopped_ticks == 0, "Countdown does not consume wait points")
	run.started = true
	advance(run, 15)
	advance(run, 15)
	check(car.stopped_ticks == 30 and run.score == 0, "Accumulated stops cost one point before any score is banked")
	run.swipe(Traffic.NORTH)
	advance(run, 600)
	var score_events := run.take_events().filter(func(event): return event.kind == "score")
	check(score_events.size() == 1 and run.score == 24 and run.wait_points == 9 and run.nonstop_points == 5, "Initial wait and Nonstop bonuses are independent")
	if score_events.size() == 1:
		var event: Dictionary = score_events[0]
		check(event.value == 24 and event.stopped_ticks == 30 and event.base == 10 and event.wait_bonus == 9 and event.nonstop_bonus == 5, "Score event reconciles to the trip ledger")
	run._score_trip(car, 1)
	check(run.score == 24 and run.take_events().is_empty(), "Repeated final clearance cannot bank points twice")

	var split := Traffic.new(1725, 1, 0, false)
	quiet(split)
	for cars in split.lanes:
		cars.clear()
	var delayed := split._add_vehicle(0, 1, split.stop_for(0))
	split.started = true
	advance(split, 15)
	split.swipe(Traffic.NORTH)
	for frame in range(500):
		if delayed.stopped_ticks >= 30:
			break
		split.step()
	check(delayed.segment == 1 and delayed.stopped_between and delayed.stopped_ticks == 30, "Two short stops accumulate one half-second of waiting")
	split.swipe(Traffic.NORTH)
	advance(split, 500)
	check(delayed.scored and split.score == 19 and split.nonstop == 0, "A pause between crossings costs Nonstop and decays the wait bonus")


func timed_gate_pressure() -> void:
	for level in [4, 5]:
		for flow in [false, true]:
			for difficulty in range(ArrivalDirector.DIFFICULTY_NAMES.size()):
				var run := Traffic.new(89, level, difficulty, flow)
				quiet(run)
				for cars in run.lanes:
					cars.clear()
				run.started = true
				run.gate_due = 1
				var van := run._add_vehicle(0, 2, run.stop_for(0, 1))
				van.segment = 1
				run.step()
				check(run.gate_state == Traffic.DRAINING and run.pressure[0][1] == 2, "A waiting van charges two spaces per tick during gate draining")
				check(run.swipe(Traffic.NORTH) == 0 and not van.granted, "Swiping cannot clear a closed gate or reset its queue")
				advance(run, Traffic.GATE_WARNING_TICKS)
				check(run.gate_state == Traffic.CLOSED and run.pressure[0][1] == 2 * run.tick, "Pressure continues through the transition to a closed gate")
				var before: int = run.pressure[0][1]
				advance(run, 60)
				check(run.pressure[0][1] == before + 120 and run.score == 0, "A stopped van keeps charging throughout closure")
				advance(run, run.gate_duration)
				check(run.gate_state == Traffic.OPEN and run.failed_lane < 0, "A small queue can wait safely until reopening")
				if not flow:
					run.swipe(Traffic.NORTH)
				check(van.granted and run.pressure[0][1] == 0, "A real grant after reopening clears the pressure")
				advance(run, 240)
				check(van.scored and run.cleared == 1 and run.score == 10 + Traffic.short_wait_bonus(van.stopped_ticks) and van.stopped_ticks >= 300, "The waiting vehicle safely clears and scores once")
				var missed := Traffic.new(89, level, difficulty, flow)
				quiet(missed)
				for cars in missed.lanes:
					cars.clear()
				missed.started = true
				missed.gate_due = 999999
				var load := missed.capacity_for(0, 1)
				for i in range(load):
					var car := missed._add_vehicle(0, 1, missed.stop_for(0, 1) - i * Traffic.UNIT)
					car.segment = 1
				advance(missed, ceili(float(missed.pressure_limit(0, 1)) / (2 * load)))
				missed.gate_due = missed.tick + 1
				advance(missed, Traffic.GATE_WARNING_TICKS + missed.gate_duration)
				check(missed.gate_state == Traffic.CLOSED and missed.overloaded and missed.failed_lane == 0 and missed.failed_segment == 1, "A neglected gate queue can overload before the obstacle clears")

func _initialize() -> void:
	green_phases()
	nonstop_rules()
	scoring_boundaries()
	green_arrivals()
	green_convoys()
	continuous_flow_rules()
	timed_gate_pressure()
	for level in range(Traffic.LEVEL_COUNT):
		var model := Traffic.new(1, level)
		check(model.crossing_count() == Traffic.CROSSING_COUNTS[level], "Layout has the correct number of intersections")
		check(model.tick == 0 and not model.started, "Opening gives the player time to read the board")
		advance(model, 100)
		check(model.tick == 0, "Opening grace period freezes arrivals")
		var previous := model
		for mode in [ArrivalDirector.Difficulty.BUSY, ArrivalDirector.Difficulty.RUSH_HOUR]:
			var harder := Traffic.new(1, level, mode)
			var previous_director := ArrivalDirector.new(1, model.lane_count(), level, mode - 1)
			check(harder.goal() == roundi(model.goal() * ArrivalDirector.TRAFFIC_RATES[mode]), "Clearance target follows selected traffic rate")
			for lane in range(model.lane_count()):
				check(harder.due[lane] <= previous.due[lane] and harder.due[lane] >= 1, "Busier modes begin the first journey at least as early")
				if (level == Traffic.GARAGE and lane == Traffic.GARAGE_LANE) or model.is_receiver(lane) or not model.lane_enabled(lane) or (not model.tour.is_empty() and lane in model.tour.waves):
					check(harder.occupancy(lane) == 0, "Special source starts empty")
				else:
					check(harder.occupancy(lane) == mini(harder.capacity_for(lane), previous.occupancy(lane) + 1), "Opening queues increase within capacity")
				var earlier := previous_director.next(lane, 1800)
				var later := harder.director.next(lane, 1800)
				check(later.x < earlier.x and later.y == earlier.y, "Busier mode reduces the arrival interval for the same seeded vehicle")
			previous = harder
		for mode in range(ArrivalDirector.DIFFICULTY_NAMES.size()):
			var idle := Traffic.new(42, level, mode)
			advance(idle, Traffic.START_DELAY - 1)
			check(not idle.started and idle.tick == 0, "No charge during the opening countdown")
			idle.step()
			check(idle.started and idle.tick == 1 and idle.commands.is_empty(), "Traffic starts without a swipe")
			var alerted := false
			for frame in range(3000 if WorldTour.contains(level) else 1500):
				idle.step()
				for event in idle.take_events():
					if event.kind == "queue_alert":
						alerted = alerted or idle.available(idle.roads[event.lane].direction) or (WorldTour.contains(level) and idle.gate_blocked(event.crossing))
				if idle.failed_lane >= 0:
					break
			check(alerted and idle.overloaded and idle.blocked_count() == 0, "Idle play on level %d mode %d warns and ends in overload" % [level + 1, mode])
			var frozen := idle.tick
			advance(idle, 20)
			check(idle.tick == frozen and idle.swipe(Traffic.NORTH) == 0, "Overload freezes traffic and grants")
	# Same open crossing, different queue lengths. A van contributes two spaces.
	for mode in range(3):
		var timed := Traffic.new(42, 0, mode)
		quiet(timed)
		timed.lanes[0].clear()
		timed.lanes[1].clear()
		timed._admit(0, 1, true)
		timed._admit(1, 1, true)
		timed._admit(1, 2, true)
		timed._admit(1, 2, true)
		var ticks := (5 - mode) * 60
		advance(timed, Traffic.START_DELAY - 1 + ticks - 1)
		check(timed.failed_lane < 0 and timed.pressure[0][0] == ticks - 1 and timed.pressure[1][0] == (ticks - 1) * 5, "Pressure grows in proportion to stopped spaces")
		timed.step()
		check(timed.overloaded and timed.failed_lane == 1 and timed.tick == ticks, "Five spaces overload after the configured open time")
	var one_way := Traffic.new(1725, 0)
	for frame in range(3600):
		if frame % 12 == 0:
			one_way.swipe(Traffic.NORTH)
		one_way.step()
		if one_way.failed_lane >= 0 or one_way.completed:
			break
	check(one_way.score > 0 and one_way.overloaded and one_way.failed_lane == 1, "Repeated north swipes cannot keep the neglected east queue alive")
	var incoming := Traffic.new(18, 0)
	quiet(incoming)
	incoming.lanes[1].clear()
	check(incoming._spawn_incoming(1, 2), "A van can start upstream of the waiting queue")
	var van: Traffic.Vehicle = incoming.lanes[1].back()
	check(van.front == incoming.entry_for(1) and van.segment == Traffic.INCOMING_SEGMENT and incoming.occupancy(1) == 0, "Incoming cars begin outside playable queue capacity")
	check(incoming.candidates(0, Traffic.EAST).is_empty(), "Offscreen traffic cannot reserve an intersection")
	incoming.swipe(Traffic.NORTH)
	var traveled := true
	for tick in range(600):
		var previous_front := van.front
		incoming.step()
		traveled = traveled and van.front >= previous_front and van.front - previous_front <= van.max_speed * Traffic.DT + 0.001
		if van.segment == 0:
			break
	check(traveled and van.segment == 0 and van.front >= incoming.entrance_boundary(1) and incoming.occupancy(1) == 2, "The same van drives continuously into available queue capacity")
	advance(incoming, 300)
	check(incoming.candidates(0, Traffic.EAST).has(van), "A car becomes swipe-eligible when it reaches the approach")
	var dual := Traffic.new(42, 1)
	quiet(dual)
	check(dual.swipe(Traffic.EAST) == 2, "One right swipe releases both side roads")
	check(dual.commands.size() == 1 and dual.owners[0] != null and dual.owners[1] != null, "One recorded command, two reservations")
	check(dual.swipe(Traffic.NORTH) == 0 and dual.swipe(Traffic.EAST) == 0, "Occupied crossings reject conflicting and repeat swipes")
	advance(dual, 300)
	check(dual.cleared == 4 and dual.score == 10 * dual.cleared + dual.wait_points + dual.nonstop_points + dual.streak_points and dual.owners[0] == null and dual.owners[1] == null, "Each vehicle scores once after rear clearance")
	var entering := Traffic.new(42, 1)
	quiet(entering)
	entering.lanes[1].clear()
	entering.lanes[2].clear()
	entering._admit(1, 1)
	entering._admit(2, 1)
	check(entering.swipe(Traffic.EAST) == 2, "Global swipe includes approaching cars at both road boundaries")
	var linked := Traffic.new(43, 1)
	quiet(linked)
	check(linked.swipe(Traffic.NORTH) == 1, "First swipe sends only occupied approach")
	advance(linked, 240)
	check(linked.occupancy(0, 1) == 3 and linked.score == 0, "All three cars reserve and reach second stop without scoring")
	check(linked._admit(0, 1, true) and linked._admit(0, 1, true), "New cars join first queue")
	check(linked.swipe(Traffic.NORTH) == 2, "One up swipe releases both linked crossings")
	check(linked.owners[0].cars.size() == 2 and linked.owners[1].cars.size() == 3, "Distinct groups reserve safely")
	check(linked.occupancy(0, 1) == Traffic.CAPACITY, "Linked releases track cars in both groups")
	advance(linked, 240)
	check(linked.cleared == 3 and linked.score == 10 * linked.cleared + linked.wait_points + linked.nonstop_points + linked.streak_points and linked.occupancy(0, 1) == 2, "Only final clearance scores")
	check(linked.swipe(Traffic.NORTH) == 1, "Last group moves on next gesture")
	advance(linked, 240)
	check(linked.cleared == 5 and linked.score == 10 * linked.cleared + linked.wait_points + linked.nonstop_points + linked.streak_points, "All linked cars score exactly once")
	var circle := Traffic.new(51, 2)
	quiet(circle)
	circle.lanes[0].clear()
	circle.lanes[2].clear()
	check(circle.roundabout == 3 and circle.capacity_for(1, 1) == 3 and circle.capacity_for(3, 1) == 3, "Short roundabout approaches have three reserved spaces")
	check(circle.swipe(Traffic.EAST) == 1 and circle.swipe(Traffic.SOUTH) == 1, "Both incoming streets can advance toward the roundabout")
	advance(circle, 170)
	check(circle.score == 0 and circle.occupancy(1, 1) == 2 and circle.occupancy(3, 1) == 1, "Traffic stops before the circle without scoring")
	check(circle._admit(1, 1, true), "An eastbound car joins the first queue")
	check(circle.swipe(Traffic.EAST) == 2 and circle.owners[3].lane == 1, "One east swipe releases the roundabout and upstream crossing")
	check(circle.occupancy(1, 1) == 3 and circle.swipe(Traffic.SOUTH) == 0, "Circle reservation blocks conflicting traffic and reserves approach space")
	advance(circle, 60)
	check(circle.owners[3] != null and circle.score == 0, "Reservation and score wait for rear clearance of the curved road")
	for i in range(300):
		circle.step()
		if circle.owners[3] == null:
			break
	check(circle.owners[3] == null and circle.cleared == 2 and circle.score == 10 * circle.cleared + circle.wait_points + circle.nonstop_points + circle.streak_points, "Only the cleared group scores at the circle")
	check(circle.swipe(Traffic.SOUTH) == 1 and circle.owners[3].lane == 3, "South traffic receives the next safe reservation")
	advance(circle, 250)
	check(circle.cleared == 3 and circle.score == 10 * circle.cleared + circle.wait_points + circle.nonstop_points + circle.streak_points and circle.owners[3] == null, "Second incoming direction circulates and scores exactly once")
	check(circle.swipe(Traffic.EAST) == 1, "Remaining eastbound car clears on a later swipe")
	advance(circle, 250)
	check(circle.cleared == 4 and circle.score == 10 * circle.cleared + circle.wait_points + circle.nonstop_points + circle.streak_points, "Every vehicle scores once across the linked curved route")
	var circle_jam := Traffic.new(52, 2)
	quiet(circle_jam)
	circle_jam.lanes[0].clear()
	circle_jam.lanes[2].clear()
	circle_jam._admit(1, 1, true)
	circle_jam.swipe(Traffic.EAST)
	advance(circle_jam, 400)
	check(circle_jam.warning[1][1] == Traffic.WARNING_TICKS and circle_jam.failed_lane < 0, "A full roundabout approach gives time for relief")
	check(circle_jam.swipe(Traffic.EAST) == 1, "The circle can release a backed-up approach")
	advance(circle_jam, 300)
	check(circle_jam.cleared == 3 and circle_jam.score == 10 * circle_jam.cleared + circle_jam.wait_points + circle_jam.nonstop_points + circle_jam.streak_points and circle_jam.warning[1][1] == 0, "Clearing the approach removes congestion and scores")
	# Verify the same physical circulation direction across every rotary,
	# including the northbound and westbound approaches in Hilltop Circle.
	for level in [2, 6, 10]:
		var rotary := Traffic.new(54, level)
		var center := rotary.centers[rotary.roundabout]
		for lane in range(rotary.lane_count()):
			var road := rotary.roads[lane]
			if road.turn == null:
				continue
			var previous := rotary.world(lane, road.turn_start) - center
			var total_angle := 0.0
			var counterclockwise := true
			var common_lane := true
			for i in range(1, 257):
				var progress := lerpf(road.turn_start, road.turn_end, i / 256.0)
				var point := rotary.world(lane, progress) - center
				var angle := Vector2(previous.x, previous.z).angle_to(Vector2(point.x, point.z))
				counterclockwise = counterclockwise and angle < 0.0
				total_angle += angle
				# Exclude the merge/exit portions of the semicircle. Cars
				# from every entrance must use the same annular lane.
				if total_angle < -0.54 and total_angle > -PI + 0.54:
					common_lane = common_lane and absf(point.length() - Traffic.ROUNDABOUT_LANE_RADIUS) < 0.03
				previous = point
			check(counterclockwise and absf(total_angle + PI) < 0.005, "Level %d rotary lane %d always circulates counterclockwise" % [level + 1, lane])
			check(common_lane, "All approaches share the same circulatory lane radius")
			var travel: Vector3 = Traffic.DIRECTIONS[road.direction]
			check(rotary.heading_at(lane, road.turn_start).dot(travel) > 0.95 and rotary.heading_at(lane, road.turn_end).dot(travel) > 0.95, "Rotary entry and exit meet their road heading")
	var hill_rotary := Traffic.new(55, 6)
	quiet(hill_rotary)
	check(hill_rotary.swipe(Traffic.NORTH) == 1, "Hilltop north traffic reaches the rotary")
	advance(hill_rotary, 210)
	check(hill_rotary.swipe(Traffic.WEST) == 1 and hill_rotary.swipe(Traffic.NORTH) == 0, "Westbound traffic has exclusive access to Hilltop rotary")
	advance(hill_rotary, 300)
	check(hill_rotary.cleared == 2 and hill_rotary.score == 10 * hill_rotary.cleared + hill_rotary.wait_points + hill_rotary.nonstop_points + hill_rotary.streak_points and hill_rotary.owners[hill_rotary.roundabout] == null, "Westbound traffic clears in the common circulation direction")
	check(hill_rotary.swipe(Traffic.NORTH) == 1, "Northbound traffic can follow after the westbound group")
	advance(hill_rotary, 300)
	check(hill_rotary.cleared == 5 and hill_rotary.score == 10 * hill_rotary.cleared + hill_rotary.wait_points + hill_rotary.nonstop_points + hill_rotary.streak_points and hill_rotary.owners[hill_rotary.roundabout] == null, "Both Hilltop approaches clear safely and score once")
	var grid := Traffic.new(44, 3)
	quiet(grid)
	for direction in range(Traffic.DIRECTIONS.size()):
		check(grid.swipe(direction) == 1, "Each entering street can reserve its first crossing")
	check(grid.owners.count(null) == 0 and grid.blocked_count() == 0, "All crossings can be busy with moving traffic")
	advance(grid, 300)
	check(grid.failed_lane < 0 and grid.blocked_count() == 0, "Moving reservations never cause gridlock")
	var jam := Traffic.new(45, 0)
	quiet(jam)
	jam._admit(1, 2, true)
	jam._admit(1, 2, true)
	jam.swipe(Traffic.NORTH)
	advance(jam, 60)
	check(jam.owners[0] != null and jam.pressure[1][0] == 0, "A conflicting reservation freezes the other queue's pressure")
	while jam.owners[0] != null and jam.tick < 300:
		jam.step()
	advance(jam, 235)
	check(jam.failed_lane < 0 and jam.queue_pressure(1, 0) >= Traffic.CRITICAL_FRACTION and jam.urgent_queue() == Vector2i(1, 0), "Five stopped spaces reach a critical but recoverable warning")
	var before_reject: int = jam.pressure[1][0]
	check(jam.swipe(Traffic.SOUTH) == 0 and jam.pressure[1][0] == before_reject, "Unrelated gestures cannot erase pressure")
	check(jam.swipe(Traffic.EAST) == 1 and jam.pressure[1][0] == 0, "Serving a full approach relieves its pressure immediately")
	advance(jam, 300)
	check(jam.failed_lane < 0 and jam.warning[1][0] == 0 and jam.cleared == 6 and jam.score == 10 * jam.cleared + jam.wait_points + jam.nonstop_points + jam.streak_points, "Late relief removes pressure and scores")
	# Catch a recoverable blockage and a full deadlock on the same swipe trace.
	var partial := Traffic.new(1725, 3)
	var deadlock := Traffic.new(1725, 3)
	var had_moving_lock := false
	for t in range(10800):
		if t % 36 == 0:
			var heading := int(t / 36) % 4
			deadlock.swipe(heading)
			if partial.relief_direction() < 0:
				partial.swipe(heading)
		deadlock.step()
		if partial.relief_direction() < 0:
			partial.step()
		if deadlock.blocked_count() == 4 and deadlock.deadlock_ticks == 0:
			had_moving_lock = true
		if deadlock.failed_lane >= 0:
			break
	check(partial.blocked_count() == 1 and partial.relief_direction() >= 0, "Real traffic backs up into one crossing with a legal relief swipe")
	var before_relief := partial.score
	check(partial.failed_lane < 0, "A single physically blocked crossing remains playable")
	check(partial.swipe(partial.relief_direction()) > 0, "One global swipe drains the blocked crossing's downstream queue")
	advance(partial, 180)
	check(partial.blocked_count() == 0 and partial.score > before_relief, "Spillback clears physically and scoring resumes")
	check(had_moving_lock, "All crossings can be blocked temporarily while some traffic still moves")
	check(deadlock.failed_lane >= 0 and deadlock.blocked_count() == deadlock.crossing_count(), "Ordinary swipes can cause genuine network-wide gridlock")
	check(deadlock.deadlock_ticks == Traffic.DEADLOCK_CONFIRM_TICKS, "Gridlock is confirmed only after traffic settles")
	for direction in range(Traffic.DIRECTIONS.size()):
		for crossing in range(deadlock.crossing_count()):
			check(deadlock.candidates(crossing, direction).is_empty(), "No possible crossing release remains")
	for lane in deadlock.lanes:
		for car: Traffic.Vehicle in lane:
			if car.segment != Traffic.INCOMING_SEGMENT:
				check(car.stalled, "Every remaining playable vehicle is stopped")
	var final_tick := deadlock.tick
	advance(deadlock, 100)
	check(deadlock.tick == final_tick and deadlock.swipe(Traffic.EAST) == 0, "Global gridlock freezes simulation and input")
	# A scheduled obstacle stops accepting new reservations, lets committed
	# traffic drain safely, and reopens automatically while other roads play.
	for level in [4, 5]:
		var gated := Traffic.new(61, level)
		quiet(gated)
		for lane in range(1, gated.lane_count()):
			gated.lanes[lane].clear()
		gated.swipe(Traffic.NORTH)
		advance(gated, 240)
		gated.gate_due = gated.tick + 1
		check(gated.swipe(Traffic.NORTH) > 0, "Approaching traffic can enter an open gate")
		gated.step()
		check(gated.gate_state == Traffic.DRAINING, "Scheduled closure first drains existing reservations")
		for crossing in gated.gate_crossings:
			check(gated.gate_blocked(crossing), "All linked gates reject new reservations during warning")
		for i in range(600):
			gated.step()
			if gated.gate_state == Traffic.CLOSED:
				break
		check(gated.gate_state == Traffic.CLOSED, "Timed closure starts after crossing traffic clears")
		for crossing in gated.gate_crossings:
			check(gated.owners[crossing] == null, "No vehicle is on the raised deck or train track")
		var before_gate := gated.score
		for i in range(3):
			gated._admit(0, 1, true)
		check(gated.swipe(Traffic.NORTH) > 0, "Upstream street can move while timed crossing is closed")
		advance(gated, 200)
		check(gated.pressure[0][1] > 0, "Stopped traffic at a closed gate builds pressure")
		check(gated.gate_state == Traffic.CLOSED and gated.occupancy(0, 1) > 0 and gated.failed_lane < 0, "A small queue can survive a temporary closure")
		advance(gated, gated.gate_duration)
		check(gated.gate_state == Traffic.OPEN and gated.swipe(Traffic.NORTH) > 0, "Crossing reopens and accepts the ordinary global swipe")
		advance(gated, 300)
		check(gated.score > before_gate and gated.failed_lane < 0, "Backed-up traffic clears and scores after reopening")
	var hill := Traffic.new(62, 6)
	var hill_road := hill.roads[0]
	check(hill_road.bend != null and hill.roundabout >= 0, "Hilltop has a curved climb and a playable rotary")
	check(hill.world(0, hill_road.bend_start).y < 0.01 and hill.world(0, hill_road.bend_end).y > 0.99, "Road rises continuously to the elevated intersection")
	check(absf(hill.world(0, hill_road.bend_start).x - hill.world(0, hill_road.bend_end).x) > 1.5, "Curved approach has genuine lateral displacement")
	# The new route series deliberately has zero, one and two long curved
	# links. Every existing neighborhood retains its original layout.
	for level in range(Traffic.ORIGINAL_LEVEL_COUNT, Traffic.CLASSIC_LEVEL_COUNT):
		var shaped := Traffic.new(83, level)
		var curved_links := 0
		for lane in range(shaped.lane_count()):
			var road := shaped.roads[lane]
			curved_links += road.curved_sections.size()
			for segment in range(shaped.segment_count(lane)):
				var crossing := road.crossings[segment]
				if crossing != shaped.roundabout:
					check(shaped.world(lane, road.junction_progress[segment]).distance_to(shaped.centers[crossing]) < 0.04, "Road follows its actual staggered junction")
			for section in road.curved_sections:
				var start_heading := shaped.heading_at(lane, section.x)
				var next_heading := shaped.heading_at(lane, lerpf(section.x, section.y, 0.65))
				check(section.y - section.x >= 6.5 and start_heading.angle_to(next_heading) > deg_to_rad(4.0), "Intentional long bend begins after crossing clearance")
		check(curved_links == level - Traffic.ORIGINAL_LEVEL_COUNT, "New layouts have zero, one and two deliberate curved links")
	var old_town := Traffic.new(84, 8)
	var skew := old_town.heading_at(0, old_town.roads[0].junction_progress[0]).angle_to(old_town.heading_at(1, old_town.roads[1].junction_progress[0]))
	check(absf(skew - PI / 2.0) > deg_to_rad(15.0), "Old Town has genuine nonperpendicular straight junctions")
	var garden := Traffic.new(84, 9)
	check(absf(garden.centers[0].x - garden.centers[1].x) >= 4.0 and absf(garden.centers[0].z - garden.centers[1].z) >= 10.0, "Garden Bend has two widely staggered crossings")
	for level in range(Traffic.LEVEL_COUNT):
		if Traffic.GOALS[level] == 0:
			continue
		var run := Traffic.new(70, level)
		for t in range(9000):
			if t % 15 == 0:
				run.swipe(GapPolicy.choose(run))
			run.step()
			if run.completed or run.failed_lane >= 0:
				break
		check(run.completed and run.cleared >= run.goal(), "Level %d has reachable clearance goal" % (level + 1))
		final_tick = run.tick
		advance(run, 60)
		check(run.tick == final_tick and run.swipe(Traffic.NORTH) == 0, "Completion waits for next-level gesture")
	print("Traffic: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
