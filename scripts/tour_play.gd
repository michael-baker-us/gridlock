extends RefCounted
## A separate deterministic clock for city events. No draws from the arrival
## stream, no vehicle teleporting, no special grants through occupied junctions.
const Services := preload("res://scripts/tour_services.gd")
const MISSIONS := {
	21: ["Green wave", "60s with no gap over 6s", 60],
	23: ["Scramble", "Move cars between 5 walks", 5],
	25: ["River watch", "Move cars through 4 lift cycles", 4],
	32: ["Étoile", "12 quick rotary passages", 12],
	34: ["Canal run", "3 openings without red queues", 3],
	44: ["Race day", "Clear 28 cars in a 45s window", 28],
	57: ["First response", "3 rescues under 5s stopped", 3],
	64: ["Top deck", "3 buses under 5s stopped", 3],
}
# Trial goals use actual trips, with one counter per side of a paired goal.
const TRIALS := {
	18: ["Spiral climb", "Bring 6 cars up both decks", 6],
	66: ["Diamond", "6 pairs across the crossover", 6],
	68: ["Twin circles", "8 finishes at each rotary", 8],
	55: ["Tunnel relay", "6 trips each way through the bore", 6],
	13: ["Garage rush", "Release 10 cars from the garage", 10],
	14: ["Toll plaza", "Merge 6 from each toll lane", 6],
	38: ["Tidal lane", "6 trips on the reversed lane", 6],
	7: ["Coastal ring", "Guide 6 cars around the island", 6],
	8: ["Market hairpin", "Bring 7 cars back around the market", 7],
	9: ["Sky braid", "6 trips over and 6 trips under", 6],
	10: ["Orchard bypass", "6 exits each from circle and bypass", 6],
	11: ["Nested bends", "5 trips on each return loop", 5],
}
const SURVIVAL_STEPS := [1800, 3600, 7200, 10800, 18000]
const DEMAND := [1.0, 0.90, 0.80, 0.70, 0.58, 0.46]
var tier := 0
var trial_counts := [0,0]
var seasonal_color := -1
var splits: Array[int] = []
# Paired gates, short rotary queues and steep/merging bottlenecks
# already set the service rhythm. Do not stack a second peak on them.
var commuter := false
var commute_axis := 0
var next_commute := 0
var next_school := false
var toll_ready := [0,0]

func trial_trip(m, car, crossing: int) -> void:
	var lane: int = car.origin_lane
	match m.level:
		7,8: milestone += int(lane == 0)
		10:
			trial_counts[int(lane == 2)] += 1
			milestone = mini(trial_counts[0],trial_counts[1])
		13: milestone += int(lane == 1)
		18: milestone += int(lane == 0)
		38: milestone += int(lane == 3)
		68:
			if crossing in [1,3]:
				trial_counts[int(crossing == 3)] += 1
				milestone = mini(trial_counts[0],trial_counts[1])
		9,11,14,55,66:
			if lane < 2:
				trial_counts[lane] += 1
				milestone = mini(trial_counts[0],trial_counts[1])

func gap(m, lane: int, base: int) -> int:
	if mode == "survival":
		base = roundi(base * DEMAND[tier])
	if not commuter or m.tick < 240 or mode in ["mission","trial"] or m.roads[lane].receiver >= 0:
		return maxi(1,base)
	# Inbound and outbound platoons switch emphasis at independent seed offsets.
	var vertical: bool = m.direction_at(lane,0) in [Traffic.NORTH, Traffic.SOUTH]
	var heavy := vertical == (commute_axis == 0)
	var ratio: float = [0.86,0.76,0.62][m.difficulty] if heavy else [1.16,1.29,1.48][m.difficulty]
	return maxi(1,roundi(base * ratio))

func clock(m) -> void:
	if m.tick >= next_commute:
		commute_axis = 1 - commute_axis
		next_commute = m.tick + 450 + posmod(m.seed_value*13 + m.tick*7, 240)
	if mode == "survival" and tier < SURVIVAL_STEPS.size() and m.tick >= SURVIVAL_STEPS[tier]:
		tier += 1
		if tier >= 2: surge_due = mini(surge_due,m.tick+90)
		if tier >= 3: role_due = m.tick + 1
	# Bound samples even for a Gridlock-only game that runs indefinitely.
	if m.tick % 60 == 0 and splits.size() < 600: splits.append(m.cleared)

