class_name Traffic
extends RefCounted
## Fixed-step lane simulation with shared directional input.

const TUNING_VERSION := 31
const SCORE_VERSION := 4
const City = preload("res://scripts/tour_play.gd")
var city := City.new()
var second_circle := -1

func is_circle(crossing: int) -> bool:
	return crossing >= 0 and (crossing == roundabout or crossing == second_circle)

const QUICK_TICKS := 120
const CARS_PER_TIER := 3
const MAX_MULTIPLIER := 4
const Phase = preload("res://scripts/phase_controller.gd")
const CHANGE_TICKS := Phase.AMBER
const CLEAR_POINTS := 10
const MAX_WAIT_BONUS := 10
const WAIT_POINT_TICKS := 30
const NONSTOP_POINTS := 5
const START_DELAY := 180
# One point per stopped space per playable tick. Five spaces fill the
# meter in 5, 4 or 3 seconds, depending on the selected traffic rate.
const QUEUE_LIMITS := [1500, 1200, 900]
const ALERT_FRACTION := 0.5
const TOUR_ALERT := 0.15
const SPILL_FRACTION := 0.20
const SHARED_MERGES := [22, 36, 49, 51, 53, 58, 75, 78, 86, 97, 101, 112, 116]
const OUTLET_TICKS := 300
const ROTARY_OUTLET_UNITS := 2
const ROTARY_OUTLET_TICKS := 30
const CRITICAL_FRACTION := 0.75
const DT := 1.0 / 60.0
const NORTH := 0
const EAST := 1
const WEST := 2
const SOUTH := 3
const DIRECTIONS := [Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK]
const NAMES := ["up", "right", "left", "down"]
const OPPOSITE := [SOUTH, WEST, EAST, NORTH]

const UNIT := 0.92
const GAP := 0.20
const CAPACITY := 5
const INCOMING_SEGMENT := -1
const CAR_SPEED := 3.65
const VAN_SPEED := 3.15
# Each road begins beyond the supported portrait camera bounds. The
# different lengths keep the incoming approach on its authored street.
const ENTRY_LENGTHS := [
	[5.0, 4.5], [6.0, 11.0, 5.0], [12.0, 7.0, 8.5, 10.0],
	[16.5, 6.5, 16.5, 6.5], [5.5, 7.0], [15.0, 7.5, 6.5],
	[4.5, 8.5, 8.5], [19.0, 5.5, 19.0, 5.5], [8.5, 15.5, 9.5, 6.5],
	[6.0, 11.0, 5.0], [8.5, 17.5, 11.0, 7.5],
	[14.0, 15.0], [16.0, 14.0, 10.0], [12.0, 12.0, 10.0],
	[14.0, 14.0, 14.0, 14.0], [14.0, 14.0, 12.0], [14.0, 14.0, 12.0], [15.0, 0.0, 0.0, 14.0, 14.0],
	[16.0, 14.0, 22.0, 14.0, 14.0], [20.0, 20.0, 20.0, 20.0], [20.0, 20.0, 20.0, 20.0, 20.0]
]
const CROSS_HALF := 0.78
const SKEW_HALF := 1.25
const ROUNDABOUT_RADIUS := 2.35
const ROUNDABOUT_EDGE := ROUNDABOUT_RADIUS + 0.25
const ROUNDABOUT_LANE_RADIUS := 1.64
# Right-hand traffic circulates counterclockwise in the X/Z top-down plane.
const ROUNDABOUT_CIRCULATION := -1.0
const ROUNDABOUT_GAP := 0.36
const BRAKE := 9.0
const WARNING_TICKS := 180 # Saturation for queue urgency; never a loss timer.
const BLOCKED_CONFIRM_TICKS := 6
const DEADLOCK_CONFIRM_TICKS := 12
const STALL_EPSILON := 0.001
static var LEVEL_NAMES := WorldTour.append_field(["Market Corner", "Park Avenue", "Bakery District", "Downtown", "Harbor Drawbridge", "Rail Yard", "Hilltop Circle", "Coastal Loop", "Old Town", "Garden Bend", "Crescent Circle", "Terminal Loop", "Skyway Exit", "Garage Rush", "Highway Merge", "Tram Avenue", "Incident Response", "Express Exit", "Spiral Terrace", "Maple Street", "Station Square"], "name")
static var GOALS := WorldTour.append_field([12, 22, 35, 100, 35, 45, 50, 0, 36, 42, 55, 36, 36, 36, 36, 42, 36, 36, 50, 24, 36], "goal")
const ORIGINAL_LEVEL_COUNT := 8
const CLASSIC_LEVEL_COUNT := 11
const MAPLE := 19
const STATION := 20
const CITY_LEVEL_COUNT := 21
const LEVEL_COUNT := CITY_LEVEL_COUNT + WorldTour.COUNT
const LANE_OFFSET := 0.72
const LANE_HALF := 0.72
const WIDE_STOP := 2.10
const RETURN_ROAD := 11
const SKYWAY := 12
const GARAGE := 13
const HIGHWAY := 14
const TRAM := 15
const INCIDENT := 16
const EXPRESS := 17
const SPIRAL := 18
static var CROSSING_COUNTS := WorldTour.append_field([1, 2, 4, 4, 2, 4, 2, 4, 3, 2, 3, 3, 3, 2, 3, 4, 3, 4, 4, 1, 2], "crossings")
const DRAWBRIDGE := 1
const RAILWAY := 2
const OPEN := 0
const DRAINING := 1
const CLOSED := 2
const GATE_WARNING_TICKS := 120
const BRIDGE_HALF := 1.28
const BRIDGE_STOP_HALF := 1.60
const RAIL_STOP_HALF := 1.35
const PALETTE := [Color("#f6bb54"), Color("#e87f68"), Color("#64aeb4"), Color("#f2d5a2"), Color("#86b684"), Color("#a894c8")]

class Road:
	var direction: int
	var stop_directions: Array[int] = []
	var crossings: Array[int]
	var origin: Vector3
	var stops: Array[float] = []
	var clearances: Array[float] = []
	var capacities: Array[int] = []
	var junction_progress: Array[float] = []
	var turn: Curve3D
	var turn_start := 0.0
	var turn_end := 0.0
	var turn_exit := Vector3.ZERO
	var turn_heading := Vector3.ZERO
	var route: Curve3D
	var route_start := 0.0
	var route_end := 0.0
	var route_head := Vector3.ZERO
	var route_tail := Vector3.ZERO
	var curved_sections: Array[Vector2] = []
	var bend: Curve3D
	var bend_start := 0.0
	var bend_end := 0.0
	var circulation := ROUNDABOUT_CIRCULATION
	var circle_scale := 1.0
	var divided := false
	var receiver := -1
	var receiver_segment := -1

	func _init(heading: int, junctions: Array[int], centers: Array[Vector3], circle: int, gates: Array[int], gate_half: float, circle_direction: float = ROUNDABOUT_CIRCULATION, scale_value: float = 1.0) -> void:
		circulation = circle_direction
		circle_scale = scale_value
		direction = heading
		crossings = junctions
		stop_directions.resize(crossings.size())
		stop_directions.fill(direction)
		origin = centers[junctions[0]]
		var travel: Vector3 = DIRECTIONS[direction]
		for crossing in crossings:
			var center := centers[crossing]
			var progress := (center - origin).dot(travel)
			junction_progress.append(progress)
			if crossing == circle:
				# The roundabout is a reserved, curved final crossing. Queue
				# capacity comes from the actual shorter approach geometry.
				turn_start = progress - (ROUNDABOUT_EDGE * circle_scale)
				turn = _circle_path(center, travel)
				turn_end = turn_start + turn.get_baked_length()
				turn_exit = center + travel * (ROUNDABOUT_EDGE * circle_scale)
				turn_heading = travel
				stops.append(turn_start)
				var space := CAPACITY if clearances.is_empty() else mini(CAPACITY, floori((turn_start - clearances.back()) / UNIT))
				capacities.append(space)
				clearances.append(turn_end)
			else:
				var half := gate_half if crossing in gates else CROSS_HALF
				var stop := progress - half
				var space := CAPACITY if clearances.is_empty() else mini(CAPACITY, floori((stop - clearances.back()) / UNIT))
				stops.append(stop)
				clearances.append(progress + half)
				capacities.append(space)

	## Build a continuous path through staggered junctions. Straight local
	## crossing stubs keep clearance predictable, while the links can bend
	## immediately after the reserved area. A rotary remains a curved exit.
	func shape(centers: Array[Vector3], circle: int, gates: Array[int], gate_half: float, angles: Array[float], link_handles: Dictionary = {}) -> void:
		var headings: Array[Vector3] = []
		var before: Array[Vector3] = []
		var after: Array[Vector3] = []
		var halves: Array[float] = []
		for i in range(crossings.size()):
			var crossing := crossings[i]
			var heading: Vector3 = DIRECTIONS[stop_directions[i]].rotated(Vector3.UP, deg_to_rad(angles[i]))
			var half := gate_half if crossing in gates else SKEW_HALF
			if crossing == circle:
				half = (ROUNDABOUT_EDGE * circle_scale)
			headings.append(heading)
			halves.append(half)
			var stub := half + (0.0 if crossing == circle else 0.08)
			before.append(centers[crossing] - heading * stub)
			after.append(centers[crossing] + heading * stub)
		route_head = headings.front()
		route_tail = headings.back()
		route = Curve3D.new()
		route.bake_interval = 0.06
		route.add_point(origin - route_head * 8.1, Vector3.ZERO, route_head * 2.0)
		for i in range(crossings.size()):
			var crossing := crossings[i]
			var heading := headings[i]
			var incoming := 1.7 if i == 0 else float(link_handles.get(i - 1, after[i - 1].distance_to(before[i]) / 3.0))
			if crossing == circle:
				route.add_point(before[i], -heading * incoming)
				break
			var stub_handle := heading * ((halves[i] + 0.08) / 3.0)
			var next_point := before[i + 1] if i + 1 < crossings.size() else centers[crossing] + route_tail * 6.7
			var outgoing := float(link_handles.get(i, after[i].distance_to(next_point) / 3.0))
			route.add_point(before[i], -heading * incoming, stub_handle)
			route.add_point(centers[crossing], -stub_handle, stub_handle)
			route.add_point(after[i], -stub_handle, heading * outgoing)
			if i == crossings.size() - 1:
				route.add_point(next_point, -route_tail * outgoing)
		route_start = -route.get_closest_offset(origin)
		route_end = route_start + route.get_baked_length()
		stops.clear()
		clearances.clear()
		capacities.clear()
		junction_progress.clear()
		for i in range(crossings.size()):
			var crossing := crossings[i]
			var stop: float
			var clearance: float
			if crossing == circle:
				turn_start = route_end
				turn_heading = headings[i]
				turn = _circle_path(centers[crossing], turn_heading)
				turn_end = turn_start + turn.get_baked_length()
				turn_exit = centers[crossing] + turn_heading * (ROUNDABOUT_EDGE * circle_scale)
				stop = turn_start
				clearance = turn_end
				junction_progress.append((stop + clearance) / 2.0)
			else:
				var progress := route_start + route.get_closest_offset(centers[crossing])
				junction_progress.append(progress)
				stop = progress - halves[i]
				clearance = progress + halves[i]
			var space := CAPACITY if clearances.is_empty() else mini(CAPACITY, floori((stop - clearances.back()) / UNIT))
			stops.append(stop)
			clearances.append(clearance)
			capacities.append(space)
		for i in range(crossings.size() - 1):
			var chord := (centers[crossings[i + 1]] - centers[crossings[i]]).normalized()
			if chord.dot(headings[i]) < 0.9999 or chord.dot(headings[i + 1]) < 0.9999:
				curved_sections.append(Vector2(clearances[i], stops[i + 1]))

	## Curve the incoming approach, joining the straight stop line with a
	## tangent parallel to its swipe direction. Arc length is model distance.
	func bend_approach(lateral: float, rise: float = 0.0) -> void:
		var travel: Vector3 = DIRECTIONS[direction]
		var across := travel.cross(Vector3.UP)
		bend_end = stops.front() - 0.65
		var end := origin + travel * bend_end
		var start := end - travel * 7.2 + across * lateral - Vector3.UP * rise
		bend = Curve3D.new()
		bend.bake_interval = 0.06
		bend.add_point(start, Vector3.ZERO, travel * 2.4)
		bend.add_point(end, -travel * 2.4)
		bend_start = bend_end - bend.get_baked_length()

	func curves_between(start: float, finish: float) -> bool:
		if bend != null and finish > bend_start and start < bend_end:
			return true
		if turn != null and finish > turn_start and start < turn_end:
			return true
		for section in curved_sections:
			if finish > section.x and start < section.y:
				return true
		return false

	func _circle_path(center: Vector3, travel: Vector3) -> Curve3D:
		var curve := Curve3D.new()
		curve.bake_interval = 0.075
		curve.add_point(center - travel * (ROUNDABOUT_EDGE * circle_scale), Vector3.ZERO, travel * 0.40)
		# Every approach joins the same counterclockwise circulatory lane.
		# The same radius and arc tangents are used for every entry.
		var entry := atan2(-travel.z, -travel.x)
		const MERGE_ANGLE := 0.44
		const ARC_SEGMENTS := 4
		var arc_step := (PI - MERGE_ANGLE * 2.0) / ARC_SEGMENTS
		var handle := (ROUNDABOUT_LANE_RADIUS * circle_scale) * 4.0 / 3.0 * tan(arc_step / 4.0)
		for i in range(ARC_SEGMENTS + 1):
			var angle := entry + circulation * (MERGE_ANGLE + arc_step * i)
			var radial := Vector3(cos(angle), 0, sin(angle))
			var tangent := Vector3(-sin(angle), 0, cos(angle)) * circulation
			curve.add_point(center + radial * (ROUNDABOUT_LANE_RADIUS * circle_scale), -tangent * handle, tangent * handle)
		curve.add_point(center + travel * (ROUNDABOUT_EDGE * circle_scale), -travel * 0.40)
		return curve

