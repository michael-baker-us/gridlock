extends SceneTree
## Focused deterministic fixtures for the experimental routes.

var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func empty_run(level: int, flow: bool = true) -> Traffic:
	var run := Traffic.new(1725, level, 0, flow)
	run.due.fill(999999)
	for cars in run.lanes:
		cars.clear()
	run.started = true
	return run

func advance(run: Traffic, count: int) -> void:
	for frame in range(count):
		run.step()

func return_road() -> void:
	for flow in [false, true]:
		var run := empty_run(Traffic.RETURN_ROAD, flow)
		var car := run._add_vehicle(0, 1, run.stop_for(0))
		check(run.swipe(Traffic.NORTH) == 1, "Up starts the return trip")
		advance(run, 240)
		check(car.segment == 1 and not car.granted and run.cleared == 0, "The returning driver waits for the horizontal phase")
		check(run.swipe(Traffic.EAST) == 1, "Right serves the middle stop")
		advance(run, 240)
		check(car.segment == 2 and not car.granted and run.cleared == 0, "The same vehicle reaches the downbound approach")
		check(run.swipe(Traffic.SOUTH) == 1, "Down serves the final stop")
		advance(run, 240)
		check(car.scored and run.cleared == 1 and run.score == 10 * run.cleared + run.wait_points + run.nonstop_points + run.streak_points, "The return trip earns one final clearance")
	var rolling := empty_run(Traffic.RETURN_ROAD)
	var car := rolling._add_vehicle(0, 1, rolling.stop_for(0))
	rolling.swipe(Traffic.NORTH)
	for frame in range(1200):
		if car.segment == 1 and not rolling.is_green(Traffic.EAST):
			rolling.swipe(Traffic.EAST)
		elif car.segment == 2 and not rolling.is_green(Traffic.SOUTH):
			rolling.swipe(Traffic.SOUTH)
		rolling.step()
		if car.scored:
			break
	check(car.scored and rolling.nonstop == 1, "Anticipating the next phase earns nonstop credit")

func overpass() -> void:
	var run := empty_run(Traffic.SKYWAY)
	var upper := run._add_vehicle(0, 1, run.stop_for(0))
	var lower := run._add_vehicle(1, 1, run.stop_for(1))
	run.swipe(Traffic.NORTH)
	advance(run, 60)
	run.swipe(Traffic.EAST)
	advance(run, 120)
	check(upper.segment > 0 and lower.scored, "Lower traffic clears independently while elevated traffic descends")
	var upper_height := 0.0
	for point in run.roads[0].route.get_baked_points():
		if absf(point.z) < 0.1:
			upper_height = maxf(upper_height, point.y)
	check(upper_height > 1.1 and run.crossing_count() == 3, "Deck crosses the lower street above vehicle clearance without a phantom stop")

func garage() -> void:
	var run := Traffic.new(1725, Traffic.GARAGE, 0, true)
	run.due[0] = 999999
	run.due[2] = 999999
	for cars in run.lanes:
		cars.clear()
	run.started = true
	run.swipe(Traffic.EAST)
	advance(run, 359)
	check(run.garage_spawned == 0 and run.lanes[Traffic.GARAGE_LANE].is_empty(), "Garage remains empty before the scheduled departure")
	advance(run, 1)
	check(run.garage_spawned == 1 and run.lanes[Traffic.GARAGE_LANE].front().segment == Traffic.INCOMING_SEGMENT, "Garage emits a moving vehicle from inside the entrance")
	advance(run, 180)
	check(run.garage_spawned == 3 and run.due[Traffic.GARAGE_LANE] - run.tick >= 700, "Three departures form one scheduled wave")

func transfers() -> void:
	for level in [Traffic.HIGHWAY, Traffic.EXPRESS]:
		var run := empty_run(level)
		var first := run._add_vehicle(0, 1, run.stop_for(0, run.segment_count(0) - 1))
		first.segment = run.segment_count(0) - 1
		if level == Traffic.EXPRESS:
			first.destination = Traffic.FORK_EXIT
		var target := Traffic.MERGE_RECEIVER if level == Traffic.HIGHWAY else Traffic.FORK_EXIT
		var obstacle := run._add_vehicle(target, 2, run.receiver_start(target) + 1.8)
		run.swipe(Traffic.EAST if level == Traffic.HIGHWAY else Traffic.NORTH)
		# Fill the common entry and confirm the transfer waits until it has a gap.
		check(run.owners[1] == null, "Player gesture cannot grant the automatic transfer")
		run._grant_merge()
		run._grant_fork()
		check(not first.granted, "Automatic transfer refuses an occupied receiving interval")
		run.lanes[target].erase(obstacle)
		var id := first.id
		advance(run, 180)
		check(first.lane == target and first.id == id and first in run.lanes[target] and first not in run.lanes[0], "One stable vehicle moves into the receiving lane")
		check(run.cleared <= 1 and run.score == 10 * run.cleared + run.wait_points + run.nonstop_points + run.streak_points, "Transfer itself adds no duplicate score")
		run.swipe(run.direction_at(target, 0))
		advance(run, 300)
		check(first.scored and run.cleared == 1 and run.score == 10 * run.cleared + run.wait_points + run.nonstop_points + run.streak_points, "Receiving road scores the original trip exactly once")

