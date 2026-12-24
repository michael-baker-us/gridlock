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