class LocalGate:
	var crossing: int
	var due: int
	var duration: int
	var state := OPEN
	var started := 0
	var deadline := 0
	var cycle := 0
	var kind := ""
	var lane_filter: Array[int] = []

	func _init(at: int, first_due: int, closed_ticks: int) -> void:
		crossing = at
		due = first_due
		duration = closed_ticks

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
	var stopped_between := false
	var stopped_ticks := 0
	var previous_stops := 0
	var origin_lane := -1
	var transferred_stops := 0
	var role := ""
	var local_service := false
	var hold_until := 0
	var service := 0
	var service_cycle := -1
	var destination := 0
	var stalled := false
	var exit_wait := 0
	var length: float:
		get: return units * UNIT - GAP
	var rear: float:
		get: return front - length
	var max_speed: float:
		get: return CAR_SPEED if units == 1 else VAN_SPEED

class Reservation:
	var lane: int
	var segment: int
	var cars: Array[Vehicle]
	func _init(road: int, portion: int, members: Array[Vehicle]) -> void:
		lane = road
		segment = portion
		cars = members

var level: int
var difficulty: int
var centers: Array[Vector3] = []
var roundabout := -1
var tour: Dictionary = {}
var wave_counts: Array[int] = []
var circle_direction := ROUNDABOUT_CIRCULATION
var circle_scale := 1.0
var shared_crossing := -1
var shared_last_lane := 1
var hook_lane := -1
var conversion_state := OPEN
var gate_kind := 0
var gate_crossings: Array[int] = []
var gate_state := OPEN
var gate_due := 480
var gate_started := 0
var gate_duration := 420
var garage_spawned := 0
const GARAGE_LANE := 1
const MERGE_CROSSING := 1
const MERGE_RECEIVER := 2
const MERGE_RECEIVER_START := -7.0
const FORK_CROSSING := 1
const FORK_THROUGH := 1
const FORK_EXIT := 2
var route_rng := RandomNumberGenerator.new()
var mainline_admissions := 0
var local_gates: Array[LocalGate] = []
var escort_sent := false
var tow_sent := false
var escort_cleared := false
var tow_helped := false
var tow_rescues := 0
var tow_arrived := false
var roads: Array[Road] = []
var lanes: Array[Array] = []
var owners: Array[Reservation] = []
# Additional compatible reservations share the primary crossing lock.
var partners: Array[Array] = []
var crossing_stall: Array[int] = []
var blocked_crossings: Array[bool] = []
var deadlock_ticks := 0
var blocked: Array[int] = []
var warning: Array[Array] = []
var pressure: Array[Array] = []
var exit_held_since: Array[Array] = []
var queue_limit: int
var continuous_flow := false
var phase := Phase.new()
var green_direction: int:
	get: return phase.target
var green_at: int:
	get: return phase.green_at
var signal_mode := 0
var queue_overload := true
var overloaded := false
var spillback := false
var relief_until := 0
var urgent_queues := {}
var short_service_window := false
var partial_relief := false
var due: Array[int] = []
var upcoming: Array[int] = []
var rng := RandomNumberGenerator.new()
var director: ArrivalDirector
var seed_value: int
var tick := 0
var score := 0
var streak := 0
var longest_streak := 0
var quick_trips := 0
var wave_quick := 0
var safe_closures := 0
var streak_points := 0
var _score_tick := -1
var _tick_multiplier := 1
var _tick_broken := false
var wait_points := 0
var nonstop_points := 0
var cleared_wait_ticks := 0
var wait_capped := 0
var cleared := 0
var nonstop := 0
var started := false
var start_delay := START_DELAY
var completed := false
var failed_lane := -1
var failed_segment := -1
var events: Array[Dictionary] = []
# Each accepted gesture is recorded once. Individual crossing grants are events.
var commands: Array[Vector2i] = []
var _next_id := 1

func _init(run_seed: int = 1, board: int = 0, traffic_difficulty: int = ArrivalDirector.Difficulty.NORMAL, keep_flowing: bool = false, fail_on_overload: bool = true, mode := "", leg := 0) -> void:
	seed_value = run_seed
	level = clampi(board, 0, LEVEL_COUNT - 1)
	difficulty = clampi(traffic_difficulty, ArrivalDirector.Difficulty.NORMAL, ArrivalDirector.Difficulty.RUSH_HOUR)
	queue_limit = QUEUE_LIMITS[difficulty]
	if level >= CLASSIC_LEVEL_COUNT and level < MAPLE and difficulty == ArrivalDirector.Difficulty.RUSH_HOUR:
		queue_limit = 720
	continuous_flow = keep_flowing
	queue_overload = fail_on_overload
	if WorldTour.contains(level):
		tour = WorldTour.data(level)
		if mode == "trial" and level == 68:
			# Reverse the eastern connector so both rotaries have two
			# terminal approaches. Keep the ordinary Swindon catalog intact.
			tour = tour.duplicate(true)
			tour.roads[3] = ["S", [2,5,3], false]
			second_circle = 3
		signal_mode = difficulty
		circle_direction = 1.0 if tour.left else -1.0
		circle_scale = 1.45 if tour.feature == "arch" else (1.10 if tour.feature == "stadium" else 1.0)
		# Serving one heading per swipe takes longer than serving both.
		queue_limit = [2250, 1950, 1800][difficulty] if keep_flowing else [2550, 2400, 2250][difficulty]
		# A shared tunnel, crossover or hairpin can hold the feeder through
		# more than one phase. Reserve recovery time at every difficulty.
		if level in [55, 56, 66] or tour.get("plan","") in ["twin","avenue"]:
			queue_limit += 450
		if difficulty > 0:
			# Single releases need a separate swipe for the opposing lane.
			if not keep_flowing:
				queue_limit += 450
			# A merge can require two successive gaps in the same block.
			if level in SHARED_MERGES:
				queue_limit += 1200
			elif level in [26, 38, 60, 64, 66]:
				queue_limit += 900
			# Leave an extra phase to drain conflicting approaches at
			# a rotary, timed closure or a reversible street.
			if difficulty == ArrivalDirector.Difficulty.RUSH_HOUR:
				if tour.circle >= 0 or not tour.gates.is_empty() or tour.has("special"):
					queue_limit += 450
				if not keep_flowing:
					queue_limit += 450
				elif tour.get("plan","") == "quay":
					# Three feeders compete for two through lanes on the waterfront.
					queue_limit += 1200
				elif level == 22:
					# Rio has three turns into one two-way avenue. Both
					# through lanes compete for the middle gap on green.
					queue_limit += 600
		# Paired demand and timed streets can hold another approach beyond
		# one green. Preserve room for the turn or closure to clear.
		short_service_window = level in SHARED_MERGES or tour.circle >= 0 or not tour.gates.is_empty() or level in [31,34,42] or tour.get("plan","") in ["twin","avenue"]
		# Long turns, staggered streets and shared tunnels can strand
		# the second car even with the correct green held continuously.
		partial_relief = difficulty == ArrivalDirector.Difficulty.RUSH_HOUR and keep_flowing \
			and not short_service_window and level not in [31,44,55,56,59,66] and mode not in ["mission","trial"]
		_build_tour_layout()
		city.setup(self,mode,leg)
	else:
		if mode == "trial": city.setup(self,mode,leg)
		_build_layout()
	director = ArrivalDirector.new(run_seed, roads.size(), level, difficulty)
	rng.seed = run_seed
	route_rng.seed = run_seed * 3571 + 701
	owners.resize(centers.size())
	for crossing in centers:
		partners.append([])
	crossing_stall.resize(centers.size())
	crossing_stall.fill(0)
	blocked_crossings.resize(centers.size())
	blocked_crossings.fill(false)
	for lane in range(roads.size()):
		lanes.append([])
		wave_counts.append(0)
		blocked.append(0)
		var timers: Array[int] = []
		timers.resize(roads[lane].crossings.size())
		timers.fill(0)
		warning.append(timers)
		pressure.append(timers.duplicate())
		var holds := timers.duplicate()
		holds.fill(-1)
		exit_held_since.append(holds)
		# Start the first journey early enough to account for the real run-in.
		var travel_ticks := ceili(entry_length(lane) / CAR_SPEED / DT)
		due.append(maxi(1, roundi((90 + lane * 32) / ArrivalDirector.TRAFFIC_RATES[difficulty]) - travel_ticks))
		upcoming.append(1)
		var opening := 3 if lane == 0 else (2 if level > 0 and lane < 3 else 1)
		if multi_lane():
			opening = 1 if level == STATION and lane < 2 else 2
		opening = mini(capacity_for(lane), opening + difficulty)
		if not tour.is_empty() and roads[lane].receiver >= 0 and lane != hook_lane:
			# Leave the first space for the mainline group entering the short block.
			opening = mini(capacity_for(lane), 1 + difficulty)
		if level == GARAGE and lane == GARAGE_LANE:
			opening = 0
			due[lane] = 360
		if not tour.is_empty() and lane in tour.waves:
			opening = 0
			due[lane] = 240 + lane * 150 - difficulty * 45
			match tour.get("pulse", ""):
				"alternating": due[lane] = maxi(1, 360 + (lane - 2) * 660)
				"station": due[lane] = 480
				"coach":
					if lane == 2: upcoming[lane] = 2
				"stadium": due[lane] = 420 + (lane - 2) * 480
		if not lane_enabled(lane) or is_receiver(lane):
			opening = 0
			due[lane] = 999999
		for i in range(opening):
			_admit(lane, 1, true)
			lanes[lane].back().tint = PALETTE[(lane + i) % PALETTE.size()]

func _add_road(direction: int, crossings: Array[int], angles: Array[float] = []) -> void:
	var gate_half := BRIDGE_STOP_HALF if gate_kind == DRAWBRIDGE else RAIL_STOP_HALF
	var circle: int = crossings.back() if is_circle(crossings.back()) else -1
	var road := Road.new(direction, crossings, centers, circle, gate_crossings, gate_half, circle_direction, circle_scale)
	if not angles.is_empty():
		road.shape(centers, circle, gate_crossings, gate_half, angles)
	roads.append(road)

## A slanted street joins its junctions in one straight line. Its nominal
## global direction is preserved even when the intersection is skewed.
func _add_slanted_road(direction: int, crossings: Array[int]) -> void:
	var travel: Vector3 = DIRECTIONS[direction]
	var chord := (centers[crossings.back()] - centers[crossings.front()]).normalized()
	var angle := rad_to_deg(travel.signed_angle_to(chord, Vector3.UP))
	var angles: Array[float] = []
	angles.resize(crossings.size())
	angles.fill(angle)
	_add_road(direction, crossings, angles)

func is_coastal_ring() -> bool:
	return level == 7 and city.mode == "trial"

func custom_network() -> bool:
	return city.mode == "trial" and level in [8,9,10,11]

func _build_trial() -> void:
	match level:
		8:
			# A U route changes axis twice. The two shortcuts cross in the courtyard.
			centers = [Vector3(0,0,7), Vector3(7,0,0), Vector3(0,0,-7), Vector3.ZERO]
			_add_turning_road([EAST,NORTH,WEST], [0,1,2], {0:3.3,1:3.3})
			_add_road(NORTH, [0,3,2])
			_add_road(EAST, [3,1])
		9:
			# Two opposing S curves trade banks at different heights. Only
			# the four ramp ends require reservations. The middle stays open.
			centers = [Vector3(-5,2.6,8), Vector3(5,0,8), Vector3(5,2.6,-8), Vector3(-5,0,-8)]
			_add_turning_road([NORTH,NORTH], [0,2])
			_add_turning_road([SOUTH,SOUTH], [3,1])
			_add_turning_road([EAST,EAST], [0,1])
			_add_turning_road([WEST,WEST], [2,3])
		10:
			# Two spokes end at one rotary. A third route cuts across the
			# outside of the curve, so it competes at both approach signals.
			centers = [Vector3(0,0,8), Vector3(-8,0,0), Vector3.ZERO]
			roundabout = 2
			_add_road(NORTH, [0,2])
			_add_road(EAST, [1,2])
			_add_turning_road([WEST,NORTH], [0,1], {0:3.8})
		11:
			# A shared spine crosses each loop twice. The outer trip needs
			# a much longer lead than the inner one to catch a return green.
			centers = [Vector3(0,0,10), Vector3(0,0,3.7), Vector3(0,0,-3.7), Vector3(0,0,-10)]
			_add_turning_road([EAST,WEST], [0,3], {0:12.5})
			_add_turning_road([EAST,WEST], [1,2], {0:4.3})
			_add_road(NORTH, [0,1,2,3])

