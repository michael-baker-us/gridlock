extends SceneTree
## Exercise the real simulation. The two Chicago traces differ only in timing.
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func pressure_sources() -> void:
	var m := Traffic.new(1725, 25, 2, true)
	m.due.fill(999999)
	for lane in m.lanes:
		lane.clear()
	m.started = true
	for lane in [0, 1]:
		m._admit(lane, 1, true)
		m.pressure[lane][0] = m.queue_limit / 2
	m.step()
	check(not m.spillback, "Two approaches at one intersection cannot jam the district")
	m._admit(2, 1, true)
	m.pressure[2][0] = m.pressure_limit(2, 0) / 2
	m.step()
	check(m.spillback and m.blocked_count() == 0, "Two busy junctions restrict exits without declaring a blockage")
	m.swipe(Traffic.NORTH)
	m.step()
	check(not m.spillback and m.pressure[1][0] > 0, "Relief needs a real grant and leaves unrelated pressure intact")

func outlet() -> void:
	var m := Traffic.new(1725, 25, 2, true)
	m.due.fill(999999)
	for lane in m.lanes:
		lane.clear()
	m.spillback = true
	var ahead := m._add_vehicle(1, 1, m.outlet_for(1) + 0.5)
	ahead.segment = m.segment_count(1)
	ahead.scored = true
	m._move()
	check(ahead.front > ahead.previous, "Cars already beyond a jam depart normally")
	m.lanes[1].clear()
	var van := m._add_vehicle(1, 2, m.outlet_for(1))
	van.segment = m.segment_count(1) - 1
	van.granted = true
	m.blocked_crossings.fill(true)
	for i in range(Traffic.OUTLET_TICKS + 1):
		m._move()
	check(van.stalled and van.exit_wait == 0, "A completely blocked district has no automatic outlet")
	m.blocked_crossings[0] = false
	for i in range(Traffic.OUTLET_TICKS + 1):
		m._move()
	check(van.front > m.outlet_for(1), "An open intersection lets partial spillback drain")

func full_bars() -> void:
	for flow in [false, true]:
		for level in [0, WorldTour.FIRST]:
			var m := Traffic.new(1725, level, 2, flow, false)
			var normal := Traffic.new(1725, level, 2, flow)
			m.started = true
			normal.started = true
			var warned := false
			var lost := false
			for t in range(1500):
				m.step()
				normal.step()
				for event in m.take_events():
					warned = warned or event.kind == "queue_alert"
					lost = lost or event.kind == "loss"
			check(normal.overloaded, "Overload is enabled by default")
			check(warned and not lost and not m.overloaded and m.failed_lane == -1 and m.tick == 1500, "Full bars warn without stopping play")
			check(m.queue_pressure(0, 0) == 1.0 and m.spillback == WorldTour.contains(level), "Pressure saturates and Tour congestion still applies")
			check(m.swipe(m.direction_at(0, 0)) > 0 and m.pressure[0][0] == 0, "A real release clears the full bar")

func tokyo() -> void:
	# Hold the same green. The first full bar ends the standard drive.
	# The second drive must survive that tick and still lose to gridlock.
	var standard := Traffic.new(1725, 23, 2, true)
	var relaxed := Traffic.new(1725, 23, 2, true, false)
	standard.swipe(Traffic.NORTH)
	relaxed.swipe(Traffic.NORTH)
	for t in range(3600):
		standard.step()
		relaxed.step()
		if standard.failed_lane >= 0:
			break
	check(standard.overloaded and relaxed.failed_lane < 0, "Only the default drive fails at the full bar")
	check(standard.cleared == relaxed.cleared and standard.score == relaxed.score, "The rule leaves scoring intact")
	for t in range(3600):
		relaxed.step()
		if relaxed.failed_lane >= 0:
			break
	check(relaxed.tick > standard.tick and relaxed.failed_lane >= 0 and not relaxed.overloaded, "Later gridlock still ends the drive")
	check(relaxed.blocked_count() == relaxed.crossing_count(), "Tokyo is physically blocked at every crossing")

func chicago(cadence: int, expect_gridlock: bool, overload := true) -> void:
	var m := Traffic.new(1725, 25, 2, true, overload)
	var partial := false
	var recovered := false
	var warned := false
	var loss := ""
	for t in range(6000):
		if t % cadence == 0:
			m.swipe((t / cadence) % 2)
		m.step()
		for event in m.take_events():
			if event.kind == "queue_alert":
				warned = true
			if event.kind == "loss":
				loss = event.reason
		if m.blocked_count() > 0 and m.blocked_count() < m.crossing_count():
			partial = true
		elif partial and m.blocked_count() == 0:
			recovered = true
		if m.failed_lane >= 0 or m.completed:
			break
	check(warned and partial and recovered, "A warning and a recoverable physical backup precede the result")
	if not expect_gridlock:
		check(m.completed and loss.is_empty(), "Earlier changes finish the same Chicago traffic")
		return
	check(m.failed_lane >= 0 and not m.overloaded and loss == "gridlock", "Normal swipes produce genuine World Tour gridlock")
	check(m.deadlock_ticks == Traffic.DEADLOCK_CONFIRM_TICKS, "The complete network settled before loss")
	for crossing in range(m.crossing_count()):
		var inside := false
		for r in m.reservations_at(crossing):
			for car in r.cars:
				if car.stalled and car.front > m.stop_for(r.lane, r.segment) and car.rear < m.clearance_for(r.lane, r.segment):
					inside = true
		check(inside, "Every crossing contains a stopped vehicle")
		for direction in range(4):
			check(m.swipe_groups(crossing, direction).is_empty(), "No legal release remains")
	for cars in m.lanes:
		for car: Traffic.Vehicle in cars:
			check(car.segment == Traffic.INCOMING_SEGMENT or car.stalled, "No playable motion remains")
	var frozen := m.tick
	m.step()
	check(m.tick == frozen and m.swipe(Traffic.NORTH) == 0, "Gridlock freezes play")

func _initialize() -> void:
	full_bars()
	tokyo()
	pressure_sources()
	outlet()
	chicago(210, true)
	chicago(45, false)
	chicago(210, true, false)
	chicago(45, false, false)
	print("Spillback: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))
