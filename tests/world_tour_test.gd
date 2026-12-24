extends SceneTree
## Focused proofs for the World Tour catalog and shared traffic controllers.
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func quiet(model: Traffic) -> void:
	model.due.fill(999999)
	for lane in model.lanes:
		lane.clear()

func _initialize() -> void:
	check(WorldTour.BOARDS.size() == WorldTour.COUNT and Traffic.LEVEL_COUNT == 121,"Catalog includes all 100 tour destinations")
	var services := {}
	var networks := {}
	var pins := {}
	for level in range(WorldTour.FIRST,Traffic.LEVEL_COUNT):
		var data := WorldTour.data(level)
		var model := Traffic.new(1725,level)
		check(not pins.has(data.location), "Unique map pin for " + data.name)
		pins[data.location] = true
		var sequence := service_arrivals(level)
		check(sequence.size()==6 and sequence==service_arrivals(level), "Repeatable service in "+data.name)
		var opening := str(sequence.slice(0,4))
		check(not services.has(opening), "First two departure groups have a distinct route in "+data.name)
		services[opening] = true
		if data.has("plan"):
			var network := str([data.points,data.roads])
			check(not networks.has(network), "Distinct streets for " + data.name)
			networks[network] = true
			check(model.due.min() >= 1, "First traffic release has a valid tick in " + data.name)
		check(Traffic.LEVEL_NAMES[level]==data.name and Traffic.GOALS[level]==data.goal and model.crossing_count()==Traffic.CROSSING_COUNTS[level],"Consistent catalog ID %d" % level)
		check(level in LevelRoute.page_levels(LevelRoute.page_of(level)) and level in LevelRoute.initial_access(),"Destination is selectable %d" % level)
		check(LevelRoute.next_board(level)==(level+1 if level<Traffic.LEVEL_COUNT-1 else -1),"Tour order %d" % level)
		check(model.crossing_count() >= 3, "Each destination has at least three control points")
		for lane in range(model.lane_count()):
			if lane != model.hook_lane:
				check(model.roads[lane].capacities.min() >= 2, "A long vehicle fits each link in " + data.name)
		for road in model.roads:
			check(road.capacities.all(func(capacity): return capacity>0),"Every approach stores a vehicle")
	check(LevelRoute.next_board(7)==-1,"City finishes at its own last board")
	hook_turn()
	shared_tunnel()
	reversal()
	whole_board_gate()
	scramble_clearance()
	landmark_trips()
	golden_gate_flow()
	pickup_single_release()
	passenger_stops()
	walking_phases()
	print("World Tour: %d checks, %d failures" % [checks,failures])
	quit(int(failures>0))

func hook_turn() -> void:
	var model := Traffic.new(1725,26,0,true)
	quiet(model)
	model._admit(model.hook_lane,1,true)
	var car: Traffic.Vehicle = model.lanes[model.hook_lane].front()
	var id := car.id
	model.swipe(Traffic.NORTH)
	for i in range(300):
		model.step()
	check(car.segment==1 and not car.granted and model.owners[0]==null,"Hook car stages outside the main crossing")
	check(model.cleared==0,"Staging earns no points")
	model.swipe(Traffic.EAST)
	for i in range(700):
		model.step()
		if model.cleared==1:
			break
	check(car.id==id and car.lane==0 and model.cleared==1 and car.scored,"The receiving green completes the same car's trip once")

func shared_tunnel() -> void:
	var model := Traffic.new(1725,55,0,true)
	quiet(model)
	for lane in [0,1]:
		var car := model._add_vehicle(lane,1,model.stop_for(lane,1))
		car.segment=1
	model.swipe(Traffic.NORTH)
	check(model.reservations_at(model.shared_crossing).size()==1,"Only one direction reserves the single-lane passage")
	var granted: Array[int] = []
	for i in range(1000):
		model.step()
		for event in model.take_events():
			if event.kind=="release" and event.crossing==model.shared_crossing and event.lane not in granted:
				granted.append(event.lane)
		check(model.reservations_at(model.shared_crossing).size()<=1,"Shared corridor alternation remains exclusive")
		if model.cleared>=2:
			break
	check(granted.size()==2 and model.cleared==2,"Both ends are served without a new swipe")

	var convoy := Traffic.new(1725,55,2,true)
	quiet(convoy)
	convoy.swipe(Traffic.NORTH)
	for i in range(2):
		var car := convoy._add_vehicle(0,1,convoy.stop_for(0,1)-1.2*i)
		car.segment = 1
	var other := convoy._add_vehicle(1,1,convoy.stop_for(1,1))
	other.segment = 1
	convoy.step()
	var batch := convoy.reservations_at(convoy.shared_crossing)
	check(batch.size()==1 and batch[0].cars.size()==2 and not other.granted,"Held green admits the whole waiting tunnel convoy before reversing")