func _build_layout() -> void:
	if custom_network():
		_build_trial()
		return
	if is_coastal_ring():
		# Follow the coast clockwise, then climb onto a westbound exit
		# above the inbound lane. The two straight routes share the island.
		centers = [Vector3(-7,0,0), Vector3(0,0,-7), Vector3(7,0,0), Vector3(0,2.6,7), Vector3.ZERO]
		_add_turning_road([NORTH,EAST,SOUTH,WEST], [0,1,2,3], {0:3.2,1:3.2,2:3.2})
		_add_road(EAST, [0,4,2])
		_add_turning_road([SOUTH,SOUTH,SOUTH], [1,4,3])
		return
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
		4:
			centers = [Vector3(0, 0, SPACING / 2), Vector3(0, 0, -SPACING / 2)]
			gate_kind = DRAWBRIDGE
			gate_crossings = [1]
			_add_road(NORTH, [0, 1])
			_add_road(EAST, [0])
		5:
			centers = [Vector3(-SPACING / 2, 0, SPACING / 2), Vector3(-SPACING / 2, 0, -SPACING / 2), Vector3(SPACING / 2, 0, -SPACING / 2), Vector3(SPACING / 2, 0, SPACING / 2)]
			gate_kind = RAILWAY
			gate_crossings = [1, 2]
			gate_duration = 360
			_add_road(NORTH, [0, 1])
			_add_road(EAST, [0, 3])
			_add_road(NORTH, [3, 2])
		6:
			centers = [Vector3(0, 1.0, SPACING / 2), Vector3(0, 1.0, -SPACING / 2)]
			roundabout = 1
			_add_road(NORTH, [0, 1])
			roads.back().bend_approach(1.65, 1.0)
			_add_road(EAST, [0])
			_add_road(WEST, [1])
		7:
			centers = [Vector3(-SPACING / 2, 0, SPACING / 2), Vector3(-SPACING / 2, 0, -SPACING / 2), Vector3(SPACING / 2, 0, -SPACING / 2), Vector3(SPACING / 2, 0, SPACING / 2)]
			_add_road(NORTH, [0, 1])
			roads.back().bend_approach(-1.55)
			_add_road(EAST, [1, 2])
			roads.back().bend_approach(-1.55)
			_add_road(SOUTH, [2, 3])
			roads.back().bend_approach(-1.55)
			_add_road(WEST, [3, 0])
			roads.back().bend_approach(-1.55)
		8:
			# Three skewed crossings of a straight, slanted boulevard.
			centers = [Vector3(-1.8, 0, 7.0), Vector3.ZERO, Vector3(1.8, 0, -7.0)]
			_add_slanted_road(NORTH, [0, 1, 2])
			_add_road(EAST, [0], [9.0])
			_add_road(WEST, [1], [9.0])
			_add_road(EAST, [2], [9.0])
		9:
			# One long curved parkway connects two staggered junctions.
			centers = [Vector3(-2.0, 0, 5.8), Vector3(2.0, 0, -5.8)]
			_add_road(NORTH, [0, 1], [0.0, 0.0])
			_add_road(EAST, [0], [0.0])
			_add_road(EAST, [1], [0.0])
		10:
			# Two long curves climb toward the final rotary. A narrow
			# portrait composition fits all three staggered crossings.
			centers = [Vector3(-3.3, 0, 10.0), Vector3(0.4, 0, 0.2), Vector3(3.5, 0, -10.2)]
			roundabout = 2
			_add_road(NORTH, [0, 1, 2], [0.0, 0.0, 0.0])
			_add_road(EAST, [0], [0.0])
			_add_road(WEST, [1], [0.0])
			_add_road(EAST, [2])

		RETURN_ROAD:
			centers = [Vector3(-4.8, 0, 2.2), Vector3(0, 0, -5.5), Vector3(4.8, 0, 2.2)]
			_add_turning_road([NORTH, EAST, SOUTH], [0, 1, 2])
			_add_road(NORTH, [1])
		SKYWAY:
			centers = [Vector3(-0.3, 3.0, 7.0), Vector3(-0.3, 0, -8.5), Vector3(-5.8, 0, 0)]
			# The lower street crosses the upper lane at z=0 without a stop.
			_add_turning_road([NORTH, NORTH], [0, 1])
			_add_road(EAST, [2])
			_add_road(EAST, [1])
		GARAGE:
			centers = [Vector3(0, 0, 3.8), Vector3(0, 0, -4.2)]
			_add_road(NORTH, [0, 1])
			_add_road(EAST, [0])
			_add_road(WEST, [1])
		HIGHWAY:
			centers = [Vector3(-6.0, 0, 5.0), Vector3.ZERO, Vector3(0, 0, -9.0)]
			_add_road(NORTH, [1])
			roads[0].stops[0] = -2.0
			roads[0].clearances[0] = 2.0
			_add_road(NORTH, [0, 1])
			_build_merge_ramp(roads[1])
			_add_road(NORTH, [2])
			_add_road(EAST, [2])
		TRAM:
			centers = [Vector3(-3.5, 0, 4.0), Vector3(-3.5, 0, -4.0), Vector3(3.5, 0, -4.0), Vector3(3.5, 0, 4.0)]
			_add_road(NORTH, [0, 1])
			_add_road(EAST, [0, 3])
			_add_road(NORTH, [3, 2])
			local_gates = [LocalGate.new(1, 480, 240), LocalGate.new(2, 999999, 240)]
		INCIDENT:
			centers = [Vector3(0, 0, 5.0), Vector3(0, 0, -3.0), Vector3(6.4, 0, 5.0)]
			_add_road(NORTH, [0, 1])
			_add_road(EAST, [0, 2])
			_add_road(NORTH, [2])
			local_gates = [LocalGate.new(1, 540, 360)]
		EXPRESS:
			centers = [Vector3(0, 0, 5.0), Vector3(0, 0, -1.0), Vector3(0, 0, -10.0), Vector3(7.0, 0, -6.8)]
			_add_road(NORTH, [0, 1])
			roads[0].clearances[1] = roads[0].junction_progress[1] + 1.0
			_add_road(NORTH, [2])
			_add_road(EAST, [3])
			_build_exit_ramp(roads[2])
			_add_road(EAST, [0])
			_add_road(SOUTH, [3])
		SPIRAL:
			# Two working intersections on each deck, connected by a rising
			# half-turn ramp. The horizontal streets share X/Z coordinates
			# at different heights and therefore have separate reservations.
			centers = [Vector3(-4.0, 0, 5.8), Vector3(-4.0, 0, -2.5), Vector3(4.0, 3.2, -2.5), Vector3(4.0, 3.2, 5.8)]
			_add_turning_road([NORTH, NORTH, SOUTH, SOUTH], [0, 1, 2, 3], {1: 5.2})
			_add_road(EAST, [0])
			_add_road(WEST, [1])
			_add_road(EAST, [2])
			_add_road(WEST, [3])

		MAPLE:
			centers = [Vector3.ZERO]
			for direction in [NORTH, SOUTH, EAST, WEST]:
				_add_divided_lane(direction, [0])
		STATION:
			centers = [Vector3(-4.6, 0, 0), Vector3(4.6, 0, 0)]
			_add_station_turn(WEST, 3, 2)
			_add_station_turn(EAST, 2, 1)
			_add_divided_lane(EAST, [0, 1])
			_add_divided_lane(WEST, [1, 0])
			_add_road(NORTH, [1])
			roads[4].stops[0] = -WIDE_STOP
			roads[4].clearances[0] = WIDE_STOP

func _tour_direction(code: String) -> int:
	return ["N", "E", "W", "S"].find(code)

func _build_tour_layout() -> void:
	for point in tour.points:
		centers.append(Vector3(float(point[0]), float(point[1]), float(point[2])))
	roundabout = int(tour.circle)
	for gate in tour.gates:
		var closure := LocalGate.new(int(gate[0]), int(gate[1]), int(gate[2]))
		closure.kind = gate[3]
		if tour.feature == "streetcar":
			closure.lane_filter = [0]
		local_gates.append(closure)
	for spec in tour.roads:
		if spec[0] == "H":
			_build_hook_turn()
			continue
		if spec[0] == "T":
			_add_tour_turn(int(spec[1][0]), _tour_direction(spec[1][1]), int(spec[1][2]), int(spec[1][3]))
			continue
		var stops: Array[int] = []
		stops.assign(spec[1])
		var directions: Array[int] = []
		for segment in range(stops.size()):
			directions.append(_tour_direction(str(spec[0])[mini(segment, str(spec[0]).length() - 1)]))
		var shaped := false
		for segment in range(1, stops.size()):
			var delta := centers[stops[segment]] - centers[stops[segment - 1]]
			shaped = shaped or delta.normalized().dot(DIRECTIONS[directions[segment]]) < 0.999 or directions[segment] != directions[segment - 1]
		if spec[2]:
			_add_divided_lane(directions[0], stops)
		elif shaped:
			_add_turning_road(directions, stops)
		else:
			_add_road(directions[0], stops)
	if tour.get("special","") == "narrow":
		shared_crossing = 2
		_build_shared_tunnel()
	elif tour.get("special","") == "diamond":
		_build_diamond_crossovers()
	elif tour.get("special","") == "reverse":
		for lane in range(4):
			roads[lane].origin.x = [-1.48,1.48,0.0,0.0][lane]
	# Enlarge conflicts where a two-lane road meets a single approach.
	for lane in range(lane_count()):
		var road := roads[lane]
		for segment in range(segment_count(lane)):
			var crossing := road.crossings[segment]
			if local_gate(crossing) != null:
				var half := 1.5 if local_gate(crossing).kind != "bridge" else 1.85
				if road.route == null and road.turn == null:
					road.stops[segment] = road.junction_progress[segment] - maxf(half, road.junction_progress[segment] - road.stops[segment])
					road.clearances[segment] = road.junction_progress[segment] + maxf(half, road.clearances[segment] - road.junction_progress[segment])
			if road.route == null and not is_circle(crossing) and roads.any(func(other: Road) -> bool: return other.divided and crossing in other.crossings):
				road.stops[segment] = road.junction_progress[segment] - WIDE_STOP
				road.clearances[segment] = road.junction_progress[segment] + WIDE_STOP
			if segment > 0:
				road.capacities[segment] = mini(CAPACITY, floori((road.stops[segment] - road.clearances[segment - 1]) / UNIT))
	if tour.get("special","") == "reverse":
		for lane in range(4, lane_count()):
			roads[lane].stops[0] = -2.8
			roads[lane].clearances[0] = 2.8
	if hook_lane >= 0:
		roads[hook_lane].capacities[1] = 1
		# Include the outer turning lane in the conflict envelope at A.
		roads[0].stops[0] = -3.10
		roads[1].clearances[1] = roads[1].junction_progress[1] + 3.10
		roads[2].clearances[0] = 2.65

## A separate physical turn ends exactly on the receiver's clearance line.
## Build a curve from authored centerline samples, assigning the conflict
## envelope by its exact progress along the same path.
func _set_tour_curve(road: Road, points: Array[Vector3], limits: Array[Vector2], crossing_points: Array[Vector3]) -> void:
	var curve := Curve3D.new()
	curve.bake_interval = 0.035
	for i in range(points.size()):
		var previous := points[maxi(i-1,0)]
		var following := points[mini(i+1,points.size()-1)]
		var tangent := (following-previous).normalized()
		var scale_value := minf(previous.distance_to(points[i]),following.distance_to(points[i]))*0.24
		curve.add_point(points[i],-tangent*scale_value,tangent*scale_value)
	road.route = curve
	road.route_start = -curve.get_closest_offset(crossing_points[0])
	road.route_end = road.route_start+curve.get_baked_length()
	road.route_head = (points[1]-points[0]).normalized()
	road.route_tail = (points.back()-points[points.size()-2]).normalized()
	road.stops.clear()
	road.clearances.clear()
	road.junction_progress.clear()
	road.capacities.clear()
	for i in range(crossing_points.size()):
		var progress := road.route_start+curve.get_closest_offset(crossing_points[i])
		road.junction_progress.append(progress)
		road.stops.append(progress-limits[i].x)
		road.clearances.append(progress+limits[i].y)
		road.capacities.append(CAPACITY if i==0 else mini(CAPACITY,floori((road.stops[i]-road.clearances[i-1])/UNIT)))
	road.curved_sections = [Vector2(road.route_start,road.route_end)]

