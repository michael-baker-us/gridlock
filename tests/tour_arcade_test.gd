extends SceneTree
const Book = DriveRecords.Passport
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func calendar() -> void:
	var deck := {}
	for leg in WorldTour.COUNT:
		var city := Book.destination(321,leg)
		check(WorldTour.contains(city) and not deck.has(city) and city==Book.destination(321,leg),"Seeded deck without repeats")
		deck[city] = true
	check(Book.destination(321,1)!=Book.destination(345,1),"Tour changes with seed")
	check(Book.challenge("2026-12-21","week")==Book.challenge("2026-12-27","week"),"Monday to Sunday")
	check(Book.challenge("2026-12-21","week")!=Book.challenge("2026-12-28","week"),"Next week")
	check(Book.challenge("2026-12-01","season")==Book.challenge("2027-02-28","season"),"Season spans New Year")
	check(Book.challenge("2027-03-01","season")!=Book.challenge("2027-02-28","season"),"New season")
	var saves := DriveRecords.new()
	for city in deck:
		saves.clears[str(city)] = true
		check(Book.region(city)>=0,"Every city has a region")
	var old := ConfigFile.new()
	saves.save_to(old)
	old.set_value("drives","score_version",3)
	old.set_value("drives","score_bests",{"21/0/1":1780})
	saves.load_from(old)
	check(saves.previous_best(21,0,true)==1780 and saves.best(21,0,true)==0,"Keep previous scores separate")
	for city in deck: check(saves.book.ride(city)!="","All regional collections survive migration")
	var date := "tour/2026-12-23"
	saves.tour_day("2026-12-23")
	for overload in [true,false]:
		var m := Traffic.new(12,21,0,true,overload)
		m.completed = true
		m.score = 123 if overload else 456
		m.nonstop = 4 if overload else 7
		saves.record_score(m)
		saves.record_clear(m)
		saves.record_daily(date,m)
		for i in 7: saves.book.finish(m,"",m.score+i,i,3,date)
	var config := ConfigFile.new()
	saves.save_to(config)
	var loaded := DriveRecords.new()
	loaded.load_from(config)
	for overload in [true,false]:
		loaded.queue_overload = overload
		var score := 123 if overload else 456
		var count := 4 if overload else 7
		check(loaded.best(21,0,true)==score and loaded.daily_best(date,true)==score,"Separate daily and individual scores")
		check(loaded.nonstop_best(21,0,true)==count and loaded.daily_nonstop(date,true)==count,"Separate Nonstop records")
		var m := Traffic.new(12,21,0,true,overload)
		var ranks: Array = loaded.book.ranks[Book.ladder(m,"")]
		check(ranks.size()==5 and ranks.front()[0]==score+6 and ranks.back()[0]==score+2,"Top five ranked per rule set")
		check(loaded.book.personal[Book.rules(m)] == [0,3,6],"Personal records persist")

func mission_boundaries() -> void:
	var canal := Traffic.new(20, 34, 0, true, true, "mission")
	var bridge := canal.local_gates[0]
	bridge.cycle = 1
	canal.city.mission_won(canal)
	check(canal.city.milestone == 0, "An unsafe opening earns no credit")
	for count in range(1, 4):
		canal.safe_closures = count
		check(not canal.city.mission_won(canal) and canal.city.milestone == count - 1, "Wait for the safe reopening")
		bridge.cycle += 1
		check(canal.city.mission_won(canal) == (count == 3) and canal.city.milestone == count, "Count each safe reopening once")
	var race := Traffic.new(20, 44, 0, true, true, "mission")
	race.tick = 2700
	race.cleared = 27
	check(not race.city.mission_won(race) and race.city.milestone == 27, "Count the last finish in the old window")
	race.tick += 1
	race.cleared += 1
	check(not race.city.mission_won(race) and race.city.milestone == 1, "Keep the first finish in the new window")
	race.tick = 5400
	race.cleared += 27
	check(race.city.mission_won(race), "A finish on the boundary can win the race")

func missions() -> void:
	for level in Traffic.City.MISSIONS:
		var m := Traffic.new(13001+level,level,0,true,true,"mission")
		var saw_surge := false
		for t in 12000:
			if t%40==0:
				var d := GapPolicy.choose(m)
				if d>=0: m.swipe(d)
			m.step()
			for event in m.take_events():
				if event.kind=="surge": saw_surge = true
			if m.completed or m.failed_lane>=0: break
		check(m.completed and m.city.milestone>=Traffic.City.MISSIONS[level][2],"Mission is reachable in "+m.tour.name)
		check(saw_surge and m.score == m.cleared*10+m.wait_points+m.nonstop_points+m.streak_points+m.city.points,"Complete accounting with city events")
		if level in [57,64]: check(m.city.priority>=3 and m.city.points>=225,"Priority vehicles scored")
		if level==34: check(m.local_gates[0].cycle>=3,"Three canal openings")

