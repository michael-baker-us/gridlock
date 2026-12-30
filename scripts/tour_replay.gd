extends RefCounted
## Five seconds of display state at 15 Hz. Playback has its own vehicles and
## gates and never calls step(), consumes random numbers or writes a result.
var frames: Array[Dictionary] = []
var view: Traffic
var elapsed := 0.0
var index := -1

func capture(m: Traffic) -> void:
	if m.tour.is_empty() or m.tick <= 0 or (m.tick%4 != 0 and m.failed_lane < 0): return
	var cars := []
	var gates := []
	for lane in m.lanes:
		for c: Traffic.Vehicle in lane:
			cars.append([c.id,c.lane,c.units,c.front,c.speed,c.tint,c.role,c.segment,c.local_service])
	for g in m.local_gates:
		gates.append([g.state,g.started,g.due,g.deadline])
	frames.append({"cars":cars,"gates":gates,"tick":m.tick,"phase":m.phase.current(m.tick) if m.continuous_flow else (-1 if m.commands.is_empty() else m.commands.back().y),
		"command":Vector2i(-1,-1) if m.commands.is_empty() else m.commands.back(),
		"conversion":m.conversion_state, "blocks":m.blocked_crossings.duplicate(),"last":m.city.last_block})
	if frames.size()>76: frames.pop_front()

func begin(m: Traffic) -> void:
	view = Traffic.new(m.seed_value,m.level,m.difficulty,m.continuous_flow,m.queue_overload,m.city.mode,m.city.leg)
	view.city.regional_ride = m.city.regional_ride
	elapsed = 0
	index = -1

func update(town: Town, dt: float, reduced: bool) -> bool:
	elapsed += dt
	var next := mini(frames.size()-1,floori(elapsed*15))
	if next != index:
		index = next
		var frame := frames[index]
		view.tick = frame.tick
		view.phase.target = frame.phase
		view.commands.clear()
		if frame.command.y >= 0:
			view.commands.append(frame.command)
		view.conversion_state = frame.conversion
		view.blocked_crossings.assign(frame.blocks)
		for lane in view.lanes: lane.clear()
		# Interpolate the recorded lane coordinates, including on curves.
		# A vehicle changing lanes must never blend unrelated coordinates.
		var following := {}
		if index + 1 < frames.size():
			for data in frames[index + 1].cars:
				following[data[0]] = data
		for data in frame.cars:
			var c := Traffic.Vehicle.new()
			c.id = data[0]
			c.lane = data[1]
			c.units = data[2]
			c.front = data[3]
			c.previous = c.front
			c.speed = data[4]
			c.tint = data[5]
			c.role = data[6]
			c.segment = data[7]
			c.local_service = data[8]
			if following.has(c.id):
				var other: Array = following[c.id]
				if other[1] == c.lane:
					c.front = other[3]
				elif view.roads[c.lane].receiver == other[1]:
					var receiver := view.roads[c.lane].receiver_segment
					c.front = other[3] + view.roads[c.lane].clearances.back() - view.clearance_for(other[1], receiver - 1)
			view.lanes[c.lane].append(c)
		for i in view.local_gates.size():
			var g := view.local_gates[i]
			var data: Array = frame.gates[i]
			g.state = data[0]
			g.started = data[1]
			g.due = data[2]
			g.deadline = data[3]
	town.sync(view, clampf(elapsed * 15 - index, 0.0, 1.0), reduced)
	return elapsed >= frames.size()/15.0 + 0.65