func _build_shared_tunnel() -> void:
	for lane in range(2):
		var sign_value := 1.0 if lane==0 else -1.0
		var offset := -0.72*sign_value
		var points: Array[Vector3] = []
		for pair in [[offset,18.0],[offset,9.4],[offset,4.1],[0,2.7],[0,0],[0,-2.7],[offset,-4.1],[offset,-9.4],[offset,-18.0]]:
			points.append(Vector3(pair[0],0,pair[1]*sign_value))
		_set_tour_curve(roads[lane],points,[Vector2(2.1,2.1),Vector2(4.05,4.05),Vector2(2.1,2.1)],[Vector3(offset,0,9.4*sign_value),Vector3.ZERO,Vector3(offset,0,-9.4*sign_value)])

func _build_diamond_crossovers() -> void:
	for lane in range(2):
		var sign_value := 1.0 if lane==0 else -1.0
		var offset := 0.72*sign_value
		var points: Array[Vector3] = []
		for pair in [[offset,18.0],[offset,7.5],[offset,6.6],[0,5.6],[-offset,4.6],[-offset,3.7],[-offset,-3.7],[-offset,-4.6],[0,-5.6],[offset,-6.6],[offset,-7.5],[offset,-18.0]]:
			points.append(Vector3(pair[0],0,pair[1]*sign_value))
		_set_tour_curve(roads[lane],points,[Vector2(2.65,2.65),Vector2(2.65,2.65)],[Vector3(0,0,5.6*sign_value),Vector3(0,0,-5.6*sign_value)])

func _build_hook_turn() -> void:
	_add_road(NORTH,[0,1])
	hook_lane = roads.size()-1
	var road: Road = roads.back()
	road.stop_directions = [NORTH,EAST]
	var points: Array[Vector3] = [Vector3(-2.55,0,10),Vector3(-2.55,0,2.1),Vector3(-2.55,0,0),Vector3(-2.55,0,-2.3),Vector3(-1.9,0,-2.3),Vector3(-0.95,0,-2.05),Vector3(0.1,0,-1.2),Vector3(2.1,0,-0.72)]
	_set_tour_curve(road,points,[Vector2(2.1,1.9),Vector2(0.0,1.0)],[Vector3(-2.55,0,0),Vector3(-1.9,0,-2.3)])
	road.clearances[1] = road.route_end
	road.capacities[1] = 1
	road.receiver = 0
	road.receiver_segment = 1

func _add_tour_turn(crossing: int, direction: int, receiver: int, next: int) -> void:
	_add_road(NORTH, [crossing])
	var road: Road = roads.back()
	var target := roads[receiver]
	var heading: Vector3 = DIRECTIONS[direction]
	var finish: Vector3 = target.origin + heading * target.clearances[next - 1]
	var start: Vector3 = centers[crossing] + Vector3(0, 0, WIDE_STOP)
	var curve := Curve3D.new()
	curve.bake_interval = 0.025
	curve.add_point(start, Vector3.ZERO, Vector3.FORWARD * (start.z - finish.z) * 0.5523)
	curve.add_point(finish, -heading * absf(finish.x - start.x) * 0.5523)
	road.route = curve
	road.route_head = Vector3.FORWARD
	road.route_tail = heading
	road.route_end = curve.get_baked_length()
	road.origin = start
	road.stops[0] = 0.0
	road.clearances[0] = road.route_end
	road.junction_progress[0] = road.route_end * 0.5
	road.curved_sections = [Vector2(0, road.route_end)]
	road.receiver = receiver
	road.receiver_segment = next

func multi_lane() -> bool:
	return level in [MAPLE, STATION] or not tour.is_empty()

func has_nonstop() -> bool:
	return level in [1, 2] or (level >= CLASSIC_LEVEL_COUNT and level != MAPLE)

func _add_divided_lane(direction: int, crossings: Array[int]) -> void:
	_add_road(direction, crossings)
	var road: Road = roads.back()
	var heading: Vector3 = DIRECTIONS[direction]
	road.divided = true
	road.origin += heading.cross(Vector3.UP) * LANE_OFFSET * (-1.0 if not tour.is_empty() and tour.left else 1.0)
	for segment in range(crossings.size()):
		road.stops[segment] = road.junction_progress[segment] - WIDE_STOP
		road.clearances[segment] = road.junction_progress[segment] + WIDE_STOP
		if segment > 0:
			road.capacities[segment] = mini(CAPACITY, floori((road.stops[segment] - road.clearances[segment - 1]) / UNIT))

func _add_station_turn(direction: int, receiver: int, receiver_segment: int) -> void:
	_add_road(NORTH, [0])
	var road: Road = roads.back()
	var side := -1.0 if direction == WEST else 1.0
	var center := centers[0]
	var start := center + Vector3(side * LANE_OFFSET, 0, WIDE_STOP)
	var finish := center + Vector3(side * WIDE_STOP, 0, side * LANE_OFFSET)
	var heading: Vector3 = DIRECTIONS[direction]
	var curve := Curve3D.new()
	curve.bake_interval = 0.025
	curve.add_point(start, Vector3.ZERO, Vector3.FORWARD * (WIDE_STOP - side * LANE_OFFSET) * 0.5523)
	curve.add_point(finish, -heading * (WIDE_STOP - LANE_OFFSET) * 0.5523)
	road.route = curve
	road.route_head = Vector3.FORWARD
	road.route_tail = heading
	road.route_start = 0.0
	road.route_end = curve.get_baked_length()
	road.origin = start
	road.stops[0] = 0.0
	road.clearances[0] = road.route_end
	road.junction_progress[0] = road.route_end * 0.5
	road.curved_sections = [Vector2(0, road.route_end)]
	road.receiver = receiver
	road.receiver_segment = receiver_segment

func reservations_at(crossing: int) -> Array[Reservation]:
	var result: Array[Reservation] = []
	if owners[crossing] != null:
		result.append(owners[crossing])
		result.append_array(partners[crossing])
	return result

func _compatible(crossing: int, lane: int, other: int) -> bool:
	if lane == other:
		return true
	# Only the authored separated movements may share a lock.
	if level == STATION and crossing == 0 and lane in [0, 1] and other in [0, 1]:
		return true
	if not tour.is_empty():
		if crossing == shared_crossing or tour.get("special","") == "diamond":
			return false
		if is_circle(crossing) or not roads[lane].divided or not roads[other].divided:
			return false
	var segment := roads[lane].crossings.find(crossing)
	var other_segment := roads[other].crossings.find(crossing)
	return direction_at(lane, segment) == OPPOSITE[direction_at(other, other_segment)]


func direction_at(lane: int, segment: int) -> int:
	return roads[lane].stop_directions[segment]

func _build_exit_ramp(road: Road) -> void:
	var curve := Curve3D.new()
	curve.bake_interval = 0.06
	curve.add_point(Vector3(0, 0, -2), Vector3.ZERO, Vector3(0, 0, -0.65))
	curve.add_point(Vector3(0, 0, -3.9), Vector3(0, 0, 0.65), Vector3(0, 0, -1.6))
	curve.add_point(Vector3(2.8, 0, -6.8), Vector3(-1.6, 0, 0), Vector3(1.4, 0, 0))
	curve.add_point(road.origin, Vector3(-1.4, 0, 0), Vector3(1.4, 0, 0))
	curve.add_point(road.origin + Vector3(6.7, 0, 0), Vector3(-2.2, 0, 0))
	road.route = curve
	road.route_start = -curve.get_closest_offset(road.origin)
	road.route_end = road.route_start + curve.get_baked_length()
	road.route_head = Vector3.FORWARD
	road.route_tail = Vector3.RIGHT
	road.curved_sections = [Vector2(road.route_start, -CROSS_HALF)]

func is_receiver(lane: int) -> bool:
	return (level == HIGHWAY and lane == MERGE_RECEIVER) or (level == EXPRESS and lane in [FORK_THROUGH, FORK_EXIT])

func receiver_start(lane: int) -> float:
	if level == HIGHWAY:
		return MERGE_RECEIVER_START
	return -8.0 if lane == FORK_THROUGH else roads[lane].route_start

func is_feeder(lane: int) -> bool:
	return (level == HIGHWAY and lane in [0, 1]) or (level == EXPRESS and lane == 0) or roads[lane].receiver >= 0

func automatic_crossing(crossing: int) -> bool:
	return (level == HIGHWAY and crossing == MERGE_CROSSING) or (level == EXPRESS and crossing == FORK_CROSSING)

func _build_merge_ramp(road: Road) -> void:
	# The ramp turns into the common northbound lane inside the exclusive
	# merge reservation. Its terminal rear-clearance point is the mainline's.
	road.stop_directions = [NORTH, EAST]
	var curve := Curve3D.new()
	curve.bake_interval = 0.06
	curve.add_point(Vector3(-6, 0, 13), Vector3.ZERO, Vector3(0, 0, -2))
	curve.add_point(road.origin, Vector3(0, 0, 1.8), Vector3(0, 0, -1.8))
	curve.add_point(Vector3(-2, 0, 0), Vector3(-2.0, 0, 0), Vector3(1.105, 0, 0))
	curve.add_point(Vector3(0, 0, -2), Vector3(0, 0, 1.105), Vector3.ZERO)
	road.route = curve
	road.route_head = Vector3.FORWARD
	road.route_tail = Vector3.FORWARD
	road.route_start = -curve.get_closest_offset(road.origin)
	road.route_end = road.route_start + curve.get_baked_length()
	road.stops = [-CROSS_HALF, road.route_start + curve.get_closest_offset(Vector3(-2, 0, 0))]
	road.clearances = [CROSS_HALF, road.route_end]
	road.junction_progress = [0.0, (road.stops[1] + road.clearances[1]) / 2.0]
	road.capacities = [CAPACITY, mini(CAPACITY, floori((road.stops[1] - CROSS_HALF) / (UNIT + 0.16)))]
	road.curved_sections = [Vector2(CROSS_HALF, road.route_end)]

func _add_turning_road(directions: Array[int], crossings: Array[int], link_handles: Dictionary = {}) -> void:
	_add_road(directions[0], crossings)
	var road: Road = roads.back()
	road.stop_directions = directions
	var angles: Array[float] = []
	angles.resize(crossings.size())
	angles.fill(0.0)
	var circle: int = crossings.back() if is_circle(crossings.back()) else -1
	road.shape(centers, circle, gate_crossings, RAIL_STOP_HALF, angles, link_handles)

func lane_count() -> int:
	return roads.size()

func crossing_count() -> int:
	return centers.size()

func goal() -> int:
	if city.mode in ["mission","survival","trial","preview"]: return 0
	if city.mode == "endless": return 24 + mini(16,city.leg*2)
	return roundi(GOALS[level] * ArrivalDirector.TRAFFIC_RATES[difficulty])

func stop_for(lane: int, segment: int = 0) -> float:
	return roads[lane].stops[segment]

func capacity_for(lane: int, segment: int = 0) -> int:
	return roads[lane].capacities[segment]

func clearance_for(lane: int, segment: int) -> float:
	return roads[lane].clearances[segment]

func entrance_boundary(lane: int) -> float:
	return stop_for(lane) - capacity_for(lane) * UNIT

func entry_for(lane: int) -> float:
	if level == GARAGE and lane == GARAGE_LANE:
		return -10.2
	return entrance_boundary(lane) - entry_length(lane)

func entry_length(lane: int) -> float:
	if is_coastal_ring(): return 25.0
	if custom_network(): return 28.0
	if tour.is_empty():
		return ENTRY_LENGTHS[level][lane]
	# The extended spans shift the opposite waterfront feeder into
	# the bottom corner. Leave room for a whole van beyond that crop.
	if level in [36,75,86] and lane==2:
		return 32.0
	# The fourth block shifts the camera toward the outermost quay
	# feeder. Extend both the physical journey and its asphalt beyond
	# the tallest portrait crop, including a full van and its shadow.
	if tour.get("plan","") == "quay" and roads[lane].receiver >= 0:
		if roads[lane].origin.x < -12.0: return 37.0
		if roads[lane].origin.x < -8.5: return 28.0
	# The outer turn on a left-driving divided waterfront is closest
	# to the portrait camera. Start the whole vehicle past the crop.
	if tour.left and roads[lane].receiver >= 0 and roads[lane].origin.x < -7.0:
		return 26.0
	return 24.0

func exit_for(lane: int) -> float:
	return roads[lane].clearances.back() + (23.0 if multi_lane() or is_coastal_ring() or custom_network() else 3.2)

