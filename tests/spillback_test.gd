extends SceneTree
## Exercise exit movement, recoverable spillback and genuine cyclic gridlock.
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

func outlets() -> void:
	# Force the worst congestion on every real exit. Include scored cars
	# and long vans whose tails still own the crossing at the stripes.
	for level in Traffic.LEVEL_COUNT:
		var m := Traffic.new(1725, level, 2, true, false)
		for cars in m.lanes:
			cars.clear()
		m.spillback = WorldTour.contains(level)
		m.blocked_crossings.fill(true)
		for units in [1, 2]:
			for lane in m.lane_count():
				if m.is_feeder(lane):
					continue
				var car := m._add_vehicle(lane, units, m.outlet_for(lane))
				car.segment = m.segment_count(lane)
				car.scored = car.rear >= m.clearance_for(lane, car.segment - 1)
				if not car.scored:
					car.segment -= 1
					car.granted = true
			m._move()
			for lane in m.lane_count():
				if m.is_feeder(lane):
					continue
				var car: Traffic.Vehicle = m.lanes[lane].front()
				check(car.front > car.previous and not car.stalled, "%s lane %d, size %d leaves a blocked district" % [Traffic.LEVEL_NAMES[level], lane, units])
				m.lanes[lane].clear()

func las_vegas() -> void:
	var level := Traffic.LEVEL_NAMES.find("Las Vegas")
	for overload in [true, false]:
		var m := Traffic.new(1725, level, 2, true, overload)
		var congested := false
		for t in 4800:
			if t % 120 == 0:
				m.swipe((t / 120) % 2)
			m.step()
			congested = congested or m.spillback
			if m.completed or m.failed_lane >= 0:
				break
		check(congested and m.completed and m.failed_lane < 0, "Las Vegas recovers from the tick 340 exit freeze and finishes")
	var single := Traffic.new(1725, level, 2, false, false)
	var directions := [Traffic.NORTH, Traffic.EAST, Traffic.SOUTH, Traffic.WEST]
	var trapped := false
	for t in 6000:
		if t % 90 == 0:
			single.swipe(directions[(t / 90) % 4])
		single.step()
		trapped = trapped or single.blocked_count() > 0
		if single.completed or single.failed_lane >= 0:
			break
	check(single.completed and not trapped, "Single releases leave room for opposite lanes to exit the Strip")
	var held := Traffic.new(1725, level, 2, true, false)
	held.swipe(Traffic.NORTH)
	for t in 1372:
		held.step()
	var before := held.cleared
	for t in 600:
		held.step()
	check(held.cleared > before and held.failed_lane < 0, "Both directions keep draining on a held Las Vegas green")

func linked_blocks() -> void:
	for level in [34, 60, 63, Traffic.LEVEL_NAMES.find("Las Vegas")]:
		var m := Traffic.new(1736, level, 1, false)
		m.spillback = true
		m.lanes[0].clear()
		for i in range(m.capacity_for(0, 1)):
			var car := m._add_vehicle(0, 1, m.stop_for(0, 1) - i * Traffic.UNIT)
			car.segment = 1
		var waiting := m._add_vehicle(0, 1, m.stop_for(0))
		var crossing := m.roads[0].crossings[0]
		check(m._lane_candidates(crossing, 0, false).is_empty(), "Keep a connector clear when the middle block is full")
		m.lanes[0].pop_front()
		check(waiting in m._lane_candidates(crossing, 0, false), "A free space restores service to the connector")

# Trace only links that can admit traffic beyond downstream capacity.
# A closed loop shorter than the board can freeze play without a result.
func short_loop(edges: Array, start: int, current: int, visited: Array) -> bool:
	for next: int in edges[current]:
		if next == start and visited.size() < edges.size():
			return true
		if not visited.has(next) and short_loop(edges, start, next, visited + [next]):
			return true
	return false

