class_name Traffic
extends RefCounted
## Fixed-step simulation of one-way roads with shared, directional input.

const TUNING_VERSION := 8
const DT := 1.0 / 60.0
const NORTH := 0
const EAST := 1
const WEST := 2
const SOUTH := 3
const DIRECTIONS := [Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK]
const NAMES := ["up", "right", "left", "down"]
const UNIT := 0.92
const GAP := 0.20
const CAPACITY := 5
const CROSS_HALF := 0.78
const ROUNDABOUT_RADIUS := 2.35
const ROUNDABOUT_EDGE := ROUNDABOUT_RADIUS + 0.25
const ROUNDABOUT_GAP := 0.36
const BRAKE := 9.0
const WARNING_TICKS := 180 # Saturation for queue urgency; never a loss timer.
const BLOCKED_CONFIRM_TICKS := 6
const DEADLOCK_CONFIRM_TICKS := 12
const STALL_EPSILON := 0.001
const LEVEL_NAMES := ["Market Corner", "Park Avenue", "Bakery District", "Downtown"]
const GOALS := [12, 22, 35, 0]
const LEVEL_COUNT := 4
const CROSSING_COUNTS := [1, 2, 4, 4]
const PALETTE := [Color("#f6bb54"), Color("#e87f68"), Color("#64aeb4"), Color("#f2d5a2"), Color("#86b684"), Color("#a894c8")]

class Road:
	var direction: int
	var crossings: Array[int]
	var origin: Vector3
	var stops: Array[float] = []
	var clearances: Array[float] = []
	var capacities: Array[int] = []
	var turn: Curve3D
	var turn_start := 0.0
	var turn_end := 0.0
	var turn_exit := Vector3.ZERO

	func _init(heading: int, junctions: Array[int], centers: Array[Vector3], circle: int) -> void:
		direction = heading
		crossings = junctions
		origin = centers[junctions[0]]
		var travel: Vector3 = DIRECTIONS[direction]
		for crossing in crossings:
			var center := centers[crossing]
			var progress := (center - origin).dot(travel)
			if crossing == circle:
				# The roundabout is a reserved, curved final crossing. Queue
				# capacity comes from the actual shorter approach geometry.
				turn_start = progress - ROUNDABOUT_EDGE
				turn = _circle_path(center, travel)
				turn_end = turn_start + turn.get_baked_length()
				turn_exit = center + travel * ROUNDABOUT_EDGE
				stops.append(turn_start)
				var space := CAPACITY if clearances.is_empty() else mini(CAPACITY, floori((turn_start - clearances.back()) / UNIT))
				capacities.append(space)
				clearances.append(turn_end)
			else:
				stops.append(progress - CROSS_HALF)
				clearances.append(progress + CROSS_HALF)
				capacities.append(CAPACITY)

	func _circle_path(center: Vector3, travel: Vector3) -> Curve3D:
		var curve := Curve3D.new()
		curve.bake_interval = 0.075
		curve.add_point(center - travel * ROUNDABOUT_EDGE, Vector3.ZERO, travel * 0.40)
		# Every entry circulates around the island in the same direction.
		var entry := atan2(-travel.z, -travel.x)
		for i in range(5):
			var angle := entry + 0.44 + (PI - 0.88) * i / 4.0
			var radial := Vector3(cos(angle), 0, sin(angle))
			var tangent := Vector3(-sin(angle), 0, cos(angle))
			curve.add_point(center + radial * 1.64, -tangent * 0.32, tangent * 0.32)
		curve.add_point(center + travel * ROUNDABOUT_EDGE, -travel * 0.40)
		return curve

class Vehicle:
	var id: int
	var lane: int
	var units: int
	var front: float
	var previous: float
	var speed := 0.0
	var tint: Color
	var segment := 0
	var granted := false
	var scored := false
	var stalled := false
	var length: float:
		get: return units * UNIT - GAP
	var rear: float:
		get: return front - length
	var max_speed: float:
		get: return 3.65 if units == 1 else 3.15

class Reservation:
	var lane: int
	var segment: int
	var cars: Array[Vehicle]
	func _init(road: int, portion: int, members: Array[Vehicle]) -> void:
		lane = road
		segment = portion
		cars = members

var level: int
var centers: Array[Vector3] = []
var roundabout := -1
var roads: Array[Road] = []
var lanes: Array[Array] = []
var owners: Array[Reservation] = []
var crossing_stall: Array[int] = []
var blocked_crossings: Array[bool] = []
var deadlock_ticks := 0
var blocked: Array[int] = []
var warning: Array[Array] = []
var due: Array[int] = []
var upcoming: Array[int] = []
var rng := RandomNumberGenerator.new()
var director: ArrivalDirector
var seed_value: int
var tick := 0
var score := 0
var cleared := 0
var started := false
var completed := false
var failed_lane := -1
var failed_segment := -1
var events: Array[Dictionary] = []
# Each accepted gesture is recorded once. Individual crossing grants are events.
var commands: Array[Vector2i] = []
var _next_id := 1