func linear_world(lane: int, progress: float) -> Vector3:
	var road := roads[lane]
	if road.route != null:
		if progress < road.route_start:
			return road.route.get_point_position(0) + road.route_head * (progress - road.route_start)
		if progress <= road.route_end:
			return road.route.sample_baked(progress - road.route_start, true)
		return road.route.get_point_position(road.route.point_count - 1) + road.route_tail * (progress - road.route_end)
	if road.bend != null and progress <= road.bend_end:
		if progress < road.bend_start:
			return road.bend.get_point_position(0) + DIRECTIONS[road.direction] * (progress - road.bend_start)
		return road.bend.sample_baked(progress - road.bend_start, true)
	return road.origin + DIRECTIONS[road.direction] * progress

func world(lane: int, progress: float) -> Vector3:
	var road := roads[lane]
	if road.turn == null or progress < road.turn_start:
		return linear_world(lane, progress)
	if progress <= road.turn_end:
		return road.turn.sample_baked(progress - road.turn_start, true)
	return road.turn_exit + road.turn_heading * (progress - road.turn_end)

func heading_at(lane: int, progress: float) -> Vector3:
	var road := roads[lane]
	if road.route == null and road.bend == null and (road.turn == null or progress < road.turn_start - 0.1 or progress > road.turn_end + 0.1):
		return DIRECTIONS[road.direction]
	return (world(lane, progress + 0.06) - world(lane, progress - 0.06)).normalized()

## Four corners of the intersection's overlapping road strips. Angled
## streets form a parallelogram, so visual blockage markers match the road.
func crossing_corners(crossing: int, half_width: float) -> PackedVector3Array:
	var normals: Array[Vector2] = []
	for lane in range(lane_count()):
		var segment := roads[lane].crossings.find(crossing)
		if segment >= 0:
			var heading := heading_at(lane, roads[lane].junction_progress[segment])
			var normal := heading.cross(Vector3.UP).normalized()
			normals.append(Vector2(normal.x, normal.z))
	if normals.size() < 2 or multi_lane():
		normals = [Vector2.RIGHT, Vector2.DOWN]
	var a := normals[0]
	var b := normals[1]
	var determinant := a.cross(b)
	var corners := PackedVector3Array()
	for sign_pair in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var width := half_width * (LANE_OFFSET + LANE_HALF) if multi_lane() else half_width
		var offset: Vector2 = Vector2(sign_pair.x * b.y - sign_pair.y * a.y, a.x * sign_pair.y - b.x * sign_pair.x) * width / determinant
		corners.append(centers[crossing] + Vector3(offset.x, 0, offset.y))
	return corners

func following_gap(car: Vehicle) -> float:
	if not tour.is_empty() and roads[car.lane].route != null:
		return 0.54
	return ROUNDABOUT_GAP if roads[car.lane].curves_between(car.rear, car.front) else GAP

func segment_count(lane: int) -> int:
	return roads[lane].crossings.size()

func occupancy(lane: int, segment: int = 0) -> int:
	var used := 0
	for car: Vehicle in lanes[lane]:
		# In-flight vehicles reserve their next queue before entering it.
		if car.segment == segment or (car.granted and car.segment + 1 == segment):
			used += car.units
	if level == STATION or not tour.is_empty():
		for source in (range(2) if tour.is_empty() else range(lane_count())):
			if roads[source].receiver == lane and roads[source].receiver_segment == segment:
				for car: Vehicle in lanes[source]:
					if car.granted and (tour.is_empty() or car.segment == roads[source].crossings.size()-1):
						used += car.units
	return used

func _admit(lane: int, units: int, packed: bool = false) -> bool:
	if occupancy(lane) + units > capacity_for(lane):
		return false
	var length := units * UNIT - GAP
	var boundary := entrance_boundary(lane)
	var front := stop_for(lane) if packed else boundary + length
	if not lanes[lane].is_empty():
		var tail: Vehicle = lanes[lane].back()
		front = minf(front, tail.rear - GAP)
	if front - length < boundary - 0.001:
		return false
	_add_vehicle(lane, units, front)
	return true

func _add_vehicle(lane: int, units: int, front: float) -> Vehicle:
	var car := Vehicle.new()
	car.id = _next_id
	car.lane = lane
	car.origin_lane = lane
	car.units = units
	car.tint = PALETTE[rng.randi_range(0, PALETTE.size() - 1)]
	if level == EXPRESS and lane == 0:
		car.destination = FORK_EXIT if route_rng.randf() < 0.55 else FORK_THROUGH
	car.front = front
	car.previous = front
	lanes[lane].append(car)
	_next_id += 1
	return car

func _spawn_incoming(lane: int, units: int) -> bool:
	if not lane_enabled(lane) or is_receiver(lane):
		return false
	var front := entry_for(lane)
	if not lanes[lane].is_empty():
		var tail: Vehicle = lanes[lane].back()
		if front > tail.rear - GAP:
			return false
	var car := _add_vehicle(lane, units, front)
	car.segment = INCOMING_SEGMENT
	if not tour.is_empty(): city.assign(self,car)
	car.speed = car.max_speed
	if level == INCIDENT and lane == 1:
		if not escort_sent:
			car.service = 1
			car.tint = Color("#82aee6")
			escort_sent = true
		elif not tow_sent and (local_gates[0].state != OPEN or tick >= local_gates[0].due - 240):
			car.service = 2
			car.service_cycle = local_gates[0].cycle
			car.tint = Color("#efb94e")
			car.units = 2
			car.speed = car.max_speed
			tow_sent = true
	return true

func road_at(crossing: int, direction: int) -> int:
	for lane in range(roads.size()):
		var segment := roads[lane].crossings.find(crossing)
		if segment >= 0 and direction_at(lane, segment) == direction:
			return lane
	return -1

func local_gate(crossing: int) -> LocalGate:
	for closure in local_gates:
		if closure.crossing == crossing:
			return closure
	return null

func gate_blocked(crossing: int, lane: int = -1) -> bool:
	var closure := local_gate(crossing)
	if closure != null and (closure.kind == "convert" or (lane >= 0 and not closure.lane_filter.is_empty() and lane not in closure.lane_filter)):
		return false
	return closure.state != OPEN if closure != null else gate_state != OPEN and crossing in gate_crossings

func _gate_clear(closure: LocalGate) -> bool:
	if closure.lane_filter.is_empty():
		return owners[closure.crossing] == null
	for reservation in reservations_at(closure.crossing):
		if reservation.lane in closure.lane_filter:
			return false
	return true

func _advance_local_gates() -> void:
	for closure in local_gates:
		if closure.kind == "convert":
			_advance_conversion(closure)
			continue
		if closure.state == OPEN and tick >= closure.due:
			closure.state = DRAINING
			closure.started = tick
			events.append({"kind": "gate_warning", "crossing": closure.crossing})
		elif closure.state == DRAINING and tick - closure.started >= GATE_WARNING_TICKS and _gate_clear(closure):
			var safe := true
			for lane in range(lane_count()):
				var segment := roads[lane].crossings.find(closure.crossing)
				if segment >= 0 and gate_blocked(closure.crossing, lane) and queue_pressure(lane, segment) >= CRITICAL_FRACTION:
					safe = false
			safe_closures += int(safe)
			closure.state = CLOSED
			closure.started = tick
			closure.deadline = tick + closure.duration
			if level == INCIDENT and tow_arrived:
				closure.deadline = tick + 120
				tow_helped = true
				tow_rescues += 1
				events.append({"kind": "tow", "crossing": closure.crossing})
			events.append({"kind": "gate_closed", "crossing": closure.crossing})
			if level == TRAM and closure == local_gates[0]:
				local_gates[1].due = tick + 180
		elif closure.state == CLOSED and tick >= closure.deadline:
			closure.state = OPEN
			closure.due = tick + 660 if level == INCIDENT else 999999
			closure.cycle += 1
			if level == INCIDENT:
				tow_sent = false
				tow_arrived = false
				tow_helped = false
			events.append({"kind": "gate_open", "crossing": closure.crossing})
			if level == TRAM and closure == local_gates[1]:
				local_gates[0].due = tick + 660
			if not tour.is_empty():
				if closure.kind == "bridge" and local_gates.size() == 2:
					var next := (local_gates.find(closure) + 1) % local_gates.size()
					local_gates[next].due = tick + (180 if next == 1 else 660)
				else:
					closure.due = tick + 660 - city.tier*55

func lane_enabled(lane: int) -> bool:
	if not tour.has("conversion"):
		return true
	var change: Dictionary = tour.conversion
	if lane in change.open:
		return conversion_state == CLOSED
	if lane in change.retire:
		return conversion_state != CLOSED
	return true

func _advance_conversion(closure: LocalGate) -> void:
	var change: Dictionary = tour.conversion
	if conversion_state == OPEN and tick >= closure.due:
		conversion_state = DRAINING
		closure.state = DRAINING
		closure.started = tick
		for lane in change.retire:
			blocked[lane] = 0
		events.append({"kind":"gate_warning","crossing":closure.crossing})
	elif conversion_state == DRAINING:
		for lane in change.retire:
			if not lanes[lane].is_empty():
				return
		conversion_state = CLOSED
		closure.state = CLOSED
		closure.started = tick
		closure.deadline = 999999999
		for lane in change.open:
			due[lane] = tick + 1
		for lane in change.alternate:
			due[lane] = mini(due[lane],tick+1)
		events.append({"kind":"gate_closed","crossing":closure.crossing})

func closure_remaining(crossing: int) -> int:
	var closure := local_gate(crossing)
	if closure != null:
		if closure.state == CLOSED:
			return maxi(0, closure.deadline - tick)
		return closure.duration + maxi(0, GATE_WARNING_TICKS - tick + closure.started)
	if gate_state == CLOSED:
		return maxi(0, gate_duration - tick + gate_started)
	return gate_duration + maxi(0, GATE_WARNING_TICKS - tick + gate_started)

func gate_progress() -> float:
	return clampf(float(tick - gate_started) / gate_duration, 0.0, 1.0) if gate_state == CLOSED else 0.0

func _advance_gate() -> void:
	if gate_kind == 0:
		return
	if gate_state == OPEN and tick >= gate_due:
		gate_state = DRAINING
		gate_started = tick
		events.append({"kind": "gate_warning", "crossing": gate_crossings[0]})
	elif gate_state == DRAINING and tick - gate_started >= GATE_WARNING_TICKS:
		for crossing in gate_crossings:
			if owners[crossing] != null:
				return
		gate_state = CLOSED
		gate_started = tick
		events.append({"kind": "gate_closed", "crossing": gate_crossings[0]})
	elif gate_state == CLOSED and tick - gate_started >= gate_duration:
		gate_state = OPEN
		gate_due = tick + 660
		events.append({"kind": "gate_open", "crossing": gate_crossings[0]})

static func same_phase(first: int, second: int) -> bool:
	return first >= 0 and first < DIRECTIONS.size() and second >= 0 and second < DIRECTIONS.size() and (first == second or OPPOSITE[first] == second)

static func phase_name(direction: int) -> String:
	return "up/down" if direction in [NORTH, SOUTH] else "left/right"

func changing_phase() -> bool:
	return tick < green_at

func is_green(direction: int) -> bool:
	return continuous_flow and same_phase(phase.current(tick), direction)

## A Continuous Flow command serves both directions along one axis. Each
## Pilot streets admit compatible lane groups under one crossing lock.
func swipe_candidates(crossing: int, direction: int, follow_green: bool = false) -> Array[Vehicle]:
	if multi_lane():
		var combined: Array[Vehicle] = []
		for plan in swipe_groups(crossing, direction, follow_green):
			combined.append_array(plan.cars)
		return combined
	var group := candidates(crossing, direction, follow_green)
	if group.is_empty() and continuous_flow and direction >= 0 and direction < DIRECTIONS.size():
		group = candidates(crossing, OPPOSITE[direction], follow_green)
	return group

func candidates(crossing: int, direction: int, follow_green: bool = false) -> Array[Vehicle]:
	var result: Array[Vehicle] = []
	if multi_lane():
		for lane in range(lane_count()):
			var segment := roads[lane].crossings.find(crossing)
			if segment >= 0 and direction_at(lane, segment) == direction:
				result.append_array(_lane_candidates(crossing, lane, follow_green))
		return result
	if crossing < 0 or crossing >= crossing_count() or gate_blocked(crossing) or automatic_crossing(crossing):
		return result
	var owner := owners[crossing]
	if owner != null and (not follow_green or blocked_crossings[crossing]):
		return result
	var lane := road_at(crossing, direction)
	if lane < 0 or (owner != null and owner.lane != lane):
		return result
	var segment := roads[lane].crossings.find(crossing)
	# A release commits the entire waiting group. When the next block has
	# insufficient room, safe following can stop that group in the junction.
	for car: Vehicle in lanes[lane]:
		if car.segment == segment and not car.granted:
			# Only commit close followers to an existing stream. A light
			# change must still stop traffic farther up the road.
			if owner != null and car.front < stop_for(lane, segment) - UNIT:
				break
			result.append(car)
	return result

