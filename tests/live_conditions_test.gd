extends SceneTree
## No external calls. Fixed responses, time boundaries, real menu input and scene swaps.
const Service = preload("res://scripts/live_conditions.gd")
const NOW := 1704067200 # 2024-01-01 00:00:00 UTC
var checks := 0
var failures := 0
var game: Node3D

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func response(at: int, code: int, offset: int) -> Dictionary:
	return {"utc_offset_seconds": offset, "current": {"time": at, "is_day": 1, "weather_code": code},
		"daily": {"sunrise": [at-3600], "sunset": [at+36000]}}

func parsing() -> void:
	for board in range(WorldTour.FIRST, Traffic.LEVEL_COUNT):
		var p: Vector2 = WorldTour.data(board).location
		var url := Service.url_for(board)
		check(url.contains("latitude=%.2f&longitude=%.2f" % [p.y,p.x]) and url.contains("timezone=auto"), "Course coordinates and local time zone")
	check(Service.url_for(0).is_empty(), "Fictional roads have no endpoint")
	var source := response(NOW, 61, 19800)
	var sample := Service.decode(JSON.stringify(source),NOW)
	check(Service.clock_at(sample,NOW) == "05:30", "Half-hour offset")
	sample.offset = -18000
	check(Service.clock_at(sample,NOW) == "19:00", "Previous date in New York")
	check(Service.light_at(sample, sample.rise - 1) == TownConditions.TimeOfDay.NIGHT, "Before sunrise")
	check(Service.light_at(sample, sample.rise) == TownConditions.TimeOfDay.MORNING, "Sunrise")
	check(Service.light_at(sample, sample.rise + 7200) == TownConditions.TimeOfDay.DAY, "Day")
	check(Service.light_at(sample, sample.setting - 3600) == TownConditions.TimeOfDay.SUNSET, "Last daylight hour")
	check(Service.light_at(sample, sample.setting) == TownConditions.TimeOfDay.NIGHT, "Sunset completed")
	for code in [0,1,2,3,45,48,51,53,55,56,57,61,63,65,66,67,71,73,75,77,80,81,82,85,86,95,96,99]:
		var expected := TownConditions.Weather.RAIN
		if code <= 1: expected = TownConditions.Weather.CLEAR
		elif code <= 3: expected = TownConditions.Weather.OVERCAST
		elif code <= 48: expected = TownConditions.Weather.FOG
		elif code in [71,73,75,77,85,86]: expected = TownConditions.Weather.SNOW
		check(Service.preset(code) == expected, "WMO %d" % code)
	for text in ["not json","[]","{}",'{"error":true}',JSON.stringify(response(NOW,42,0)),JSON.stringify(response(NOW,3,100000))]:
		check(Service.decode(text,NOW).is_empty(), "Reject incomplete, invalid and unrecognized data")
	check(Service.decode(JSON.stringify(source),NOW+900).is_empty(), "Old snapshot expires")
	check(Service.decode(JSON.stringify(source),NOW-3600).is_empty(), "Reject future sample")
	source.daily.sunrise = [null]
	source.daily.sunset = [null]
	check(Service.light_at(Service.decode(JSON.stringify(source),NOW),NOW)==TownConditions.TimeOfDay.DAY,"Daylight flag when solar events are missing")

func tap(action: String) -> void:
	var rect: Rect2 = game.hud.action_rect(action)
	check(rect.has_area(), "Visible action " + action)
	game._begin(rect.get_center(),0)
	game._end(0,false,rect.get_center())

func run() -> void:
	parsing()
	var path := "user://live-conditions-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = path
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.window_active = true
	game.sound_enabled = false
	game.haptics_enabled = false
	game.reduced_motion = true
	var service: Service = game.live
	check(not game.live_enabled and service.board == -1,"Existing profiles stay offline by default")
	var now := int(Time.get_unix_time_from_system())
	var city: int = game.level
	service._samples[city] = Service.decode(JSON.stringify(response(now,61,3600)),now)
	var original: Traffic = game.model
	var town: Town = game.town
	tap("settings")
	tap("conditions")
	tap("time_4")
	tap("weather_4")
	tap("live_city")
	check(game.live_enabled and service.board==city and not service.loading,"Cached city avoids a second request")
	check(town.time_of_day==TownConditions.TimeOfDay.MORNING and town.weather==TownConditions.Weather.RAIN and game.precipitation.visible,"Both live presets update the same town")
	check(game.hud.action_rect("city_source").has_area() and game.live_status().contains("local"),"Local clock and source are visible")
	game.live_enabled = false
	game._load()
	check(game.live_enabled and game.time_choice==4 and game.weather_choice==4,"Live and manual choices persist independently")
	tap("live_city")
	check(town.time_of_day==4 and town.weather==4 and service.board==-1,"Switching off restores saved choices")
	tap("live_city")
	tap("weather_1")
	check(not game.live_enabled and town.weather == 1 and town.time_of_day == 4, "Manual override exits Live")
	service._samples.clear()
	service._retry_after[city] = now + 60
	tap("live_city")
	check(not service.loading and game.live_status().begins_with("Unavailable") and town.weather==1,"Failed service leaves manual fallback usable")
	check(game.model == original and game.town == town and original.tick==0 and original.commands.is_empty(),"No game reset or gesture leakage")
	# A stale reply from a cancelled city cannot repaint the selected scene.
	game._resume()
	service._samples[23] = Service.decode(JSON.stringify(response(now,73,32400)),now)
	game._browse_title(1)
	check(service.loading and service._request==null, "Title browsing defers the network")
	game._browse_title(1)
	check(service.board==23 and not service.loading and game.town.weather==4,"Tokyo replaces pending Rio preview")
	var stale := HTTPRequest.new()
	service._done(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),JSON.stringify(response(now,0,0)).to_utf8_buffer(),stale,22)
	stale.free()
	check(game.town.weather==4 and not service._samples.has(22),"Discard late response")
	game._menu_action("play")
	for i in range(12): game._physics_process(Traffic.DT)
	var road: Traffic = game.model
	var pressure := road.pressure.duplicate(true)
	var tick := road.tick
	var commands := road.commands.duplicate()
	service._finish(Service.decode(JSON.stringify(response(now,45,32400)),now))
	check(game.town.weather==TownConditions.Weather.FOG and game.model == road and road.tick==tick and road.commands==commands and road.pressure==pressure,"In-flight arrival changes only presentation")
	game._suspend()
	game._start_special("canal",1725)
	check(service.board == -1 and not game.using_live() and game.live_enabled,"Special keeps Tour preference without city requests")
	game._end_special()
	check(game.model==road and game.suspended and game.town.weather==TownConditions.Weather.FOG,"Return restores live city and frozen run")
	game.browsed_date = "2026-12-24"
	var daily: Dictionary = game.records.tour_day(game.browsed_date)
	service._samples[daily.level] = Service.decode(JSON.stringify(response(now,3,0)),now)
	game._start_daily(true)
	check(game.level == daily.level and game.town.weather==TownConditions.Weather.OVERCAST,"Daily uses its own destination")
	game._leave_daily()
	check(game.model == road and game.town.weather==TownConditions.Weather.FOG,"Daily return restores correct city")
	game._select_level(0)
	check(not game.using_live() and service.board==-1 and game.town.weather==1,"Bonus uses ordinary settings")
	game.queue_free()
	await process_frame
	for filename in [path,path+".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(filename))
	print("Live conditions: %d checks, %d failures" % [checks,failures])
	quit(int(failures>0))