func _init(run_seed: int = 1, board: int = 0) -> void:
	seed_value = run_seed
	level = clampi(board, 0, LEVEL_COUNT - 1)
	_build_layout()
	director = ArrivalDirector.new(run_seed, roads.size(), level)
	rng.seed = run_seed
	owners.resize(centers.size())
	crossing_stall.resize(centers.size())
	crossing_stall.fill(0)
	blocked_crossings.resize(centers.size())
	blocked_crossings.fill(false)
	for lane in range(roads.size()):
		lanes.append([])
		blocked.append(0)
		var timers: Array[int] = []
		timers.resize(roads[lane].crossings.size())
		timers.fill(0)
		warning.append(timers)
		due.append(90 + lane * 32)
		upcoming.append(1)
		var opening := 3 if lane == 0 else (2 if level > 0 and lane < 3 else 1)
		for i in range(opening):
			_admit(lane, 1, true)
			lanes[lane].back().tint = PALETTE[(lane + i) % PALETTE.size()]

func _add_road(direction: int, crossings: Array[int]) -> void:
	roads.append(Road.new(direction, crossings, centers, roundabout))

func _build_layout() -> void:
	const SPACING := 6.9
	match level:
		0:
			centers = [Vector3.ZERO]
			_add_road(NORTH, [0])
			_add_road(EAST, [0])
		1:
			centers = [Vector3(0, 0, SPACING / 2), Vector3(0, 0, -SPACING / 2)]
			_add_road(NORTH, [0, 1])
			_add_road(EAST, [0])
			_add_road(EAST, [1])
		2:
			# The former scenic circle now handles east and south traffic.
			centers = [Vector3(-SPACING / 2, 0, SPACING / 2), Vector3(-SPACING / 2, 0, -SPACING / 2), Vector3(SPACING / 2, 0, -SPACING / 2), Vector3(SPACING / 2, 0, SPACING / 2)]
			roundabout = 3
			_add_road(NORTH, [0, 1])
			_add_road(EAST, [0, 3])
			_add_road(WEST, [2, 1])
			_add_road(SOUTH, [2, 3])
		3:
			# A directed cycle allows a true network deadlock. Each street
			# still runs straight through two junctions and exits the map.
			centers = [Vector3(-SPACING / 2, 0, SPACING / 2), Vector3(-SPACING / 2, 0, -SPACING / 2), Vector3(SPACING / 2, 0, -SPACING / 2), Vector3(SPACING / 2, 0, SPACING / 2)]
			_add_road(NORTH, [0, 1])
			_add_road(EAST, [1, 2])
			_add_road(SOUTH, [2, 3])
			_add_road(WEST, [3, 0])

func lane_count() -> int:
	return roads.size()

func crossing_count() -> int:
	return centers.size()

func goal() -> int:
	return GOALS[level]

func stop_for(lane: int, segment: int = 0) -> float:
	return roads[lane].stops[segment]

func capacity_for(lane: int, segment: int = 0) -> int:
	return roads[lane].capacities[segment]

func clearance_for(lane: int, segment: int) -> float:
	return roads[lane].clearances[segment]

func exit_for(lane: int) -> float:
	return roads[lane].clearances.back() + 3.2

func linear_world(lane: int, progress: float) -> Vector3:
	var road := roads[lane]
	return road.origin + DIRECTIONS[road.direction] * progress

func world(lane: int, progress: float) -> Vector3:
	var road := roads[lane]
	if road.turn == null or progress < road.turn_start:
		return linear_world(lane, progress)
	if progress <= road.turn_end:
		return road.turn.sample_baked(progress - road.turn_start, true)
	return road.turn_exit + DIRECTIONS[road.direction] * (progress - road.turn_end)

func heading_at(lane: int, progress: float) -> Vector3:
	var road := roads[lane]
	if road.turn == null or progress < road.turn_start - 0.1 or progress > road.turn_end + 0.1:
		return DIRECTIONS[road.direction]
	return (world(lane, progress + 0.06) - world(lane, progress - 0.06)).normalized()

func following_gap(car: Vehicle) -> float:
	var road := roads[car.lane]
	if road.turn != null and car.front > road.turn_start and car.rear < road.turn_end:
		return ROUNDABOUT_GAP
	return GAP

func segment_count(lane: int) -> int:
	return roads[lane].crossings.size()

func occupancy(lane: int, segment: int = 0) -> int:
	var used := 0
	for car: Vehicle in lanes[lane]:
		# In-flight vehicles reserve their next queue before entering it.
		if car.segment == segment or (car.granted and car.segment + 1 == segment):
			used += car.units
	return used