## A snapshot of independent legal groups. Legacy levels keep their original
## single reservation. Pilot streets permit only explicitly compatible pairs.
func swipe_groups(crossing: int, direction: int, follow_green: bool = false) -> Array[Reservation]:
	var groups: Array[Reservation] = []
	if not multi_lane():
		var group := swipe_candidates(crossing, direction, follow_green)
		if not group.is_empty():
			var lane: int = group.front().lane
			groups.append(Reservation.new(lane, roads[lane].crossings.find(crossing), group))
		return groups
	var order := range(lane_count())
	if crossing == shared_crossing and shared_last_lane == 0:
		order = [1,0,2,3]
	for lane in order:
		var segment := roads[lane].crossings.find(crossing)
		if segment < 0:
			continue
		if groups.any(func(plan: Reservation) -> bool: return not _compatible(crossing, lane, plan.lane)):
			continue
		var heading := direction_at(lane, segment)
		if heading != direction and not (continuous_flow and same_phase(direction, heading)):
			continue
		var members := _lane_candidates(crossing, lane, follow_green)
		if not members.is_empty():
			groups.append(Reservation.new(lane, segment, members))
	return groups

func _lane_candidates(crossing: int, lane: int, follow_green: bool) -> Array[Vehicle]:
	var result: Array[Vehicle] = []
	if not lane_enabled(lane) or gate_blocked(crossing,lane) or blocked_crossings[crossing]:
		return result
	var segment := roads[lane].crossings.find(crossing)
	if hook_lane >= 0 and crossing in [0,1]:
		var other_crossing := 1 if crossing == 0 else 0
		if owners[other_crossing] != null:
			return result
		# On the receiving green the staged turn takes the first safe gap.
		# A held green cannot continuously renew through reservations
		# ahead of a car waiting in the hook pocket.
		if crossing == 0 and (direction_at(lane,segment) == EAST or (continuous_flow and direction_at(lane,segment) == WEST)):
			for car: Vehicle in lanes[hook_lane]:
				if car.segment == 1 and not car.granted and car.units <= _exit_units(hook_lane,1):
					return result
	if crossing == shared_crossing and continuous_flow:
		var opposite_lane := 1-lane
		var opposite_segment := roads[opposite_lane].crossings.find(crossing)
		if owners[crossing] != null and owners[crossing].lane == lane and occupancy(opposite_lane,opposite_segment)>0:
			# Finish the admitted batch before allowing the other end in.
			return result
	for owner in reservations_at(crossing):
		if not _compatible(crossing, lane, owner.lane) or (owner.lane == lane and not follow_green):
			return result
	var units := 0
	# During district congestion a through driver can commit before the
	# next block drains. Transfers and special junctions still need a gap.
	var through := spillback and roads[lane].receiver < 0 and not tour.has("special")
	# On linked parallel streets, opposing queues can trap both
	# connectors while another intersection stays empty. Require
	# downstream space on Rotterdam, Lagos and Harderwijk.
	if level in [34, 60, 63] or tour.get("plan","") == "twin":
		through = false
	# Keep a gap for turning traffic on the shared mainline.
	if difficulty == ArrivalDirector.Difficulty.RUSH_HOUR and level in SHARED_MERGES:
		through = false
	var room := CAPACITY if through else _exit_units(lane, segment)
	if spillback and is_circle(crossing):
		# Reserve the pocket beyond this exit before adding more traffic
		# to the ring. Include followers already granted on a held green.
		room = ROTARY_OUTLET_UNITS
		var boundary := outlet_for(lane)
		for ahead: Vehicle in lanes[lane]:
			if (ahead.segment == segment and ahead.granted) or (ahead.scored and ahead.front <= boundary):
				room -= ahead.units
	if crossing == shared_crossing:
		room = mini(room,3)
	for car: Vehicle in lanes[lane]:
		if car.segment != segment or car.granted:
			continue
		if city.holds(car,tick): break
		# Admit a waiting convoy together when the tunnel changes ends.
		# The lead must still be close and the whole group must fit beyond it.
		var convoy := crossing == shared_crossing and not result.is_empty()
		if continuous_flow and not convoy and car.front < stop_for(lane, segment) - UNIT:
			break
		if units + car.units > room:
			break
		result.append(car)
		units += car.units
	return result

# Shared exits reserve storage before crossing. The receiving lane owns one
# physical queue, including cars entering via a turn.
func _exit_units(lane: int, segment: int) -> int:
	if level != STATION and tour.is_empty():
		return CAPACITY
	var road := roads[lane]
	var transfer := road.receiver >= 0 and (tour.is_empty() or segment == road.crossings.size() - 1)
	var receiver := road.receiver if transfer else lane
	var next := road.receiver_segment if transfer else segment + 1
	var finish := clearance_for(receiver, next - 1)
	var room := CAPACITY
	if next < segment_count(receiver):
		room = capacity_for(receiver, next) - occupancy(receiver, next)
	# For a turning feeder, also require room on the actual continuous
	# receiver. Ignore cars waiting upstream of the same intersection.
	if transfer:
		var tail := INF
		for car: Vehicle in lanes[receiver]:
			if car.segment >= next:
				tail = minf(tail, car.rear)
		if next < segment_count(receiver):
			tail = minf(tail, stop_for(receiver, next))
		if tail < INF:
			var reserved := 0
			for car: Vehicle in lanes[lane]:
				if car.granted:
					reserved += car.units
			room = mini(room, floori((tail - finish) / UNIT) - reserved)
	return maxi(0, room)

func held_exit_direction(lane: int, segment: int) -> int:
	if level != STATION and tour.is_empty():
		return -1
	var road := roads[lane]
	var transfer := road.receiver >= 0 and (tour.is_empty() or segment == road.crossings.size() - 1)
	var receiver := road.receiver if transfer else lane
	var next := road.receiver_segment if transfer else segment + 1
	if next >= segment_count(receiver):
		return -1
	for car: Vehicle in lanes[lane]:
		if car.segment == segment and not car.granted and car.units > _exit_units(lane, segment):
			return direction_at(receiver, next)
		if car.segment == segment and not car.granted:
			break
	return -1


## Estimate excess traffic if this group is sent while its next block is busy.
## A downstream release in the same direction drains its exit automatically.
func spill_risk(group: Array[Vehicle]) -> int:
	if group.is_empty() or multi_lane():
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
	if downstream == null and (direction_at(lead.lane, next) == direction_at(lead.lane, lead.segment) or (continuous_flow and same_phase(direction_at(lead.lane, next), direction_at(lead.lane, lead.segment)))):
		for car in candidates(downstream_crossing, direction_at(lead.lane, next)):
			projected -= car.units
	elif downstream != null and downstream.lane == lead.lane:
		for car in downstream.cars:
			if car.segment == next:
				projected -= car.units
	return maxi(0, projected - capacity_for(lead.lane, next))

func blocked_count() -> int:
	return blocked_crossings.count(true)

func relief_direction() -> int:
	if multi_lane():
		for lane in range(lane_count()):
			for segment in range(segment_count(lane)):
				var relief := held_exit_direction(lane, segment)
				if relief >= 0 and available(relief):
					return relief
	for crossing in range(crossing_count()):
		if not blocked_crossings[crossing]:
			continue
		var owner: Reservation = owners[crossing]
		if owner == null or owner.segment + 1 >= segment_count(owner.lane):
			continue
		var next := roads[owner.lane].crossings[owner.segment + 1]
		var direction := direction_at(owner.lane, owner.segment + 1)
		if automatic_crossing(next):
			if level == EXPRESS:
				var car := _transfer_waiting(owner.lane, next)
				if car != null:
					return direction_at(car.destination, 0)
			return NORTH
		if not candidates(next, direction).is_empty():
			return direction
	return -1

func available(direction: int) -> bool:
	if completed or failed_lane >= 0:
		return false
	for crossing in range(crossing_count()):
		if not swipe_candidates(crossing, direction).is_empty():
			return true
	return false

func swipe(direction: int) -> int:
	if direction < 0 or direction >= DIRECTIONS.size() or completed or failed_lane >= 0:
		return 0
	if continuous_flow:
		if not roads.any(func(road: Road) -> bool: return road.stop_directions.has(direction) or road.stop_directions.has(OPPOSITE[direction])):
			return 0
		if not phase.select(direction, tick, signal_mode):
			commands.append(Vector2i(tick, direction))
			return 0
	var count := 0 if changing_phase() else _grant_groups(direction, false)
	if count > 0 or continuous_flow:
		started = true
		commands.append(Vector2i(tick, direction))
	return count

func _grant_groups(direction: int, automatic: bool) -> int:
	if multi_lane():
		return _grant_compatible(direction, automatic)
	# Snapshot all legal groups before changing any reservations. A car can
	# cross at most one stop per grant, including on linked roads.
	var plans: Array[Reservation] = []
	var crossings: Array[int] = []
	for crossing in range(crossing_count()):
		var members := swipe_candidates(crossing, direction, automatic)
		if not members.is_empty():
			var lane: int = members.front().lane
			var segment := roads[lane].crossings.find(crossing)
			# Let approaching traffic keep rolling through the green light,
			# without reserving the junction for cars still far away.
			if continuous_flow and members.front().front < stop_for(lane, segment) - UNIT:
				continue
			plans.append(Reservation.new(lane, segment, members))
			crossings.append(crossing)
	if plans.is_empty():
		return 0
	for i in range(plans.size()):
		var plan := plans[i]
		var saved_queue := queue_pressure(plan.lane, plan.segment) >= CRITICAL_FRACTION
		_release_pressure(plan)
		for car in plan.cars:
			car.granted = true
		var owner := owners[crossings[i]]
		if owner == null:
			owners[crossings[i]] = plan
		else:
			owner.cars.append_array(plan.cars)
		events.append({"kind": "release", "phase": phase.switches, "tick": tick, "requested": phase.requested_at, "crossing": crossings[i], "lane": plan.lane, "direction": direction_at(plan.lane, plan.segment), "cars": plan.cars.size(), "automatic": automatic, "following": owner != null, "saved_queue": saved_queue, "segment": plan.segment})
	return plans.size()

func _grant_compatible(direction: int, automatic: bool) -> int:
	var plans: Array[Reservation] = []
	for crossing in range(crossing_count()):
		plans.append_array(swipe_groups(crossing, direction, automatic))
	var touched: Array[int] = []
	for plan in plans:
		var crossing := roads[plan.lane].crossings[plan.segment]
		if not tour.is_empty():
			plan.cars = _lane_candidates(crossing, plan.lane, automatic)
			if plan.cars.is_empty():
				continue
		var amount := queue_pressure(plan.lane, plan.segment)
		var saved := amount >= CRITICAL_FRACTION
		# Only a real release of a congested approach speeds up
		# partial drainage. Repeating an empty swipe earns nothing.
		if spillback and difficulty > 0 and amount >= SPILL_FRACTION:
			relief_until = tick + 90
		_release_pressure(plan)
		for car in plan.cars:
			car.granted = true
		var existing: Reservation = null
		for owner in reservations_at(crossing):
			if owner.lane == plan.lane:
				existing = owner
				break
		if existing != null:
			existing.cars.append_array(plan.cars)
		elif owners[crossing] == null:
			owners[crossing] = plan
		else:
			partners[crossing].append(plan)
		if crossing == shared_crossing:
			shared_last_lane = plan.lane
		if crossing not in touched:
			touched.append(crossing)
		events.append({"kind": "release", "phase": phase.switches, "tick": tick, "requested": phase.requested_at, "crossing": crossing, "lane": plan.lane, "segment": plan.segment, "direction": direction_at(plan.lane, plan.segment), "cars": plan.cars.size(), "automatic": automatic, "following": existing != null, "saved_queue": saved})
	return touched.size()


func _transfer_waiting(lane: int, crossing: int) -> Vehicle:
	var segment := roads[lane].crossings.find(crossing)
	for car: Vehicle in lanes[lane]:
		if car.segment == segment and not car.granted and car.front >= stop_for(lane, segment) - UNIT:
			return car
	return null

func _grant_merge() -> void:
	if level != HIGHWAY or owners[MERGE_CROSSING] != null:
		return
	var main := _transfer_waiting(0, MERGE_CROSSING)
	var ramp := _transfer_waiting(1, MERGE_CROSSING)
	if city.mode == "trial":
		# Both toll booths can process a payment in parallel. Cars still
		# need an exclusive merge reservation and space in the receiver.
		for lane in 2:
			var waiting := main if lane == 0 else ramp
			if waiting == null: continue
			if city.toll_ready[lane] == 0:
				city.toll_ready[lane] = tick + (28 if waiting.units == 1 else 48)
			if tick < city.toll_ready[lane]:
				if lane == 0: main = null
				else: ramp = null
	var car: Vehicle = ramp if ramp != null and (main == null or mainline_admissions >= 2) else main
	if car == null:
		return
	if not _receiver_has_space(MERGE_RECEIVER, car):
		return
	if city.mode == "trial": city.toll_ready[car.lane] = 0
	mainline_admissions = mainline_admissions + 1 if car.lane == 0 else 0
	_reserve_transfer(car, MERGE_CROSSING)

