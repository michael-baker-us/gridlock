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

func _initialize() -> void:
	for level in range(Traffic.LEVEL_COUNT):
		var model := Traffic.new(1, level)
		check(model.crossing_count() == Traffic.CROSSING_COUNTS[level], "Layout has the correct number of intersections")
		check(model.tick == 0 and not model.started, "Opening waits for a swipe")
		advance(model, 100)
		check(model.tick == 0, "No unseen traffic before first gesture")
	var dual := Traffic.new(42, 1)
	quiet(dual)
	check(dual.swipe(Traffic.EAST) == 2, "One right swipe releases both side roads")
	check(dual.commands.size() == 1 and dual.owners[0] != null and dual.owners[1] != null, "One recorded command, two reservations")
	check(dual.swipe(Traffic.NORTH) == 0 and dual.swipe(Traffic.EAST) == 0, "Occupied crossings reject conflicting and repeat swipes")
	advance(dual, 300)
	check(dual.score == 40 and dual.owners[0] == null and dual.owners[1] == null, "Each vehicle scores once after rear clearance")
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
	check(linked.score == 30 and linked.occupancy(0, 1) == 2, "Only final clearance scores")
	check(linked.swipe(Traffic.NORTH) == 1, "Last group moves on next gesture")
	advance(linked, 240)
	check(linked.score == 50 and linked.cleared == 5, "All linked cars score exactly once")
	var circle := Traffic.new(51, 2)
	quiet(circle)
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
	check(circle.owners[3] == null and circle.score == 20, "Only the cleared group scores at the circle")
	check(circle.swipe(Traffic.SOUTH) == 1 and circle.owners[3].lane == 3, "South traffic receives the next safe reservation")
	advance(circle, 250)
	check(circle.score == 30 and circle.owners[3] == null, "Second incoming direction circulates and scores exactly once")
	check(circle.swipe(Traffic.EAST) == 1, "Remaining eastbound car clears on a later swipe")
	advance(circle, 250)
	check(circle.score == 40 and circle.cleared == 4, "Every vehicle scores once across the linked curved route")
	var circle_jam := Traffic.new(52, 2)
	quiet(circle_jam)
	circle_jam._admit(1, 1, true)
	circle_jam.swipe(Traffic.EAST)
	advance(circle_jam, 900)
	check(circle_jam.warning[1][1] == Traffic.WARNING_TICKS and circle_jam.failed_lane < 0, "A full roundabout approach remains recoverable indefinitely")
	check(circle_jam.swipe(Traffic.EAST) == 1, "The circle can release a backed-up approach")
	advance(circle_jam, 300)
	check(circle_jam.score == 30 and circle_jam.warning[1][1] == 0, "Clearing the approach removes congestion and scores")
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
	advance(jam, 900)
	check(jam.failed_lane < 0 and jam.warning[1][0] == Traffic.WARNING_TICKS, "Full outside queue never causes a timed loss")
	check(jam.swipe(Traffic.EAST) == 1, "A full outside queue can be released after a long wait")
	advance(jam, 300)
	check(jam.failed_lane < 0 and jam.warning[1][0] == 0 and jam.score == 60, "Late relief removes pressure and scores")
	# Reproduce actual spillback with ordinary swipes and arrivals. The first
	# blockage has a legal way out, even after a long wait. Continuing the
	# careless rotation instead eventually closes the Downtown traffic cycle.
	var partial := Traffic.new(1725, 3)
	var deadlock := Traffic.new(1725, 3)
	var had_moving_lock := false
	for t in range(10800):
		if t % 45 == 0:
			var heading := int(t / 45) % 4
			deadlock.swipe(heading)
			if partial.blocked_count() == 0:
				partial.swipe(heading)
		deadlock.step()
		if partial.blocked_count() == 0:
			partial.step()
		if deadlock.blocked_count() == 4 and deadlock.deadlock_ticks == 0:
			had_moving_lock = true
		if deadlock.failed_lane >= 0:
			break
	check(partial.blocked_count() == 1 and partial.relief_direction() >= 0, "Real traffic backs up into one crossing with a legal relief swipe")
	var before_relief := partial.score
	advance(partial, 600)
	check(partial.blocked_count() == 1 and partial.failed_lane < 0, "A physically blocked crossing remains playable after ten seconds")
	check(partial.swipe(partial.relief_direction()) > 0, "One global swipe drains the blocked crossing's downstream queue")
	advance(partial, 400)
	check(partial.blocked_count() == 0 and partial.score > before_relief, "Spillback clears physically and scoring resumes")
	check(had_moving_lock, "All crossings can be blocked temporarily while some traffic still moves")
	check(deadlock.failed_lane >= 0 and deadlock.blocked_count() == deadlock.crossing_count(), "Ordinary swipes can cause genuine network-wide gridlock")
	check(deadlock.deadlock_ticks == Traffic.DEADLOCK_CONFIRM_TICKS, "Gridlock is confirmed only after traffic settles")
	for direction in range(Traffic.DIRECTIONS.size()):
		for crossing in range(deadlock.crossing_count()):
			check(deadlock.candidates(crossing, direction).is_empty(), "No possible crossing release remains")
	for lane in deadlock.lanes:
		for car: Traffic.Vehicle in lane:
			check(car.stalled, "Every remaining vehicle is stopped")
	var final_tick := deadlock.tick
	advance(deadlock, 100)
	check(deadlock.tick == final_tick and deadlock.swipe(Traffic.EAST) == 0, "Global gridlock freezes simulation and input")
	for level in range(3):
		var run := Traffic.new(70, level)
		for t in range(5400):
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
