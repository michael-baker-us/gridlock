extends SceneTree
## Score version 3, Tour signal timing and pre-update records.
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func finish(model: Traffic, wait: int) -> void:
	var car := Traffic.Vehicle.new()
	car.lane = 0
	car.stopped_ticks = wait
	model._score_trip(car, 0)
	model._score_trip(car, 0)

func scores() -> void:
	var run := Traffic.new(1725, 0)
	for factor in [1,1,1,2,2,2,3,3,3,4,4]:
		run.tick += 1
		finish(run, 119)
		var events := run.take_events()
		check(events.size() == 1 and events[0].quick and events[0].value == 17 * factor, "Quick car scores once at the incoming tier")
	check(run.cleared == 11 and run.streak == 11 and run.multiplier() == 4, "Multiplier caps at four")
	for slow_first in [false, true]:
		var pair := Traffic.new()
		pair.streak = 6
		finish(pair, 120 if slow_first else 0)
		finish(pair, 0 if slow_first else 120)
		check(pair.score == 16 + 60 and pair.streak_points == 40, "At 2s only the late car loses the multiplier")
		check(pair.streak == 0 and pair.multiplier() == 1, "Mixed finishes break the streak in either order")
		pair.tick += 1
		finish(pair, 0)
		check(pair.score == 96 and pair.streak == 1, "Next tick starts a fresh streak")
	var convoy := Traffic.new()
	convoy.streak = 2
	finish(convoy, 0)
	finish(convoy, 0)
	check(convoy.score == 40 and convoy.multiplier() == 2, "Simultaneous finishes advance together")

func signals() -> void:
	for mode in range(3):
		var run := Traffic.new(1725, WorldTour.FIRST, mode, true)
		run.due.fill(999999)
		for lane in run.lanes:
			lane.clear()
		run.swipe(Traffic.NORTH)
		check(run.is_green(Traffic.SOUTH), "First green is immediate on both directions")
		var car := run._add_vehicle(1, 1, run.stop_for(1,0))
		run.swipe(Traffic.EAST)
		var duration: int = [0,15,33][mode]
		check(run.green_at == duration, "Change uses the selected traffic setting")
		if duration > 0:
			for t in range(duration - 1):
				run.step()
				run.swipe(Traffic.WEST)
			check(not run.is_green(Traffic.NORTH) and not run.is_green(Traffic.EAST) and not car.granted, "Neither axis admits during amber")
			run.step()
		check(car.granted and run.is_green(Traffic.WEST), "Repeating either direction leaves the same green deadline")
		if duration > 0:
			run.swipe(Traffic.NORTH)
			check(run.phase.pending == Traffic.NORTH and run.is_green(Traffic.EAST), "Early reversal waits for usable green")
			run.swipe(Traffic.WEST)
			check(run.phase.pending == -1 and car.granted, "Confirming green cancels the buffered reversal")
			run.swipe(Traffic.NORTH)
			while run.tick < run.phase.hold_until and not run.changing_phase():
				run.step()
			var deadline := run.green_at
			run.swipe(Traffic.WEST)
			check(run.green_at == deadline and run.phase.pending == Traffic.WEST, "A reversal never restarts amber")
			while run.tick < deadline: run.step()
			check(run.is_green(Traffic.NORTH), "Committed phase gets its green")
		var threshold := ceili(run.goal() * 2.0 / 3)
		run.cleared = threshold - 1
		check(not run.final_rush(), "No early rush")
		run.cleared += 1
		check(run.final_rush(), "Final third opens at the first whole car")
		var delay := run.director.next(0,run.tick).x
		run.director = ArrivalDirector.new(1725,run.lane_count(),run.level,mode)
		run._schedule(0)
		check(run.due[0] - run.tick == roundi(0.84 * delay), "Only upcoming regular arrivals speed up")
	var bonus := Traffic.new(1725,0,2,true)
	bonus.swipe(Traffic.NORTH)
	bonus.swipe(Traffic.EAST)
	check(bonus.is_green(Traffic.EAST) and not bonus.final_rush(), "Bonus road retains immediate greens")
	var single := Traffic.new(1725,21,2,false)
	single.swipe(Traffic.NORTH)
	single.swipe(Traffic.EAST)
	check(not single.changing_phase() and single.green_direction < 0, "Single Release does not change phases")

func migration() -> void:
	var config := ConfigFile.new()
	config.set_value("drives","score_version",2)
	config.set_value("drives","score_bests",{"21/2/1":720})
	config.set_value("drives","days",{"test":{"score_v2":231, "clear":true}})
	var records := DriveRecords.new()
	records.load_from(config)
	check(records.previous_best(21,2,true) == 720 and records.best(21,2,true) == 0, "Previous records stay separate")
	var model := Traffic.new(1725,21,2,true)
	model.completed = true
	model.score = 1500
	records.record_score(model)
	model.continuous_flow = false
	records.record_daily("test",model)
	var next := ConfigFile.new()
	records.save_to(next)
	records = DriveRecords.new()
	records.load_from(next)
	check(records.previous_best(21,2,true) == 720 and records.best(21,2,true) == 1500, "Both versions survive reload")
	check(records.classic_daily_best("test",false) == 231 and records.daily_best("test",false) == 1500 and records.stamp_count() == 1, "Daily history and stamp survive")

func _initialize() -> void:
	scores()
	signals()
	migration()
	print("Streaks and timing: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