func _receiver_has_space(lane: int, car: Vehicle) -> bool:
	if occupancy(lane) + car.units > capacity_for(lane):
		return false
	if lanes[lane].is_empty():
		return true
	var tail: Vehicle = lanes[lane].back()
	return tail.rear >= receiver_start(lane) + car.length + ROUNDABOUT_GAP + 0.1

func _grant_fork() -> void:
	if level != EXPRESS or owners[FORK_CROSSING] != null:
		return
	var car := _transfer_waiting(0, FORK_CROSSING)
	if car == null or not _receiver_has_space(car.destination, car):
		return
	# Both exits share their first few metres. Wait until the previous
	# departure's rear has cleared the divergence, regardless of its lane.
	for lane in [FORK_THROUGH, FORK_EXIT]:
		if not lanes[lane].is_empty():
			var tail: Vehicle = lanes[lane].back()
			if tail.rear < receiver_start(lane) + 4.2:
				return
	_reserve_transfer(car, FORK_CROSSING)

func _reserve_transfer(car: Vehicle, crossing: int) -> void:
	var lane := car.lane
	var segment := car.segment
	var saved := queue_pressure(lane, segment) >= CRITICAL_FRACTION
	car.granted = true
	pressure[lane][segment] = 0
	owners[crossing] = Reservation.new(lane, segment, [car])
	events.append({"kind": "release", "phase": phase.switches, "tick": tick, "requested": phase.requested_at, "crossing": crossing, "lane": lane, "direction": direction_at(lane, segment), "cars": 1, "automatic": true, "following": false, "saved_queue": saved, "segment": segment})

func outlet_for(lane: int) -> float:
	var road := roads[lane]
	# Leave room for a van or two cars and the wider curved following gap.
	var space := ROTARY_OUTLET_UNITS * UNIT + ROUNDABOUT_GAP if road.turn != null else UNIT
	return road.clearances.back() + space

func _limit(car: Vehicle) -> float:
	var next := car.segment + int(car.granted)
	if next < segment_count(car.lane):
		return stop_for(car.lane, next)
	# A queue beyond a rotary must drain promptly while any junction is
	# open, since a single follower can otherwise pin the entire ring.
	if spillback and roads[car.lane].receiver < 0:
		var boundary := outlet_for(car.lane)
		var wait := ROTARY_OUTLET_TICKS if roads[car.lane].turn != null else OUTLET_TICKS
		if car.front <= boundary and car.exit_wait < wait:
			return boundary
	return exit_for(car.lane) + car.length + 1.0

func _move() -> void:
	for lane in range(lane_count()):
		var leader: Vehicle = null
		var occupied := occupancy(lane)
		var boundary := entrance_boundary(lane)
		for car: Vehicle in lanes[lane]:
			car.previous = car.front
			var incoming := car.segment == INCOMING_SEGMENT
			var can_join := incoming and occupied + car.units <= capacity_for(lane)
			var limit := (stop_for(lane) if can_join else boundary) if incoming else _limit(car)
			if leader != null:
				limit = minf(limit, leader.rear - following_gap(car))
			if roads[lane].receiver >= 0 and car.granted and (tour.is_empty() or car.segment == roads[lane].crossings.size()-1):
				var road := roads[lane]
				var next := road.receiver_segment
				var finish := clearance_for(road.receiver, next - 1)
				var offset: float = road.clearances.back() - finish
				if next < segment_count(road.receiver):
					limit = minf(limit, stop_for(road.receiver, next) + offset)
				for ahead: Vehicle in lanes[road.receiver]:
					if ahead.segment >= next:
						limit = minf(limit, ahead.rear + offset - GAP)
			var room := maxf(0.0, limit - car.front)
			var target := minf(car.max_speed, sqrt(2.0 * BRAKE * room))
			var acceleration := 7.5 if car.units == 1 else 5.0
			car.speed = move_toward(car.speed, target, (BRAKE if target < car.speed else acceleration) * DT)
			var distance := minf(room, car.speed * DT)
			car.front += distance
			if can_join and car.front >= boundary:
				car.segment = 0
				occupied += car.units
			car.stalled = limit - car.front <= STALL_EPSILON
			# One open junction lets the front of each exit trickle away.
			# A fully stalled network has no such automatic escape.
			if spillback and car.stalled and is_equal_approx(car.front, outlet_for(lane)) and blocked_count() < crossing_count():
				car.exit_wait += 3 if tick < relief_until else 1
			if distance < 0.00001:
				car.speed = 0.0
			leader = car

static func short_wait_bonus(stopped_ticks: int) -> int:
	return maxi(0, MAX_WAIT_BONUS - int(stopped_ticks / WAIT_POINT_TICKS))

func multiplier() -> int:
	return mini(MAX_MULTIPLIER, 1 + streak / CARS_PER_TIER)

func final_rush() -> bool:
	return not tour.is_empty() and goal() > 0 and cleared * 3 >= goal() * 2

func _score_trip(car: Vehicle, crossing: int) -> void:
	if car.scored:
		return
	car.scored = true
	if car.service != 0:
		return
	var stops := segment_count(car.lane) + car.previous_stops - car.transferred_stops
	var rolling := stops >= 2 and not car.stopped_between
	var wait_bonus := short_wait_bonus(car.stopped_ticks)
	var nonstop_bonus := NONSTOP_POINTS if rolling else 0
	# Finishes on the same tick use the same incoming multiplier, regardless
	# of lane iteration order. A late trip breaks the chain for the next tick.
	if tick != _score_tick:
		_score_tick = tick
		_tick_multiplier = multiplier()
		_tick_broken = false
	var quick := car.stopped_ticks < QUICK_TICKS
	quick_trips += int(quick)
	if quick and not tour.is_empty() and car.origin_lane in tour.waves: wave_quick += 1
	var broken := not quick and _tick_multiplier > 1 and not _tick_broken
	var factor := _tick_multiplier if quick else 1
	_tick_broken = _tick_broken or not quick
	streak = 0 if _tick_broken else streak + 1
	var trip := CLEAR_POINTS + wait_bonus + nonstop_bonus
	var value := trip * factor
	streak_points += value - trip
	cleared += 1
	score += value
	wait_points += wait_bonus
	nonstop_points += nonstop_bonus
	if city.mode == "trial": city.trial_trip(self,car,crossing)
	if not tour.is_empty(): city.trip(self,car,crossing)
	cleared_wait_ticks += car.stopped_ticks
	wait_capped += int(wait_bonus == 0)
	nonstop += int(rolling)
	events.append({"kind": "score", "value": value, "vehicle": car.id,
		"crossing": crossing, "lane": car.lane, "stops": stops, "nonstop": rolling,
		"multiplier": factor, "streak_bonus": value - trip, "quick": quick,
		"base": CLEAR_POINTS, "wait_bonus": wait_bonus, "nonstop_bonus": nonstop_bonus,
		"stopped_ticks": car.stopped_ticks, "broken": broken})

func remaining_wait_ticks() -> int:
	var total := 0
	for lane in lanes:
		for car: Vehicle in lane:
			if not car.scored and car.service == 0:
				total += car.stopped_ticks
	return total

func _clear() -> void:
	if multi_lane():
		_clear_compatible()
		return
	for crossing in range(crossing_count()):
		var owner := owners[crossing]
		if owner == null:
			continue
		var finish := clearance_for(owner.lane, owner.segment)
		# Cars cannot overtake. Retire the cleared prefix even when a
		# continuous line of followers keeps the reservation alive.
		while not owner.cars.is_empty():
			var car: Vehicle = owner.cars.front()
			if car.rear < finish:
				break
			owner.cars.pop_front()
			if car.segment == owner.segment:
				if automatic_crossing(crossing):
					var receiver := MERGE_RECEIVER if level == HIGHWAY else car.destination
					var start := receiver_start(receiver)
					lanes[car.lane].erase(car)
					car.previous_stops += car.segment + 1
					car.front = start + car.front - finish
					car.previous = start + car.previous - finish
					car.lane = receiver
					car.segment = 0
					car.granted = false
					lanes[receiver].append(car)
					events.append({"kind": "merge" if level == HIGHWAY else "fork", "vehicle": car.id, "crossing": crossing, "lane": receiver})
					continue
				car.segment += 1
				car.granted = false
				if car.segment == segment_count(car.lane):
					if car.service != 0:
						car.scored = true
						if car.service == 1:
							escort_cleared = not car.stopped_between
							events.append({"kind": "escort", "crossing": crossing, "vehicle": car.id, "nonstop": escort_cleared})
						elif car.service_cycle == local_gates[0].cycle:
							var closure := local_gates[0]
							tow_arrived = true
							if closure.state != CLOSED:
								continue
							var shortened := mini(closure.deadline, tick + 120)
							tow_helped = shortened < closure.deadline
							closure.deadline = shortened
							if tow_helped:
								tow_rescues += 1
								events.append({"kind": "tow", "crossing": closure.crossing, "vehicle": car.id})
						continue
					_score_trip(car, crossing)
		if owner.cars.is_empty():
			owners[crossing] = null
	for lane in range(lane_count()):
		for index in range(lanes[lane].size() - 1, -1, -1):
			var car: Vehicle = lanes[lane][index]
			if car.scored and car.rear > exit_for(lane):
				lanes[lane].remove_at(index)

func _clear_compatible() -> void:
	for crossing in range(crossing_count()):
		var remaining: Array[Reservation] = []
		for owner in reservations_at(crossing):
			var finish := clearance_for(owner.lane, owner.segment)
			while not owner.cars.is_empty():
				var car: Vehicle = owner.cars.front()
				if car.rear < finish:
					break
				owner.cars.pop_front()
				city.passage(self,car,crossing)
				var road := roads[car.lane]
				if road.receiver >= 0 and (tour.is_empty() or car.segment == road.crossings.size()-1):
					lanes[car.lane].erase(car)
					var receiver_finish := clearance_for(road.receiver, road.receiver_segment - 1)
					car.previous_stops += car.segment + 1
					car.transferred_stops = road.receiver_segment
					car.front += receiver_finish - finish
					car.previous += receiver_finish - finish
					car.lane = road.receiver
					car.segment = road.receiver_segment
					lanes[car.lane].append(car)
					lanes[car.lane].sort_custom(func(a: Vehicle, b: Vehicle) -> bool: return a.front > b.front)
				else:
					car.segment += 1
				car.granted = false
				if car.segment == segment_count(car.lane):
					_score_trip(car, crossing)
			if not owner.cars.is_empty():
				remaining.append(owner)
		owners[crossing] = null if remaining.is_empty() else remaining.pop_front()
		partners[crossing] = remaining
	for lane in range(lane_count()):
		for index in range(lanes[lane].size() - 1, -1, -1):
			var car: Vehicle = lanes[lane][index]
			if car.scored and car.rear > exit_for(lane):
				lanes[lane].remove_at(index)


func garage_wave_size() -> int:
	return 3 + 2 * difficulty

func wave_size(lane: int) -> int:
	match tour.get("pulse", ""):
		"station": return 4 + difficulty
		"alternating", "stadium": return 3 + int(difficulty > 0)
		"coach": return 2 if lane == 2 else 3
	return 3 + difficulty

func wave_interval() -> int:
	match tour.get("pulse", ""):
		"station": return 105
		"alternating": return 128
		"stadium": return 110
	return 150 - 10 * difficulty

func _schedule(lane: int) -> void:
	if not tour.is_empty() and lane in tour.waves:
		wave_counts[lane] += 1
		var between := 800 - 30 * difficulty
		var count := wave_size(lane)
		var gap := wave_interval()
		# Departures at opposite ends share a period, offset at the opening.
		match tour.get("pulse", ""):
			"alternating": between = 1320 - gap * (count - 1)
			"stadium": between = 1620 - gap * (count - 1)
			"station": between = 960
			"coach": between = 1000
		between = maxi(180, roundi(between * City.DEMAND[city.tier]))
		var next_wave := wave_counts[lane] % count == 0
		due[lane] = tick + (between if next_wave else gap)
		upcoming[lane] = 2 if next_wave and lane == 2 and tour.get("pulse", "") == "coach" else 1
		return
	if level == GARAGE and lane == GARAGE_LANE:
		garage_spawned += 1
		var wave_size := garage_wave_size()
		due[lane] = tick + (720 - 60 * difficulty if garage_spawned % wave_size == 0 else 90 - 30 * difficulty)
		upcoming[lane] = 1
		return
	var arrival := director.next(lane, tick)
	var delay := arrival.x
	# Tighten regular arrivals for the final third. Authored gate clocks,
	# convoy schedules and vehicles already on the road stay intact.
	if city.mode == "endless": delay = roundi(delay * maxf(0.64,1.0-city.leg*0.04))
	if final_rush():
		delay = maxi(1, roundi(delay * 0.84))
	if tour.has("conversion") and conversion_state == CLOSED and lane in tour.conversion.alternate:
		delay = maxi(1,roundi(delay*0.78))
	if not tour.is_empty(): delay = city.gap(self,lane,delay)
	due[lane] = tick + delay
	# The short southbound link in Twin Circles fits only one space. A
	# two-space arrival could never get a grant there without spillback.
	var road := roads[lane]
	var short_link: bool = road.turn != null and road.capacities.min() < 2
	upcoming[lane] = 1 if lane == hook_lane or short_link else arrival.y