func _admit(lane: int, units: int, packed: bool = false) -> bool:
	if occupancy(lane) + units > capacity_for(lane):
		return false
	var car := Vehicle.new()
	car.id = _next_id
	car.lane = lane
	car.units = units
	car.tint = PALETTE[rng.randi_range(0, PALETTE.size() - 1)]
	var stop := stop_for(lane)
	var boundary := stop - capacity_for(lane) * UNIT
	var front := stop if packed else boundary + car.length
	if not lanes[lane].is_empty():
		var tail: Vehicle = lanes[lane].back()
		front = minf(front, tail.rear - GAP)
	if front - car.length < boundary - 0.001:
		return false
	car.front = front
	car.previous = front
	lanes[lane].append(car)
	_next_id += 1
	return true

func road_at(crossing: int, direction: int) -> int:
	for lane in range(roads.size()):
		if roads[lane].direction == direction and crossing in roads[lane].crossings:
			return lane
	return -1

func candidates(crossing: int, direction: int) -> Array[Vehicle]:
	var result: Array[Vehicle] = []
	if crossing < 0 or crossing >= crossing_count() or owners[crossing] != null:
		return result
	var lane := road_at(crossing, direction)
	if lane < 0:
		return result
	var segment := roads[lane].crossings.find(crossing)
	# A release commits the entire waiting group. When the next block has
	# insufficient room, safe following can stop that group in the junction.
	for car: Vehicle in lanes[lane]:
		if car.segment == segment and not car.granted:
			result.append(car)
	return result

## Estimate excess traffic if this group is sent while its next block is busy.
## A downstream release in the same direction drains its exit automatically.
func spill_risk(group: Array[Vehicle]) -> int:
	if group.is_empty():
		return 0
	var lead: Vehicle = group.front()
	var next := lead.segment + 1
	if next >= segment_count(lead.lane):
		return 0
	var downstream_crossing := roads[lead.lane].crossings[next]
	var downstream: Reservation = owners[downstream_crossing]
	var projected := occupancy(lead.lane, next)
	for car in group:
		projected += car.units
	if downstream == null:
		for car in candidates(downstream_crossing, roads[lead.lane].direction):
			projected -= car.units
	elif downstream.lane == lead.lane:
		for car in downstream.cars:
			if car.segment == next:
				projected -= car.units
	return maxi(0, projected - capacity_for(lead.lane, next))

func blocked_count() -> int:
	return blocked_crossings.count(true)

func relief_direction() -> int:
	for crossing in range(crossing_count()):
		if not blocked_crossings[crossing]:
			continue
		var owner: Reservation = owners[crossing]
		if owner == null or owner.segment + 1 >= segment_count(owner.lane):
			continue
		var next := roads[owner.lane].crossings[owner.segment + 1]
		var direction := roads[owner.lane].direction
		if not candidates(next, direction).is_empty():
			return direction
	return -1

func available(direction: int) -> bool:
	if completed or failed_lane >= 0:
		return false
	for crossing in range(crossing_count()):
		if not candidates(crossing, direction).is_empty():
			return true
	return false

func swipe(direction: int) -> int:
	if direction < 0 or direction >= DIRECTIONS.size() or completed or failed_lane >= 0:
		return 0
	# Snapshot all legal groups before changing any reservations. A car can
	# cross at most one stop per stroke, including on linked roads.
	var plans: Array[Reservation] = []
	var crossings: Array[int] = []
	for crossing in range(crossing_count()):
		var members := candidates(crossing, direction)
		if not members.is_empty():
			var lane: int = members.front().lane
			plans.append(Reservation.new(lane, roads[lane].crossings.find(crossing), members))
			crossings.append(crossing)
	if plans.is_empty():
		return 0
	started = true
	commands.append(Vector2i(tick, direction))
	for i in range(plans.size()):
		var plan := plans[i]
		for car in plan.cars:
			car.granted = true
		owners[crossings[i]] = plan
		events.append({"kind": "release", "crossing": crossings[i], "lane": plan.lane, "direction": direction, "cars": plan.cars.size()})
	return plans.size()

func _limit(car: Vehicle) -> float:
	var next := car.segment + int(car.granted)
	if next < segment_count(car.lane):
		return stop_for(car.lane, next)
	return exit_for(car.lane) + car.length + 1.0