const ROLES := ["ambulance","school","fire","delivery"]
const STAGES := ["Flowing","Congested","Critical","Gridlock"]
var mode := ""
var leg := 0
var stage := 0
var peak := 0
var safe_since := 0
var last_block := -1
var recoveries := 0
var biggest := 0
var points := 0
var priority := 0
var chain := {}
var milestone := 0
var last_trip := -1
var flow_start := -1
var gate_trips := 0
var cycles := 0
var incident_lane := -1
var incident_until := 0
var incident_ready := 0
var role_index := 0
var role_due := 30
var service: Array = []
var reply_lane := -1
var surge_due := 420
var surge_lane := -1
var surge_left := 0
var surge_start := -9999
var surge_count := 0
var surge_name := ""
var boarding_lane := -1
var boarding_ticks := 0
var pickup_pending := false
var next_extra := 0
var regional_ride := ""

func setup(m, kind: String, index: int) -> void:
	mode = kind
	leg = index
	if not m.tour.is_empty():
		service = Services.SERVICES[m.tour.name]
		if Services.BOARDING.has(m.tour.name):
			var stop: Array = Services.BOARDING[m.tour.name]
			boarding_lane = stop[0]
			boarding_ticks = stop[1]
	commuter = not m.tour.is_empty() and m.local_gates.size() < 2 and m.roundabout < 0 and m.level not in [39,42,50,53]
	commute_axis = posmod(m.seed_value,2)
	next_commute = 480 + posmod(m.seed_value*23,240)
	surge_due += posmod(m.seed_value * 17, 180)
	if m.level == 49 or m.level == 58: surge_due = 180
	if mode == "mission" and m.level == 34:
		var gate := Traffic.LocalGate.new(2, 480, 190)
		gate.kind = "bridge"
		m.local_gates.append(gate)

func assign(m, car) -> void:
	if m.tick < role_due and not (next_school and car.lane == surge_lane and m.tick >= next_extra): return
	var role: String = ROLES[posmod(m.seed_value + role_index, 4)]
	if mode == "survival" and tier >= 3 and role_index%2 == 0:
		role = "ambulance" if role_index%4 == 0 else "fire"
	elif next_school and car.lane == surge_lane:
		role = "school"
	elif mode == "mission" and m.level in [57,64]:
		role = "double" if m.level == 64 else ("ambulance" if role_index%2 == 0 else "fire")
	elif m.level == 64 and role_index%2 == 0:
		role = "double"
	elif m.level == 57 and role_index%2 == 0:
		role = "ambulance"
	# Long vehicles stay on routes designed to take them.
	if role in ["double","school","delivery"]:
		if car.lane == m.hook_lane or m.roads[car.lane].receiver >= 0: return
		for i in range(m.segment_count(car.lane)):
			if m.capacity_for(car.lane,i) < 2: return
		car.units = 2
	if role == "school": next_school = false
	car.role = role
	role_index += 1
	role_due = m.tick + (315 if mode == "mission" else 420 - tier*42)

func advance(m) -> void:
	for cars in m.lanes:
		for car in cars:
			if car.role=="pickup" and car.segment==0 and car.hold_until==0 and car.front>=m.stop_for(car.lane)-0.08:
				car.hold_until = m.tick+boarding_ticks
			elif car.role in ["school","delivery"] and car.segment == 0 and car.hold_until == 0 and car.front >= m.stop_for(car.lane)-0.08:
				car.hold_until = m.tick + (90 if car.role == "school" else 135)
				m.events.append({"kind":"curb","lane":car.lane,"crossing":m.roads[car.lane].crossings[0],"role":car.role})
	if m.tick >= surge_due and surge_left == 0:
		# Preserve the direction of the named service across retries. Seeded
		# background traffic and the phase of each departure stay independent.
		var route: Array = service[1]
		var index := (surge_count % 3) * 2
		surge_lane = route[index]
		pickup_pending = surge_lane==boarding_lane
		reply_lane = route[index + 1]
		surge_name = service[0]
		next_school = false
		if commuter and mode not in ["mission","trial"] and not m.tour.has("pulse") and m.tour.water == null and (m.seed_value+surge_count)%4 == 0 and m.roads[surge_lane].receiver < 0:
			next_school = true
			role_due = mini(role_due,m.tick+150)
		surge_start = m.tick
		surge_count += 1
		next_extra = m.tick + 150
		surge_due = m.tick + int(service[3])*60 + posmod(m.seed_value,240) - tier*105
		surge_left = 2 + int(m.difficulty > 0) + (mini(leg,2) if mode=="endless" else tier/2)
		m.events.append({"kind":"surge","lane":surge_lane,"crossing":m.roads[surge_lane].crossings[0]})
	if surge_left > 0 and m.tick >= next_extra:
		var lane := reply_lane if surge_left == 1 else surge_lane
		if not m.lane_enabled(lane) or m.tick - surge_start > 600:
			surge_left = 0
		elif m._spawn_incoming(lane,1):
			var rider = m.lanes[lane].back()
			rider.local_service = true
			# Emergency and school assignments take precedence. Only one
			# ordinary lead vehicle boards, never the answering group.
			if pickup_pending and surge_left>1 and rider.role=="":
				rider.role = "pickup"
				pickup_pending = false
			elif m.level in [49,57,97,112] and rider.role=="":
				rider.role = "taxi"
			surge_left -= 1
			next_extra = m.tick + int(service[2])
			# Never stack a second departure on a train or stadium wave.
			if m.difficulty > 0:
				m.due[lane] = maxi(m.due[lane], next_extra)