func events() -> void:
	for role in ["school","delivery"]:
		var m := Traffic.new(2,21,0,true,false)
		m.due.fill(999999)
		for cars in m.lanes: cars.clear()
		m._admit(0,2,true)
		m._admit(0,1,true)
		var lead: Traffic.Vehicle = m.lanes[0][0]
		lead.role = role
		m.swipe(0)
		m.step()
		var until := lead.hold_until
		check(until>0,"Scheduled curbside stop")
		for i in range(until-2): m.step()
		check(not lead.granted and not m.lanes[0][1].granted and m.pressure[0][0]>0,"Hold delays followers while pressure continues")
		m.step()
		check(lead.granted and m.failed_lane<0,"Held green resumes after stop")
	var m := Traffic.new(12,21,1,true,false)
	m.pressure[0][0] = m.queue_limit
	m.city.monitor(m)
	check(m.city.incident_lane==0 and m.city.stage==2,"Critical queue creates a local incident")
	var car: Traffic.Vehicle = m.lanes[0][0]
	check(m.city.holds(car,10) and not m.city.holds(car,91),"Incident expires")
	m.blocked_crossings[1] = true
	m.city.last_block = 1
	m.city.monitor(m)
	m.pressure[0][0] = 0
	m.blocked_crossings.fill(false)
	m.tick = 46
	m.city.monitor(m)
	m.city.monitor(m)
	check(m.city.recoveries==1 and m.city.biggest==1 and m.score==50,"Recovery awarded once")

func run() -> void:
	calendar()
	events()
	mission_boundaries()
	missions()
	var game = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://arcade-fixture-%d.cfg"%OS.get_process_id()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.sound_enabled = false
	game.haptics_enabled = false
	game.window_active = true
	game.reduced_motion = true
	var original: Traffic = game.model
	game._menu_action("arcade")
	game._menu_action("endless")
	var first: Traffic = game.model
	check(first.level==21 and not first.queue_overload and first.city.mode=="endless","Start in Barcelona")
	for t in 6000:
		if t%40==0:
			var d := GapPolicy.choose(first)
			if d>=0: first.swipe(d)
		game._physics_process(Traffic.DT)
		if game.leg>0: break
	check(game.leg==1 and game.level!=21 and game.total_score()==first.score and first.score>0 and game.model.streak==first.streak and game.total_cars==first.cleared,"Endless carries score, convoy and cars")
	game._suspend()
	game._menu_action("leave_arcade")
	check(game.model==original and game.at_title and game.records.queue_overload,"Return restores parked road")
	game._menu_action("arcade")
	game._menu_action("missions")
	game._menu_action("mission_23")
	game._attempt(0,"test")
	for t in 4000:
		game._physics_process(Traffic.DT)
		if game.is_terminal(): break
	var frozen: Traffic = game.model
	var before := Vector2i(frozen.tick,frozen.score)
	check(frozen.failed_lane>=0 and game.film.frames.size()==76,"Bounded five second replay")
	game._menu_action("watch")
	game._process(2.0)
	check(game.film.view!=null and game.film.view.tick<frozen.tick,"Replay displays a separate historical board")
	game._process(5.0)
	check(game.film.view==null and game.model==frozen and before==Vector2i(frozen.tick,frozen.score),"Results remain frozen")
	game._menu_action("same_seed")
	check(game.model.tick==0 and game.model.seed_value==frozen.seed_value and game.model.city.mode=="mission","Repeat the identical route")
	game._suspend()
	game._menu_action("leave_arcade")
	for event in ["week","season"]:
		game._menu_action("arcade")
		game._menu_action(event)
		check(game.model.city.mode==event and game.level==Book.challenge(game.browsed_date,event).level,"Calendar run launches")
		game._suspend()
		game._menu_action("leave_arcade")
	for level in [49,58,34,33]:
		game.level = level
		game._reset("activity",1725)
		game.town.sync(game.model,1.0,false)
		var life = game.town.activity
		if level==49: check(not life.platform.is_empty(),"Train has a real platform")
		if level==58: check(not life.plaza.is_empty(),"Fans have a forecourt")
		if level==34: check(not life.crane.is_empty(),"Crane anchored to a building")
		if level==33: check(not life.harbor.is_empty(),"Launch anchored to a quay")
		life.local_hour = 12
		life.sync(game.town,game.model,false)
		check(life.open,"Lunch service")
		life.local_hour = 23
		life.sync(game.town,game.model,false)
		check(not life.open,"Late night closing")
	var path: String = game.save_path
	game.queue_free()
	await process_frame
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("Tour arcade: %d checks, %d failures"%[checks,failures])
	quit(int(failures>0))
