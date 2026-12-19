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
	check(linked.occupancy(0, 1) == Traffic.CAPACITY, "Downstream reservations cannot overfill")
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
	for should_rescue in [false, true]:
		var circle_jam := Traffic.new(52, 2)
		quiet(circle_jam)
		circle_jam._admit(1, 1, true)
		circle_jam.swipe(Traffic.EAST)
		for i in range(600):
			circle_jam.step()
			if circle_jam.warning[1][1] == Traffic.WARNING_TICKS - 1:
				break
		check(circle_jam.warning[1][1] == 179 and circle_jam.failed_lane < 0, "Full short approach has the visible three-second warning")
		if should_rescue:
			check(circle_jam.swipe(Traffic.EAST) == 1, "The circle can release a full approach on its deadline")
		circle_jam.step()
		check((circle_jam.failed_lane < 0 and circle_jam.warning[1][1] == 0) if should_rescue else (circle_jam.failed_lane == 1 and circle_jam.failed_segment == 1), "Roundabout warning respects final-tick rescue and loss")
	var grid := Traffic.new(44, 3)
	quiet(grid)
	check(grid.swipe(Traffic.NORTH) == 2, "Parallel northbound roads move simultaneously")
	check(grid.owners[0] != null and grid.owners[3] != null and grid.owners[1] == null and grid.owners[2] == null, "Only eligible crossings advance")
	var jam := Traffic.new(45, 0)
	quiet(jam)
	jam._admit(1, 2, true)
	jam._admit(1, 2, true)
	jam.swipe(Traffic.NORTH)
	advance(jam, Traffic.WARNING_TICKS - 1)
	check(jam.failed_lane < 0 and jam.warning[1][0] == 179, "Full queue warns for three seconds")
	advance(jam, 1)
	check(jam.failed_lane == 1 and jam.failed_segment == 0, "Unrelieved queue jams at exact deadline")
	var final_tick := jam.tick
	advance(jam, 100)
	check(jam.tick == final_tick and jam.swipe(Traffic.EAST) == 0, "Loss freezes simulation and input")
	var rescue := Traffic.new(46, 0)
	quiet(rescue)
	rescue._admit(1, 2, true)
	rescue._admit(1, 2, true)
	rescue.swipe(Traffic.NORTH)
	advance(rescue, Traffic.WARNING_TICKS - 1)
	check(rescue.swipe(Traffic.EAST) == 1, "Full queue can release on last tick")
	advance(rescue, 1)
	check(rescue.failed_lane < 0 and rescue.warning[1][0] == 0, "Deadline rescue clears warning")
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
