extends SceneTree
## Isolated local profile and real paused road, including pending signals.
var failures := 0
var checks := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func expanded_passport() -> void:
	var stamps := {}
	var book := DriveRecords.Passport.new()
	var regions := DriveRecords.Passport.REGIONS
	var pages := DriveRecords.Passport.pages()
	var seen := {}
	for region in regions.values():
		for board in region:
			check(not seen.has(board) and WorldTour.contains(board), "Each stop belongs to exactly one region")
			seen[board] = true
			var start := DriveRecords.Passport.page_for(board)
			check(start in pages and region.find(board)-region.find(start) in range(4), "Passport page includes this stop")
			if board < 69: stamps[str(board)] = true
	check(seen.size() == WorldTour.COUNT, "All destinations have passport pages")
	var config := ConfigFile.new()
	book.load_from(config,stamps)
	book.save_to(config)
	book.load_from(config,{})
	for index in regions.size():
		check(book.unlocked(index), "Keep earned regional vehicles after upgrade and reload")
	var fresh := ConfigFile.new()
	DriveRecords.Passport.new().save_to(fresh)
	book.load_from(fresh,stamps)
	for index in regions.size():
		check(not book.unlocked(index), "New players collect the entire expanded region")
	for board in seen: stamps[str(board)] = true
	book.load_from(fresh,stamps)
	for index in regions.size():
		check(book.unlocked(index), "Completing the new region earns its vehicle")

func catalogue() -> void:
	expanded_passport()
	var records := DriveRecords.new()
	var stops := {}
	for offset in range(WorldTour.COUNT):
		var date := Time.get_date_string_from_unix_time(1767225600 + offset * 86400)
		var daily := records.tour_day(date)
		check(daily == records.tour_day(date) and daily.version == 1, "Pinned calendar entry")
		stops[daily.level] = true
	check(stops.size() == WorldTour.COUNT, "One complete rotation before repeating")
	for board in range(WorldTour.FIRST, Traffic.LEVEL_COUNT):
		var data := WorldTour.data(board)
		check(data.name == Traffic.LEVEL_NAMES[board] and data.goal == Traffic.GOALS[board] and data.points.size() == Traffic.CROSSING_COUNTS[board] and data.rate == ArrivalDirector.BASE_INTERVALS[board], "Stable city metadata")
		check(not data.tip.is_empty() and data.gold.size() == 6 and data.gold.min() > 0, "All six records have targets")
		var road := Traffic.new(1725, board, 2, true)
		road.set(data.skill, data.target)
		road.completed = true
		road.score = DriveRecords.gold(board, 2, true)
		records.record_clear(road)
		records.record_score(road)
		check(records.marks(board, 2, true) == [true,true,true,true], "Four marks at exact goal")
		check(records.marks(board, 2, false) == [true,true,false,true], "Gold is control-specific")
		road.score = 1
		road.set(data.skill, 0)
		records.record_clear(road)
		records.record_score(road)
		check(records.marks(board, 2, true).count(true) == 4, "Lower replays retain awards")
	var config := ConfigFile.new()
	records.save_to(config)
	var loaded := DriveRecords.new()
	loaded.load_from(config)
	check(loaded.marks(23,2,true).count(true) == 4, "Postcards survive migration")
	check(loaded.next_task(21,2,true,false) == -1, "Finished passport")
	var city := records.tour_day("2026-01-02")
	var daily_model := Traffic.new(city.seed,city.level,0,true)
	daily_model.completed = true
	daily_model.score = 700
	records.record_daily("tour/2026-01-02", daily_model)
	check(records.tour_week("2026-01-04") == [false,false,false,false,true,false,false], "Missed days leave earned stamps intact")
	check(records.stamp_count() == 0 and records.daily_best("tour/2026-01-02",false)==0, "Legacy stamps and Single records stay separate")