func independent_closures() -> void:
	var tram := empty_run(Traffic.TRAM)
	var first := tram.local_gates[0]
	var second := tram.local_gates[1]
	first.due = 1
	var car := tram._add_vehicle(0, 1, tram.stop_for(0, 1))
	car.segment = 1
	advance(tram, 121)
	check(first.state == Traffic.CLOSED and second.state == Traffic.OPEN and tram.pressure[0][1] > 0, "First tram crossing closes safely while its waiting pressure rises")
	advance(tram, 240)
	check(first.state == Traffic.OPEN and second.state == Traffic.DRAINING, "First gate reopens before the second closes")
	advance(tram, 60)
	check(second.state == Traffic.CLOSED and first.state == Traffic.OPEN, "Second gate has an independent closed interval")
	var incident := empty_run(Traffic.INCIDENT)
	var closure := incident.local_gates[0]
	closure.due = 1
	advance(incident, 121)
	var original_deadline := closure.deadline
	var tow := incident._add_vehicle(1, 1, incident.stop_for(1, 1))
	tow.segment = 1
	tow.service = 2
	tow.service_cycle = closure.cycle
	incident.swipe(Traffic.EAST)
	advance(incident, 90)
	check(tow.scored and incident.score == 0 and closure.deadline < original_deadline, "A completed tow trip shortens the physical closure without earning ordinary points")
	advance(incident, 120)
	check(closure.state == Traffic.OPEN, "The assisted incident reopens by its shortened deadline")

func spiral() -> void:
	var run := empty_run(Traffic.SPIRAL, false)
	var car := run._add_vehicle(0, 1, run.stop_for(0))
	for segment in range(4):
		check(car.segment == segment and not car.scored, "The spiral trip retains its identity at each stop")
		check(run.swipe(run.direction_at(0, segment)) == 1, "Each floor accepts the appropriate directional swipe")
		advance(run, 360)
	check(car.scored and run.cleared == 1 and run.score == 10 * run.cleared + run.wait_points + run.nonstop_points + run.streak_points, "A complete lower-to-upper trip scores once after its fourth stop")
	var flow := empty_run(Traffic.SPIRAL)
	var rolling := flow._add_vehicle(0, 2, flow.stop_for(0))
	flow.swipe(Traffic.NORTH)
	advance(flow, 1000)
	check(rolling.scored and flow.nonstop == 1 and flow.commands.size() == 1, "One vertical green carries a van up the spiral and through both upper intersections")
	var two_decks := empty_run(Traffic.SPIRAL)
	two_decks._add_vehicle(2, 1, two_decks.stop_for(2))
	two_decks._add_vehicle(3, 1, two_decks.stop_for(3))
	check(two_decks.swipe(Traffic.EAST) == 2 and two_decks.owners[1] != null and two_decks.owners[2] != null, "Both decks accept simultaneous independent cross traffic")
	advance(two_decks, 180)
	check(two_decks.cleared == 2 and two_decks.score == 10 * two_decks.cleared + two_decks.wait_points + two_decks.nonstop_points + two_decks.streak_points, "Two overlapping streets clear independently")
	var last_height := run.world(0, run.clearance_for(0, 1)).y
	var ascending := true
	for offset in range(1, 121):
		var distance := lerpf(run.clearance_for(0, 1), run.stop_for(0, 2), offset / 120.0)
		var height := run.world(0, distance).y
		ascending = ascending and height >= last_height - 0.005
		last_height = height
	check(ascending and last_height > 3.1, "Ramp climbs continuously from the ground to the upper deck")

func replay_routes() -> void:
	for level in range(Traffic.CLASSIC_LEVEL_COUNT, Traffic.LEVEL_COUNT):
		for flow in [false, true]:
			var run := Traffic.new(1735, level, 1, flow)
			var replay := Traffic.new(1735, level, 1, flow)
			var identical := true
			for frame in range(2400):
				if frame % 45 == 0:
					var heading := GapPolicy.choose(run)
					run.swipe(heading)
					replay.swipe(heading)
				run.step()
				replay.step()
				if run.take_events() != replay.take_events() or run.pressure != replay.pressure or run.score != replay.score or run.failed_lane != replay.failed_lane:
					identical = false
					break
				if run.completed or run.failed_lane >= 0:
					break
			check(identical and run.tick == replay.tick and run.commands == replay.commands, "Seed and swipe trace reproduce new route %d in both controls" % level)

func _initialize() -> void:
	return_road()
	overpass()
	garage()
	transfers()
	independent_closures()
	spiral()
	replay_routes()
	print("New routes: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