func reversal() -> void:
	var model := Traffic.new(1725,38,0,true)
	quiet(model)
	model._admit(2,1,true)
	model.local_gates[0].due=1
	model.started=true
	model.step()
	check(model.conversion_state==Traffic.DRAINING and not model.lane_enabled(3),"Reversal starts with the receiving direction disabled")
	model.swipe(Traffic.NORTH)
	for i in range(1800):
		model.step()
		if model.conversion_state==Traffic.CLOSED:
			break
	check(model.conversion_state==Traffic.CLOSED and not model.lane_enabled(2) and model.lane_enabled(3) and model.lanes[2].is_empty(),"Reversal waits for the last car to leave the lane")
	check(model.lane_enabled(0) and model.lane_enabled(1),"Permanent carriageways remain usable")

func whole_board_gate() -> void:
	var model := Traffic.new(1725,23,0,true)
	quiet(model)
	model._admit(3,1,true)
	model.swipe(Traffic.EAST)
	model.local_gates[0].due=1
	for i in range(700):
		model.step()
		if model.local_gates[0].state==Traffic.CLOSED:
			check(model.reservations_at(1).is_empty(),"Pedestrians wait until all road reservations clear")
			model._admit(3,1,true)
			var before: int = model.pressure[3][0]
			for j in range(20):
				model.step()
			check(model.pressure[3][0]>before,"Waiting cars build pressure during the scramble")
			return
	check(false,"Scramble closes within its cycle")

func scramble_clearance() -> void:
	var model := Traffic.new(1725,23,0,true)
	quiet(model)
	var walk := model.local_gates[0]
	walk.due = 1
	model._admit(3,1,true)
	var late := model._add_vehicle(4,2,model.stop_for(4) - Traffic.UNIT)
	model.swipe(Traffic.EAST)
	check(model.reservations_at(1).size()==2, "Both directions have an active reservation")
	for i in range(Traffic.GATE_WARNING_TICKS + 1):
		model.step()
	check(walk.state == Traffic.DRAINING and model.owners[1] != null and model.owners[1].lane == 4 and late.granted, "The late opposing van keeps the crowd waiting")
	model._admit(3,1,true)
	for i in range(240):
		if walk.state == Traffic.CLOSED: break
		model.step()
	check(walk.state == Traffic.CLOSED and late.rear >= model.clearance_for(4,0), "The last rear bumper clears before the walk")
	model._admit(5,1,true)
	check(not model.swipe_groups(2,Traffic.WEST).is_empty(), "The middle road can still flow")
	for i in range(walk.duration):
		check(walk.state == Traffic.CLOSED and model.reservations_at(1).is_empty(), "No vehicle admitted while pedestrians cross")
		if i == 0: model.swipe(Traffic.EAST)
		model.step()
	check(walk.state == Traffic.OPEN and model.owners[1] != null and model.owners[1].lane == 3, "The held green resumes on the first open tick")
	var single := Traffic.new(1725,23,0,false)
	quiet(single)
	single.started = true
	single.local_gates[0].due = 1
	single.step()
	single._admit(3,1,true)
	for i in range(360):
		if single.local_gates[0].state == Traffic.OPEN: break
		single.swipe(Traffic.EAST)
		single.step()
	check(single.owners[1]==null and single.swipe(Traffic.EAST)>0, "Single release requires a fresh swipe after reopening")

# Observe vehicles at the actual spawn boundary. Isolating the service
# clock removes unrelated queue delays, names, positions and timing jitter.
func service_arrivals(level: int) -> Array[int]:
	var model := Traffic.new(1725,level,0,true)
	var arrivals: Array[int] = []
	quiet(model)
	for group in 3:
		model.tick = model.city.surge_due
		model.city.advance(model)
		check(model.city.surge_left==2, "Normal group size in "+model.tour.name)
		for index in 2:
			model.tick = model.city.next_extra
			model.city.advance(model)
			for lane in model.lane_count():
				if model.lanes[lane].is_empty(): continue
				check(model.lanes[lane][0].segment==Traffic.INCOMING_SEGMENT and lane!=model.hook_lane, "Offscreen service arrival in "+model.tour.name)
				arrivals.append(lane)
				model.lanes[lane].clear()
	return arrivals

# Run the real car in Single release. Stop on the bridge, then release
# the far bank and check the bumper clears before the trip pays out.
func landmark_trips() -> void:
	var visited := 0
	for level in range(WorldTour.FIRST,Traffic.LEVEL_COUNT):
		var city: String = Traffic.LEVEL_NAMES[level]
		if not Town.TourSpan.LINKS.has(city): continue
		var spec: Array = Town.TourSpan.LINKS[city]
		var m := Traffic.new(1725,level,0,false)
		quiet(m)
		m.city.surge_due=99999
		for gate in m.local_gates: gate.due=99999
		var found := false
		for lane in m.lane_count():
			var road := m.roads[lane]
			var i := road.crossings.find(spec[1])
			if i<0 or i+1>=road.crossings.size() or road.crossings[i+1]!=spec[2]: continue
			found=true
			var car := m._add_vehicle(lane,1,m.stop_for(lane,i))
			car.segment=i
			var midpoint := m.centers[spec[1]].lerp(m.centers[spec[2]],0.5)
			check(m.swipe(m.direction_at(lane,i))==1,city+" enters on the ordinary green")
			var closest := INF
			for tick in 550:
				m.step()
				closest=minf(closest,m.world(lane,car.front).distance_to(midpoint))
				if car.segment==i+1 and car.front>=m.stop_for(lane,i+1)-0.01: break
			check(closest<spec[3]-0.3 and car.segment==i+1 and not car.granted and not car.scored and m.cleared==0,city+" crosses the span and waits for the next swipe")
			for tick in 850:
				if car.scored: break
				if not car.granted: m.swipe(m.direction_at(lane,car.segment))
				m.step()
			check(car.scored and m.cleared==1 and car.rear>=m.clearance_for(lane,m.segment_count(lane)-1)-0.001,city+" scores once after the final crossing")
			break
		check(found,city+" needs a continuous lane joining the bridge ends")
		visited+=1
	check(visited==9,"All nine new spans have a traffic fixture")