func paired() -> void:
	for board in [0, 21, 23, 25, 55]:
		var a := Traffic.new(1725, board, 2, true)
		var b := Traffic.new(1725, board, 2, true)
		var same := true
		for tick in range(1050):
			if tick % 39 == 0:
				var axis := (tick / 39) % 2
				a.swipe(axis)
				b.swipe(axis)
			if tick % 3 == 0:
				var selected := b.phase.pending if b.phase.pending >= 0 else b.green_direction
				b.swipe(Traffic.OPPOSITE[selected])
			a.step()
			b.step()
			same = same and a.take_events() == b.take_events() and a.pressure == b.pressure and a.score == b.score and a.cleared == b.cleared
			for lane in range(a.lane_count()):
				same = same and a.lanes[lane].size() == b.lanes[lane].size()
				if not same: break
				for i in range(a.lanes[lane].size()):
					same = same and a.lanes[lane][i].front == b.lanes[lane][i].front
			if a.completed or a.overloaded: break
		check(same and b.commands.size()>a.commands.size(), "Opposite heading repeats have no effect on board %d" % board)

func run() -> void:
	catalogue()
	paired()
	var game = load("res://scenes/main.tscn").instantiate()
	var path := "user://cards-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
	game.save_path = path
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.window_active = true
	game.sound_enabled = false
	game.haptics_enabled = false
	var home: Traffic = game.model
	game._open_menu("tour")
	game._menu_action("postcards")
	game._menu_action("unvisited")
	check(game.hud.menus.tour_map.selected != home.level, "One tap reaches another unvisited stop")
	game.browsed_date = "2026-12-31"
	game._menu_action("tour_daily")
	check(game.daily_date == "tour/2026-12-31" and game.difficulty == 0, "Daily uses the date shown")
	game._leave_daily()
	check(game.at_title and not game.suspended and home == game.model and home.commands.is_empty(), "Return to title without input")
	game._menu_action("play")
	check(home.started and home.commands.size()==1 and home.is_green(Traffic.SOUTH), "Play and swipe open the same green")
	game.level = 23
	game.difficulty = 2
	game._reset("test",1725)
	var road: Traffic = game.model
	for i in range(670):
		if i % 45 == 0:
			var dir := GapPolicy.choose(road)
			if dir >= 0: game._attempt(dir,"test")
		game._physics_process(Traffic.DT)
	check(road.local_gates[0].state == Traffic.CLOSED and game.learned_directions == 15 and road.score > 0, "Real walk with both deferred and initial greens learned")
	var first := road.green_direction
	game._attempt(1 if Traffic.same_phase(first, 0) else 0,"test")
	game._attempt(first, "test")
	game._suspend()
	var state := [road.tick,road.phase.pending,road.green_at,road.score,road.streak,road.local_gates[0].deadline,game.town,game.weather_clock,game.best_batch]
	game.replay_result = {"score": 10, "cleared": 2, "wait_ticks": 0}
	game._open_menu("tour")
	game._start_daily(true)
	var seed_value: int = game.model.seed_value
	game._reset("retry")
	check(game.model.seed_value == seed_value and game.model != road, "Daily retry is independent")
	game._suspend()
	game._leave_daily()
	game._physics_process(Traffic.DT)
	check(game.suspended and game.model == road and road.phase.pending >= 0 and game.replay_result.score == 10, "Restore paused model, replay and buffered reversal")
	check(state == [road.tick,road.phase.pending,road.green_at,road.score,road.streak,road.local_gates[0].deadline,game.town,game.weather_clock,game.best_batch], "No time, gate, signal, camera or score drift")
	game._resume()
	for i in range(3600):
		game._physics_process(Traffic.DT)
		if game.is_terminal(): break
	check(game.is_terminal() and not game.previous_result.completed, "A failed run is a comparison")
	game._open_menu("tour")
	game._start_daily(true)
	game._leave_daily()
	check(not game.suspended and game.is_terminal() and road == game.model and game.previous_result.score == road.score, "Return to Results retains failed attempt")
	game._save()
	game._save()
	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("[player]\nbroken={")
	broken.close()
	check(game._read_save().get_value("settings","difficulty") == 2, "Last known good survives parse error")
	game._save()
	check(game._valid_save(path) != null and game._valid_save(path+".bak") != null, "Recovery keeps an intact backup")
	game.queue_free()
	await process_frame
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with(path.get_file()): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://"+file))
	print("Tour progress: %d checks, %d failures" % [checks, failures])
	quit(int(failures>0))