func _move() -> void:
	for lane in range(lane_count()):
		var leader: Vehicle = null
		for car: Vehicle in lanes[lane]:
			car.previous = car.front
			var limit := _limit(car)
			if leader != null:
				limit = minf(limit, leader.rear - following_gap(car))
			var room := maxf(0.0, limit - car.front)
			var target := minf(car.max_speed, sqrt(2.0 * BRAKE * room))
			var acceleration := 7.5 if car.units == 1 else 5.0
			car.speed = move_toward(car.speed, target, (BRAKE if target < car.speed else acceleration) * DT)
			var distance := minf(room, car.speed * DT)
			car.front += distance
			car.stalled = limit - car.front <= STALL_EPSILON
			if distance < 0.00001:
				car.speed = 0.0
			leader = car

func _clear() -> void:
	for crossing in range(crossing_count()):
		var owner := owners[crossing]
		if owner == null:
			continue
		var finish := clearance_for(owner.lane, owner.segment)
		var all_clear := true
		for car in owner.cars:
			if car.rear < finish:
				all_clear = false
			elif car.segment == owner.segment:
				car.segment += 1
				car.granted = false
				if car.segment == segment_count(car.lane):
					car.scored = true
					cleared += 1
					score += 10
					events.append({"kind": "score", "value": 10})
		if all_clear:
			owners[crossing] = null
	for lane in range(lane_count()):
		for index in range(lanes[lane].size() - 1, -1, -1):
			var car: Vehicle = lanes[lane][index]
			if car.scored and car.rear > exit_for(lane):
				lanes[lane].remove_at(index)

func _schedule(lane: int) -> void:
	var arrival := director.next(lane, tick)
	due[lane] = tick + arrival.x
	upcoming[lane] = arrival.y

func _arrivals() -> void:
	for lane in range(lane_count()):
		if blocked[lane] != 0:
			if _admit(lane, blocked[lane]):
				blocked[lane] = 0
				_schedule(lane)
		elif tick >= due[lane]:
			if _admit(lane, upcoming[lane]):
				_schedule(lane)
			else:
				blocked[lane] = upcoming[lane]

func _pressure() -> void:
	for lane in range(lane_count()):
		for segment in range(segment_count(lane)):
			var used := occupancy(lane, segment)
			var waiting := 0
			for car: Vehicle in lanes[lane]:
				if car.segment == segment and not car.granted:
					waiting += car.units
			var capacity := capacity_for(lane, segment)
			var full := waiting >= capacity or (segment == 0 and blocked[lane] > 0 and used + blocked[lane] > capacity and waiting + blocked[lane] > capacity)
			if full:
				if warning[lane][segment] == 0:
					events.append({"kind": "warning", "lane": lane, "segment": segment, "crossing": roads[lane].crossings[segment]})
				warning[lane][segment] = mini(WARNING_TICKS, warning[lane][segment] + 1)
			else:
				warning[lane][segment] = 0

func _check_gridlock() -> void:
	for crossing in range(crossing_count()):
		var owner := owners[crossing]
		var stalled_inside := false
		if owner != null:
			var start := stop_for(owner.lane, owner.segment)
			var finish := clearance_for(owner.lane, owner.segment)
			for car in owner.cars:
				if car.stalled and car.front > start + STALL_EPSILON and car.rear < finish - STALL_EPSILON:
					stalled_inside = true
					break
		crossing_stall[crossing] = mini(BLOCKED_CONFIRM_TICKS, crossing_stall[crossing] + 1) if stalled_inside else 0
		var previously_blocked := blocked_crossings[crossing]
		blocked_crossings[crossing] = crossing_stall[crossing] == BLOCKED_CONFIRM_TICKS
		if blocked_crossings[crossing] and not previously_blocked:
			events.append({"kind": "backup", "crossing": crossing, "lane": owner.lane, "blocked_count": blocked_count()})
	# Every junction must be physically occupied by stopped traffic. Even if
	# all are currently reserved, a moving or movable car can still resolve
	# the backup. An ordinary full approach is never a terminal condition.
	if blocked_count() != crossing_count():
		deadlock_ticks = 0
		return
	for lane in lanes:
		for car: Vehicle in lane:
			if not car.stalled:
				deadlock_ticks = 0
				return
	for direction in range(DIRECTIONS.size()):
		if available(direction):
			deadlock_ticks = 0
			return
	deadlock_ticks += 1
	if deadlock_ticks >= DEADLOCK_CONFIRM_TICKS:
		var owner := owners[0]
		failed_lane = owner.lane
		failed_segment = owner.segment
		events.append({"kind": "loss", "lane": failed_lane, "segment": failed_segment, "crossing": 0, "blocked_count": crossing_count()})

func step() -> void:
	if not started or completed or failed_lane >= 0:
		return
	tick += 1
	_move()
	_clear()
	if goal() > 0 and cleared >= goal():
		completed = true
		events.append({"kind": "complete", "level": level})
		return
	_arrivals()
	_pressure()
	_check_gridlock()

func take_events() -> Array[Dictionary]:
	var result := events
	events = []
	return result