func holds(car, tick: int) -> bool:
	if car.segment != 0: return false
	if car.lane == incident_lane and tick < incident_until: return true
	return car.role in ["school","delivery","pickup"] and (car.hold_until == 0 or tick < car.hold_until)

func bonus(m, amount: int, crossing: int, label: String) -> void:
	points += amount
	m.score += amount
	m.events.append({"kind":"city_bonus","value":amount,"crossing":crossing,"label":label})

func passage(m, car, crossing: int) -> void:
	if mode == "mission" and m.level == 32 and crossing == m.roundabout and car.stopped_ticks < 180:
		milestone += 1

func trip(m, car, crossing: int) -> void:
	if car.role in ["ambulance","fire","double"] and car.stopped_ticks < 300:
		priority += 1
		bonus(m,75,crossing,"On time" if car.role == "double" else "Rescue")
	if last_trip < 0 or m.tick-last_trip > 360: flow_start = m.tick
	last_trip = m.tick
	for key in chain.keys():
		if m.tick-chain[key] > 60: chain.erase(key)
	if not chain.has(crossing) and not chain.is_empty():
		var previous: int = chain.keys().back()
		m.events.append({"kind":"link","from":previous,"crossing":crossing,"count":chain.size()+1})
		if chain.size() >= 2: bonus(m,10,crossing,"Chain")
	chain.erase(crossing)
	chain[crossing] = m.tick

func mission_won(m) -> bool:
	if mode == "trial": return milestone >= TRIALS[m.level][2]
	if mode != "mission": return false
	match m.level:
		21:
			if last_trip < 0 or m.tick-last_trip > 360: flow_start = -1
			milestone = 0 if flow_start < 0 else (m.tick-flow_start)/60
		23,25:
			var count := 0
			for gate in m.local_gates: count += gate.cycle
			if count > cycles:
				cycles = count
				if m.cleared > gate_trips: milestone += 1
				gate_trips = m.cleared
		34:
			# Safety is sampled on closing. Credit it only on reopening,
			# even if an earlier cycle was unsafe.
			if m.local_gates[0].cycle > cycles:
				cycles = m.local_gates[0].cycle
				milestone = m.safe_closures
		44:
			# Finishes for this tick have already been counted.
			milestone = m.cleared - gate_trips
			if m.tick % 2700 == 0:
				gate_trips = m.cleared
		57,64: milestone = priority
	return milestone >= MISSIONS[m.level][2]

func monitor(m) -> void:
	var blocked: int = m.blocked_count()
	var worst := 0.0
	var lane := -1
	for i in range(m.lane_count()):
		for s in range(m.segment_count(i)):
			var load: float = m.queue_pressure(i,s)
			worst = maxf(worst,load)
			if s == 0 and load >= 0.85 and m.local_gate(m.roads[i].crossings[0]) == null:
				lane = i
	if lane >= 0 and m.tick >= incident_ready and blocked == 0:
		incident_lane = lane
		# Even a full Rush queue has about 54 ticks left at 85%.
		# Leave enough time for a held green to resume service.
		incident_until = m.tick + 30
		incident_ready = m.tick+1200
		m.events.append({"kind":"incident","lane":lane,"crossing":m.roads[lane].crossings[0]})
	stage = 3 if m.failed_lane >= 0 and not m.overloaded else (2 if blocked > 0 or worst >= 0.75 else (1 if worst >= 0.2 or m.spillback else 0))
	if blocked > 0:
		peak = maxi(peak,blocked)
		safe_since = m.tick
	elif peak > 0 and stage < 2 and m.failed_lane < 0 and m.tick-safe_since >= 45:
		recoveries += 1
		biggest = maxi(biggest,peak)
		bonus(m,50*peak,last_block,"Recovery")
		peak = 0