func tour_loops() -> void:
	for level in range(WorldTour.FIRST, Traffic.LEVEL_COUNT):
		var m := Traffic.new(1725, level)
		var edges := []
		for crossing in m.crossing_count():
			edges.append([])
		for lane in m.lane_count():
			if not m.allows_spillback(lane):
				continue
			var path := m.roads[lane].crossings
			for i in range(path.size() - 1):
				edges[path[i]].append(path[i + 1])
		for start in m.crossing_count():
			check(not short_loop(edges, start, start, [start]), "%s has an unprotected partial loop at %d" % [Traffic.LEVEL_NAMES[level], start])

	# Berlin used to leave one empty crossing with no releases. Lima can
	# still block the full perimeter with the very same swipe sequence.
	for name in ["Berlin", "Lima"]:
		var m := Traffic.new(1725, Traffic.LEVEL_NAMES.find(name), 2, false, false)
		var headings := [Traffic.NORTH, Traffic.EAST, Traffic.SOUTH, Traffic.WEST]
		for t in 9000:
			if t % 90 == 0:
				m.swipe(headings[(t / 90) % 4])
			m.step()
			if m.failed_lane >= 0 or m.completed:
				break
		if name == "Berlin":
			check(m.completed, "The Berlin connector stays clear and all 92 trips finish")
		else:
			check(m.failed_lane >= 0 and not m.overloaded and m.blocked_count() == 6, "Lima can still lock all six junctions")
			for cars in m.lanes:
				for car: Traffic.Vehicle in cars:
					check(not car.scored, "No scored vehicle is holding the Lima gridlock")

func recovery_window() -> void:
	var m := Traffic.new(42, 21, 2, true)
	m.due.fill(999999)
	for lane in m.lanes:
		lane.clear()
	for i in range(Traffic.CAPACITY):
		m._admit(0, 1, true)
	m.pressure[0][0] = ceili(m.pressure_limit(0, 0) * 0.85)
	m.city.monitor(m)
	m.swipe(Traffic.NORTH)
	for step in range(30):
		m.step()
	check(m.pressure[0][0] == 0 and not m.overloaded, "A timely green saves a full queue after an incident")
	m = Traffic.new(42, 21, 2, true)
	m.spillback = true
	m.swipe(Traffic.NORTH)
	check(m.relief_until == 0, "An ordinary grant gives no outlet relief")
	m = Traffic.new(42, 21, 2, true)
	m.spillback = true
	m.pressure[0][0] = m.queue_limit / 4
	m.swipe(Traffic.NORTH)
	check(m.relief_until == 90, "Serving a backed-up lane speeds partial drainage")
	m.tick += 1
	m.swipe(Traffic.NORTH)
	check(m.relief_until == 90, "Repeating a command cannot extend the window")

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
	# With overload off, the green must continue serving the open road.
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
	check(relaxed.failed_lane < 0 and relaxed.cleared > standard.cleared, "Tokyo keeps serving green traffic after the first full red bar")

func chicago(cadence: int, overload: bool) -> void:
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
	check(warned, "Pressure warnings remain active")
	if cadence == 180:
		check(partial and recovered, "Slower swipes give a recoverable physical backup")
	else:
		check(not partial, "Earlier changes keep Chicago crossings moving")
	check(m.completed and loss.is_empty(), "Chicago finishes through congestion at both swipe cadences")

func cyclic_gridlock() -> void:
	# Downtown's four streets can still trap each other inside the board.
	var m := Traffic.new(1725, 3)
	for t in 10800:
		if t % 36 == 0:
			m.swipe((t / 36) % 4)
		m.step()
		if m.failed_lane >= 0:
			break
	check(m.failed_lane >= 0 and not m.overloaded and m.blocked_count() == m.crossing_count(), "A real cycle still ends the run")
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
	outlets()
	las_vegas()
	linked_blocks()
	tour_loops()
	recovery_window()
	for overload in [true, false]:
		chicago(180, overload)
		chicago(90, overload)
	cyclic_gridlock()
	print("Spillback: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))