func passenger_stops() -> void:
	var count := 0
	for level in range(WorldTour.FIRST,Traffic.LEVEL_COUNT):
		var m := Traffic.new(1725,level,0,true)
		var lane := m.city.boarding_lane
		if lane<0: continue
		count+=1
		quiet(m)
		m.city.role_due=99999
		m.city.commuter=false
		var city: String = m.tour.name
		for group in 3:
			m.tick=m.city.surge_due
			m.city.advance(m)
			m.tick=m.city.next_extra
			m.city.advance(m)
			if m.city.surge_lane==lane: break
			quiet(m)
			m.city.surge_left=0
		if m.lanes[lane].is_empty():
			check(false,city+" stop must be served by a lead group")
			continue
		var car: Traffic.Vehicle=m.lanes[lane][0]
		check(car.local_service and car.role=="pickup",city+" pickup is a real arriving vehicle")
		m.city.surge_left=0
		m.city.surge_due=999999
		car.front=m.stop_for(lane)
		car.previous=car.front
		car.segment=0
		car.speed=0
		m.city.advance(m)
		var deadline := m.tick+m.city.boarding_ticks
		m.swipe(m.direction_at(lane,0))
		for tick in m.city.boarding_ticks:
			check(not car.granted and car.hold_until==deadline,city+" loading happens outside the crossing")
			m.step()
		check(car.granted,city+" held green starts the car on its departure tick")
	check(count==50,"Every designated boarding stop was exercised")

func walking_phases() -> void:
	var count := 0
	for level in range(WorldTour.FIRST,Traffic.LEVEL_COUNT):
		var m := Traffic.new(1725,level,0,true)
		for gate in m.local_gates:
			if gate.kind!="walk": continue
			count+=1
			quiet(m)
			m.started=true
			gate.due=1
			for t in 600:
				m.step()
				if gate.state==Traffic.CLOSED: break
			var lane := 0
			while gate.crossing not in m.roads[lane].crossings: lane+=1
			var i := m.roads[lane].crossings.find(gate.crossing)
			var car := m._add_vehicle(lane,1,m.stop_for(lane,i))
			car.segment=i
			m.swipe(m.direction_at(lane,i))
			for t in gate.duration:
				check(gate.state==Traffic.CLOSED and not car.granted and m.reservations_at(gate.crossing).is_empty(),m.tour.name+" pedestrians have exclusive use")
				m.step()
			check(car.granted and gate.state==Traffic.OPEN,m.tour.name+" resumes the held phase")
	check(count==10,"All ten walks run through a closure")

func golden_gate_flow() -> void:
	# Leave the green alone from Lombard to the far bank. A second
	# vehicle enters after the swipe and must follow without another one.
	var m := Traffic.new(1725,31,0,true)
	quiet(m)
	m.city.surge_due=99999
	m.city.role_due=99999
	check(m.crossing_count()==4 and m.roads[0].crossings==[0,2,1,3],"Lombard feeds the Golden Gate directly")
	m._admit(0,1,true)
	var first: Traffic.Vehicle=m.lanes[0][0]
	check(m.swipe(Traffic.SOUTH)==1,"The opposite swipe also opens the northbound span")
	check(m._spawn_incoming(0,1),"A later car starts on the same descent")
	var second: Traffic.Vehicle=m.lanes[0][1]
	var visited: Array[int]=[]
	for t in 2000:
		m.step()
		if second.granted and second.segment not in visited: visited.append(second.segment)
		if first.segment<3: check(not first.scored,"The descent alone earns no trip")
		if second.scored: break
	check(visited==[0,1,2,3] and first.scored and second.scored and m.cleared==2 and m.commands.size()==1,"One held phase serves both full Golden Gate trips")

func pickup_single_release() -> void:
	var m := Traffic.new(1725,22,0,false)
	quiet(m)
	var lane := m.city.boarding_lane
	var car := m._add_vehicle(lane,1,m.stop_for(lane))
	car.role="pickup"
	var direction := m.direction_at(lane,0)
	m.started=true
	m.step()
	check(m.swipe(direction)==0 and not car.granted,"A swipe during boarding cannot reserve the crossing")
	for tick in m.city.boarding_ticks: m.step()
	check(not car.granted and m.swipe(direction)==1 and car.granted,"Single release waits for a fresh swipe after boarding")
