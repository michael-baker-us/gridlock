extends SceneTree
## Isolated seeds, calendar boundaries, model restoration and actual trip goals.
const Book = DriveRecords.Passport
var failures := 0
var checks := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("_run")

func peak_traffic() -> void:
	var traffic := Traffic.new(1725,21,2,true)
	var members: Array[Traffic.Vehicle] = []
	traffic.lanes[0].clear()
	for i in 3:
		var car := Traffic.Vehicle.new()
		car.units = 1
		car.stalled = true
		car.front = traffic.stop_for(0,0)-i*Traffic.UNIT
		traffic.lanes[0].append(car)
		if i == 0: members.append(car)
	var heading := traffic.direction_at(0,0)
	var key := Vector2i(0,0)
	traffic.tick = 360
	traffic.pressure[0][0] = 900
	traffic._pressure()
	check(not traffic.urgent_queues.has(key),"Protect the opening")
	traffic.tick += 1
	traffic._pressure()
	check(traffic.urgent_queues.has(key) and traffic.pressure[0][0]>906,"Stopped group drives urgency")
	traffic.phase.pending = heading
	traffic._pressure()
	check(not traffic.urgent_queues.has(key),"Buffered response relieves accelerated demand")
	traffic.pressure[0][0] = 900
	var batch := Traffic.Reservation.new(0,0,members)
	traffic._release_pressure(batch)
	check(traffic.pressure[0][0] == 450,"A partial release retains half the delay")
	traffic.lanes[0].pop_back()
	traffic._release_pressure(batch)
	check(traffic.pressure[0][0] == 0,"Drain the group to reset the clock")
	check(not Traffic.new(1725,21,2,false).partial_relief and not Traffic.new(1725,21,0,true).partial_relief,"Single and Normal keep full relief")
	var gated := Traffic.new(1725,23,2,true)
	var crossing := gated.local_gates[0].crossing
	gated.tick = 700
	check(not gated.rush_demand(0,0,3,crossing) and not gated.partial_relief,"Timed gates retain ordinary pressure")

func rules() -> void:
	peak_traffic()
	for level in range(WorldTour.FIRST, Traffic.LEVEL_COUNT):
		var drive := Traffic.new(2001,level,0,true,false,"survival")
		check(drive.goal() == 0 and not drive.queue_overload, "Survival stays in %d" % level)
		drive.cleared = 999
		drive.started = true
		var count := 0
		for boundary in Traffic.City.SURVIVAL_STEPS:
			drive.tick = boundary-1
			drive.step()
			count += 1
			check(not drive.completed and drive.city.tier == count, "Escalate on tick %d" % boundary)
		check(drive.city.gap(drive,0,100)<100,"Peak tier shortens the arrival interval")
	var first := Traffic.new(123,21,2,true,true,"survival")
	var second := Traffic.new(123,21,2,true,true,"survival")
	for t in 2500:
		if t%45==0:
			var heading := GapPolicy.choose(first)
			first.swipe(heading)
			second.swipe(heading)
		first.step()
		second.step()
		check(first.take_events() == second.take_events() and first.due == second.due,"Same inputs reproduce the drive")
		if first.failed_lane >= 0: break
	var catalog := WorldTour.data(68).duplicate(true)
	var twin := Traffic.new(42,68,0,true,true,"trial")
	check(twin.roads[3].turn != null and twin.roads[1].turn != null and twin.is_circle(3) and twin.is_circle(1),"Two independent circles")
	check(WorldTour.data(68) == catalog and not Traffic.new(42,68).is_circle(3),"Trial never mutates Swindon")
	var coast := Traffic.new(42,7,0,true,true,"trial")
	check(coast.crossing_count() == 5 and coast.segment_count(0) == 4 and coast.centers[3].y > 2.0, "Ring climbs to an elevated fourth stop")
	check(Traffic.new(42,7).crossing_count() == 4, "Original island stays intact")
	var market := Traffic.new(42,8,0,true,true,"trial")
	check(market.direction_at(0,0)==Traffic.EAST and market.direction_at(0,1)==Traffic.NORTH and market.direction_at(0,2)==Traffic.WEST,"Hairpin changes phase twice")
	var braid := Traffic.new(42,9,0,true,true,"trial")
	check(braid.centers[0].y > 2 and braid.centers[3].y == 0 and braid.crossing_count()==4,"Separate decks need no central light")
	check(Traffic.new(42,10,0,true,true,"trial").is_circle(2),"Orchard rotary")
	check(Traffic.new(42,11,0,true,true,"trial").segment_count(2)==4,"Loops share a four-stop spine")
	for level in Traffic.City.TRIALS:
		var trial := Traffic.new(23001+level,level,0,true,true,"trial")
		var paid := false
		for t in 12000:
			if t%40 == 0: trial.swipe(GapPolicy.choose(trial))
			trial.step()
			trial.take_events()
			if level == 14 and trial.city.toll_ready.max() > trial.tick: paid = true
			if trial.completed or trial.failed_lane >= 0: break
		check(trial.completed and trial.city.milestone >= Traffic.City.TRIALS[level][2],"Complete trial %d" % level)
		if level == 14: check(paid, "Both toll feeders use the payment clock")