func _arrivals() -> void:
	for lane in range(lane_count()):
		if not lane_enabled(lane) or (tour.has("conversion") and conversion_state != OPEN and lane in tour.conversion.retire):
			continue
		if is_receiver(lane):
			continue
		if blocked[lane] != 0:
			if _spawn_incoming(lane, blocked[lane]):
				blocked[lane] = 0
				_schedule(lane)
		elif tick >= due[lane]:
			if _spawn_incoming(lane, upcoming[lane]):
				_schedule(lane)
			else:
				blocked[lane] = upcoming[lane]

func pressure_active(lane: int, segment: int) -> bool:
	var crossing := roads[lane].crossings[segment]
	if automatic_crossing(crossing):
		return true
	if gate_blocked(crossing,lane):
		# Waiting at a timed obstacle counts even while reservations drain.
		return true
	var owner := owners[crossing]
	if owner == null:
		return true
	if blocked_crossings[crossing]:
		return false
	if multi_lane() and held_exit_direction(lane, segment) >= 0:
		return not continuous_flow or is_green(direction_at(lane, segment)) or is_green(direction_at(owner.lane, owner.segment))
	# In continuous mode a red queue can build pressure during a green
	# reservation. Changing the light in advance stops that charge while
	# the previously released traffic safely clears.
	return continuous_flow and is_green(direction_at(owner.lane, owner.segment)) and not is_green(direction_at(lane, segment))

func pressure_limit(lane: int, segment: int) -> int:
	if lane == hook_lane and segment == 0:
		return queue_limit + 600
	var crossing := roads[lane].crossings[segment]
	if automatic_crossing(crossing):
		return QUEUE_LIMITS[difficulty] + 1200
	# Allow a short convoy to wait through the scheduled closure. This
	# fixed budget applies whether the gate is open, draining or closed.
	var closure := local_gate(crossing)
	if closure != null:
		var budget := queue_limit if tour.is_empty() else maxi(1500, queue_limit)
		return budget + closure.duration * (2 if level == TRAM and difficulty == ArrivalDirector.Difficulty.RUSH_HOUR else 3) + GATE_WARNING_TICKS * 2
	if crossing not in gate_crossings:
		return queue_limit
	# The second queue at Harbor has only one way out. Leave room
	# for the full queue during the warning before the long lift.
	var warning_load := 5 if gate_kind == DRAWBRIDGE and difficulty == ArrivalDirector.Difficulty.RUSH_HOUR else 2
	return queue_limit + gate_duration * 3 + GATE_WARNING_TICKS * warning_load

func _record_exit_hold(lane: int, segment: int) -> void:
	var relief := held_exit_direction(lane, segment)
	var since: int = exit_held_since[lane][segment]
	if relief >= 0 and since < 0:
		exit_held_since[lane][segment] = tick
		events.append({"kind": "exit_hold", "lane": lane, "segment": segment, "crossing": roads[lane].crossings[segment], "receiver": roads[lane].receiver if roads[lane].receiver >= 0 else lane, "relief": relief})
	elif relief < 0 and since >= 0:
		exit_held_since[lane][segment] = -1
		events.append({"kind": "exit_open", "lane": lane, "segment": segment, "crossing": roads[lane].crossings[segment], "receiver": roads[lane].receiver if roads[lane].receiver >= 0 else lane, "wait_ticks": tick - since})

func _release_pressure(plan: Reservation) -> void:
	# A brief gap lets the lead out. If at least two stopped spaces
	# remain behind it, the queue still has some of its original wait.
	var remaining := 0
	# A critical save always buys a completely fresh recovery window.
	if partial_relief and pressure[plan.lane][plan.segment] > 0 and queue_pressure(plan.lane,plan.segment) < CRITICAL_FRACTION:
		for car: Vehicle in lanes[plan.lane]:
			if car.segment == plan.segment and not car.granted and car.speed < 0.2 and not plan.cars.has(car):
				remaining += car.units
	pressure[plan.lane][plan.segment] = pressure[plan.lane][plan.segment] / 2 if remaining >= 2 else 0

func rush_demand(lane: int, segment: int, waiting: int, crossing: int) -> bool:
	if difficulty == 0 or not continuous_flow or tour.is_empty() or local_gates.size() > 1 or tick <= 360:
		return false
	if waiting < 2 or same_phase(direction_at(lane,segment),green_direction) or same_phase(direction_at(lane,segment),phase.pending):
		return false
	if local_gate(crossing) != null or blocked_crossings[crossing] or exit_held_since[lane][segment] >= 0:
		return false
	return city.mode not in ["mission","trial"] and lane != hook_lane and (owners[crossing] != null or not _lane_candidates(crossing,lane,false).is_empty())

func _pressure() -> void:
	urgent_queues.clear()
	var first_busy := -1
	spillback = false
	for lane in range(lane_count()):
		for segment in range(segment_count(lane)):
			if level == STATION or not tour.is_empty():
				_record_exit_hold(lane, segment)
			var waiting := 0
			var stopped := 0
			var priority_wait := false
			var outside := 0
			for car: Vehicle in lanes[lane]:
				if car.segment == segment and not car.granted:
					waiting += car.units
					if car.stalled:
						stopped += car.units
						if car.role in ["ambulance","fire"] and car.stopped_ticks >= 60:
							priority_wait = true
				elif segment == 0 and car.segment == INCOMING_SEGMENT and car.stalled and outside == 0:
					outside = car.units
			var capacity := capacity_for(lane, segment)
			var full := waiting >= capacity or waiting + outside > capacity
			if full:
				if warning[lane][segment] == 0:
					events.append({"kind": "warning", "lane": lane, "segment": segment, "crossing": roads[lane].crossings[segment]})
				warning[lane][segment] = mini(WARNING_TICKS, warning[lane][segment] + 1)
			else:
				warning[lane][segment] = 0
			var crossing := roads[lane].crossings[segment]
			if stopped == 0:
				continue
			var limit := pressure_limit(lane, segment)
			# Count distinct junctions, including frozen red queues. A lone
			# neglected approach can overload but cannot jam the district.
			if not tour.is_empty() and pressure[lane][segment] >= limit * SPILL_FRACTION:
				if first_busy >= 0 and crossing != first_busy:
					spillback = true
				first_busy = crossing
			if not pressure_active(lane, segment):
				continue
			# Pressure follows the queue at this stop. Other roads may share
			# the swipe direction but only a real grant clears this meter.
			var before: int = pressure[lane][segment]
			var load := mini(stopped + outside, CAPACITY)
			# A full receiving block needs a separate downstream release.
			# Charge a waiting queue once while it has no exit. Timed
			# barriers continue to charge every stopped space.
			if difficulty > 0 and not tour.is_empty() and exit_held_since[lane][segment] >= 0 and not gate_blocked(crossing,lane):
				load = 1
			# A delayed response tightens the queue budget on higher settings.
			# A red crossing or gate still obeys the ordinary pressure rules.
			if priority_wait and difficulty>0 and before < limit * CRITICAL_FRACTION and not gate_blocked(crossing,lane):
				load += 2
			# At peak demand, count people waiting behind the stop line.
			# Once the player calls for that axis the normal clock resumes,
			# even before amber ends or the previous reservation clears.
			if before >= limit * (0.28 if short_service_window else TOUR_ALERT) and before < limit * (0.82 if short_service_window else 0.97) and rush_demand(lane, segment, stopped, crossing):
				urgent_queues[Vector2i(lane,segment)] = true
				var peak := same_phase(direction_at(lane,segment),city.commute_axis)
				var weight := (24 if peak else 13) if difficulty == 2 else (6 if peak else 2)
				if changing_phase(): weight += weight / 2
				if owners[crossing] != null: weight = weight * 2 / 3
				load += roundi(weight * limit / 1800.0)
			pressure[lane][segment] = mini(before + load, limit)
			# Full bars still drive spillback and warnings in gridlock-only play.
			if queue_overload and pressure[lane][segment] >= limit:
				overloaded = true
				failed_lane = lane
				failed_segment = segment
				events.append({"kind": "loss", "reason": "overload", "lane": lane, "segment": segment, "crossing": crossing})
				return
			var alert := limit * warning_fraction()
			if before < alert and pressure[lane][segment] >= alert:
				events.append({"kind": "queue_alert", "lane": lane, "segment": segment, "crossing": crossing})

func queue_pressure(lane: int, segment: int) -> float:
	return float(pressure[lane][segment]) / pressure_limit(lane, segment)

func warning_fraction() -> float:
	return ALERT_FRACTION if tour.is_empty() else TOUR_ALERT

func urgent_queue() -> Vector2i:
	var urgent := Vector2i(-1, -1)
	var highest := warning_fraction()
	for lane in range(lane_count()):
		for segment in range(segment_count(lane)):
			var amount := queue_pressure(lane, segment)
			if amount >= highest and pressure_active(lane, segment):
				urgent = Vector2i(lane, segment)
				highest = amount
	return urgent

func _check_gridlock() -> void:
	for crossing in range(crossing_count()):
		var owner := owners[crossing]
		var stalled_inside := false
		for reservation in reservations_at(crossing):
			var start := stop_for(reservation.lane, reservation.segment)
			var finish := clearance_for(reservation.lane, reservation.segment)
			for car in reservation.cars:
				if car.stalled and car.front > start + STALL_EPSILON and car.rear < finish - STALL_EPSILON:
					stalled_inside = true
					break
		crossing_stall[crossing] = mini(BLOCKED_CONFIRM_TICKS, crossing_stall[crossing] + 1) if stalled_inside else 0
		var previously_blocked := blocked_crossings[crossing]
		blocked_crossings[crossing] = crossing_stall[crossing] == BLOCKED_CONFIRM_TICKS
		if blocked_crossings[crossing] and not previously_blocked:
			city.last_block = crossing
			events.append({"kind": "backup", "crossing": crossing, "lane": owner.lane, "blocked_count": blocked_count()})
	# Every junction must be physically occupied by stopped traffic. Even if
	# all are currently reserved, a moving or movable car can still resolve
	# the backup. An ordinary full approach is never a terminal condition.
	if blocked_count() != crossing_count():
		deadlock_ticks = 0
		return
	for lane in lanes:
		for car: Vehicle in lane:
			# Approach traffic outside the first queue cannot free a crossing.
			if car.segment != INCOMING_SEGMENT and not car.stalled:
				deadlock_ticks = 0
				return
	for direction in range(DIRECTIONS.size()):
		if available(direction):
			deadlock_ticks = 0
			return
	deadlock_ticks += 1
	if deadlock_ticks >= DEADLOCK_CONFIRM_TICKS:
		var owner := owners[maxi(0,city.last_block)]
		failed_lane = owner.lane
		failed_segment = owner.segment
		events.append({"kind": "loss", "reason": "gridlock", "lane": failed_lane, "segment": failed_segment, "crossing": maxi(0,city.last_block), "blocked_count": crossing_count()})

func step() -> void:
	if completed or failed_lane >= 0:
		return
	if not started:
		start_delay -= 1
		if start_delay > 0:
			return
		started = true
	tick += 1
	if not tour.is_empty(): city.clock(self)
	phase.advance(tick, signal_mode)
	_move()
	_clear()
	longest_streak = maxi(longest_streak, streak)
	for lane in lanes:
		for car: Vehicle in lane:
			if car.stalled and car.segment >= 0 and not car.scored and car.service == 0:
				car.stopped_ticks += 1
			if (car.segment >= 1 or car.previous_stops > 0) and not car.scored and car.stalled:
				car.stopped_between = true
	_advance_gate()
	_advance_local_gates()
	if city.mission_won(self) or (goal() > 0 and cleared >= goal() and (city.mode != "season" or quick_trips >= 15)):
		completed = true
		events.append({"kind": "complete", "level": level})
		return
	if not tour.is_empty(): city.advance(self)
	_arrivals()
	if continuous_flow and green_direction >= 0 and not changing_phase():
		_grant_groups(green_direction, true)
	_grant_merge()
	_grant_fork()
	_pressure()
	if failed_lane < 0:
		_check_gridlock()
	if not tour.is_empty(): city.monitor(self)

func take_events() -> Array[Dictionary]:
	var result := events
	events = []
	return result