func saves() -> void:
	var book := Book.new()
	var event := Book.challenge("2026-12-27","week")
	var route := []
	for leg in 5:
		var stop := Book.rally_stop(event.level,leg)
		check(WorldTour.contains(stop) and not route.has(stop),"Five distinct cities")
		route.append(stop)
	check(event == Book.challenge("2026-12-21","week") and event != Book.challenge("2026-12-28","week"),"Rally changes on Monday")
	var m := Traffic.new(31,21,0,true)
	m.completed = true
	m.cleared = 10
	m.longest_streak = 6
	m.quick_trips = 6
	m.city.splits.assign([1,3,5])
	book.finish(m,"",240,10,0,"2026-12-24")
	m.city.priority = 1
	m.city.splits[1] = 0
	book.finish(m,"",230,10,0,"2026-12-25")
	var season := Book.challenge("2026-12-24","season")
	m.city.mode = "season"
	book.finish(m,season.id,230,10,0,"2027-03-01")
	var survival := Traffic.new(31,21,0,true,true,"survival")
	for ticks in [2020,3100,920]:
		survival.tick = ticks
		book.finish(survival,"survival/21",4000-ticks,21,0,"2026-12-24")
	var config := ConfigFile.new()
	book.save_to(config)
	var loaded := Book.new()
	var copy := ConfigFile.new()
	check(copy.parse(config.encode_to_text()) == OK,"Save reload")
	copy.set_value("passport","ghosts",{"bad":42,Book.ladder(m,""):copy.get_value("passport","ghosts")[Book.ladder(m,"")]})
	loaded.load_from(copy,{})
	check(not loaded.ghosts.has("bad"),"Discard malformed pace data")
	check(loaded.medal_count(21)==3 and loaded.ghosts[Book.ladder(m,"")]==[1,3,5],"Medals accumulate and best ghost is immutable")
	check(loaded.theme==0 and loaded.themes.size()==1,"Use the season at launch")
	loaded.next_theme()
	check(loaded.theme == -1,"Original palette remains available")
	check(loaded.ranks[Book.ladder(survival,"survival/21")][0][0]==3100,"Longest survival wins")
	survival.queue_overload = false
	check(not loaded.ranks.has(Book.ladder(survival,"survival/21")),"Separate loss rules")

func _run() -> void:
	rules()
	saves()
	var game = load("res://scenes/main.tscn").instantiate()
	var path := "user://roadmap-%d.cfg"%OS.get_process_id()
	game.save_path = path
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.window_active = true
	game.sound_enabled = false
	game.haptics_enabled = false
	var home: Traffic = game.model
	for i in 40: game._process(1.0/30)
	check(game.preview != null and game.preview.tick > 50 and home.tick==0 and home.commands.is_empty(),"Demo has separate traffic and input")
	game.reduced_motion = true
	game._process(1.0/30)
	check(game.preview == null and game.town.road_arrows.visible,"Reduced motion restores the opening")
	game._menu_action("arcade")
	game._menu_action("survival")
	var seed_value: int = game.model.seed_value
	game._attempt(Traffic.NORTH,"test")
	for i in 90: game._physics_process(Traffic.DT)
	game._suspend()
	var tick: int = game.model.tick
	for i in 30: game._physics_process(Traffic.DT)
	check(game.model.tick == tick and tick > 0,"Survival clock freezes")
	game._resume()
	for t in 8000:
		game._physics_process(Traffic.DT)
		if game.is_terminal(): break
	check(game.is_terminal() and game.best==game.model.tick,"Result stores survival time")
	game._menu_action("same_seed")
	check(game.model.seed_value==seed_value and game.model.tick==0,"Same-seed retry")
	game._suspend()
	game._menu_action("leave_arcade")
	check(game.model == home and game.at_title,"Original board restored")
	game._menu_action("arcade")
	game.browsed_date="2026-12-27"
	game._menu_action("week")
	var challenge: Dictionary = game.arcade.duplicate()
	game.browsed_date="2026-12-28"
	var score := 0
	for leg in 5:
		check(game.leg == leg and game.level==Book.rally_stop(challenge.level,leg),"Rally order")
		var current: Traffic = game.model
		for t in 12000:
			if t%45==0: current.swipe(GapPolicy.choose(current))
			game._physics_process(Traffic.DT)
			if current.completed or current.failed_lane>=0: break
		score += current.score
		check(current.completed and game.total_score()==score,"Carry all five results")
		if not current.completed: break
	check(game.model.completed and game.leg==4 and game.records.book.badges.has(Book.ladder(game.model,challenge.id)),"Award rally only after the fifth city")
	game._menu_action("same_seed")
	check(game.leg==0 and game.arcade==challenge and game.total_score()==0,"Retry preserves original week")
	game._suspend()
	game._menu_action("leave_arcade")
	game._menu_action("arcade")
	game._menu_action("trials")
	for page in [1,2,0]:
		game._menu_action("trial_page")
		check(game.trial_page == page,"Trial page %d" % page)
	game._menu_action("trial_68")
	check(game.model.second_circle==3 and game.town.board==game.model,"Trial builds both rotaries")
	game.queue_free()
	await process_frame
	Town.finish_prefetch()
	for ext in ["",".tmp",".bak"]:
		if FileAccess.file_exists(path+ext): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+ext))
	print("World roadmap: %d checks, %d failures" % [checks,failures])
	quit(int(failures>0))
