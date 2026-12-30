extends Node3D

var save_path := "user://gridlock.cfg"
const SWIPE := 24.0
enum TitleGesture { PENDING, BROWSE, START, IGNORE }
const COS_35 := 0.819152
const CARDINALS := [Vector2.UP, Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]
const BEST_KEYS := ["level_bests", "busy_bests", "rush_hour_bests"]
const FLOW_BEST_KEYS := ["flow_level_bests", "flow_busy_bests", "flow_rush_hour_bests"]
var model: Traffic
var special: SpecialShift
var special_town: SpecialTown
var requested_special := ""
var special_mode := 0
var special_best := 0
var special_prior: Dictionary = {}
var special_previous: Dictionary = {}
var special_feedback := ""
var special_feedback_until := 0
var special_log_open := false
var town: Town
var hud: StreetHUD
var audio: GameAudio
var best := 0
var starting_best := 0
var level := WorldTour.FIRST
var tour_stop := WorldTour.FIRST
var bonus_stop := 0
var available_levels: Array[int] = LevelRoute.initial_access()
var level_bests: Array[int] = []
var busy_bests: Array[int] = []
var rush_hour_bests: Array[int] = []
var flow_level_bests: Array[int] = []
var flow_busy_bests: Array[int] = []
var flow_rush_hour_bests: Array[int] = []
var learned_directions := 0
var learned_multi := false
var learned_roundabout := false
var save_dirty := false
var last_save_ms := 0
var previous_result: Dictionary = {}
var replay_result: Dictionary = {}
var score_pulse := 0.0
var last_haptic_ms := -1000
var sound_enabled := true
var haptics_enabled := true
var reduced_motion := false
var difficulty: int = ArrivalDirector.Difficulty.NORMAL
var continuous_flow := true
var queue_overload := true
var requested_flow := -1
const LiveConditions = preload("res://scripts/live_conditions.gd")
var live := LiveConditions.new()
var live_enabled := false
var live_minute := -1
var time_choice := TownConditions.TimeOfDay.AUTO
var weather_choice := TownConditions.Weather.AUTO
var requested_time := -1
var requested_weather := -1
var precipitation: ColorRect
var precipitation_material: ShaderMaterial
var weather_clock := 0.0
var suspended := false
var direct_run := false
var at_title := false
var inspect_result := false
var focus_action := ""
var preview_direction := -1
var finger := -2
var origin := Vector2.ZERO
var committed := false
var ring_pulses: Array[float] = []
var ring_kinds: Array[String] = []
var last_batch := 0
var batch_pulse := 0.0
var run_seed := 1701
var window_active := true
var quitting := false
var resetting := false
var playtest: PlaytestSession
var stress: StressRun
var title_gesture := TitleGesture.PENDING
var touch_started_suspended := false
var touch_started_overlay := false
var menu_gesture_cancelled := false
var menu_drag_offset := 0.0
var touch_started_map := false
var map_drag_center := Vector2.ZERO
var touch_preview := false
var preview_yaw := 0.0
var menu_dismiss_drag := false
var touch_started_result := false
var touch_moved := false
var requested_level := -1
var records := DriveRecords.new()
const Passport = DriveRecords.Passport
const Replay = preload("res://scripts/tour_replay.gd")
var film := Replay.new()
var arcade := {}
var preview: Traffic
var preview_elapsed := 0.0
var score_display := 0.0
var record_pulse := 0.0
var ghost: Array = []
var trial_page := 0
var carry := 0
var total_cars := 0
var total_nonstop := 0
var recovery_best := 0
var leg := 0
# Let requestAnimationFrame pace active Web frames. A second 60 FPS timer
# can miss a refresh when the browser callback arrives slightly early.
var active_fps := 0 if OS.has_feature("web") else 60
var render_budget := preload("res://scripts/render_budget.gd").new() if OS.has_feature("web") or OS.has_feature("mobile") else null
var traffic_clock := preload("res://scripts/traffic_clock.gd").new()
var slow_ticks := 0
var pullback := 0.0
var card_status := ""
var passport_page := WorldTour.FIRST
var mission_page := 0
var starting_nonstop := -1
var starting_clear := false
var mastery_enabled := true
var returning_profile := ""
var daily_date := ""
var ordinary_level := 0
var ordinary_difficulty := 0
var suspended_road := {}
var loss_hold := 0.0
var last_grant_phase := -1
var phase_crossings := {}
const ROAD_STATE := [
	"film", "score_display", "ghost", "record_pulse", "preview", "preview_elapsed", "slow_ticks", "pullback",
	"level", "difficulty", "continuous_flow", "model", "town", "at_title", "inspect_result",
	"best", "starting_best", "starting_clear", "starting_nonstop", "celebrated_best",
	"previous_result", "replay_result", "weather_clock", "ring_pulses", "ring_kinds",
	"last_batch", "best_batch", "batch_pulse", "score_pulse",
	"feedback_time", "feedback_text", "feedback_direction",
	"feedback_warning", "feedback_crossing", "last_grant_phase", "phase_crossings"
]
var browsed_date := ""
var menu := "pause"
var menu_page := 0
var tour_page := LevelRoute.CHAPTERS.size()
var pending_difficulty := 0
var pending_flow := false
var pending_overload := true
var tap_action := ""
var feedback_text := ""
var feedback_time := 0.0
var feedback_direction := -1
var feedback_warning := false
var feedback_crossing := -1
var best_batch := 0
var celebrated_best := false

func _ready() -> void:
	var setup_started := Time.get_ticks_msec()
	for records in [level_bests, busy_bests, rush_hour_bests, flow_level_bests, flow_busy_bests, flow_rush_hour_bests]:
		records.resize(Traffic.LEVEL_COUNT)
		records.fill(0)
	_configure_run()
	_fit_browser()
	get_tree().auto_accept_quit = false
	_load()
	add_child(live)
	live.changed.connect(_apply_conditions)
	if requested_time >= 0 or requested_weather >= 0:
		live_enabled = false
	if requested_flow >= 0:
		continuous_flow = requested_flow == 1
	if requested_time >= 0:
		time_choice = requested_time
	if requested_weather >= 0:
		weather_choice = requested_weather
	if requested_level >= 0:
		level = requested_level
		_unlock_level(level)
	if playtest != null and returning_profile.is_empty():
		records = DriveRecords.new()
		for records in [level_bests, busy_bests, rush_hour_bests, flow_level_bests, flow_busy_bests, flow_rush_hour_bests]:
			records.fill(0)
		learned_directions = 0
		learned_multi = false
		learned_roundabout = false
	var layer := CanvasLayer.new()
	add_child(layer)
	precipitation = ColorRect.new()
	precipitation.name = "Precipitation"
	precipitation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	precipitation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	precipitation_material = ShaderMaterial.new()
	precipitation_material.shader = preload("res://assets/shaders/precipitation.gdshader")
	precipitation.material = precipitation_material
	precipitation.visible = false
	layer.add_child(precipitation)
	hud = StreetHUD.new()
	hud.game = self
	layer.add_child(hud)
	audio = GameAudio.new()
	add_child(audio)
	at_title = not direct_run and stress == null and playtest == null and requested_level < 0 and requested_special.is_empty()
	if at_title:
		# Daily and bonus drives never replace the tour on the next launch.
		level = tour_stop
	Engine.max_fps = active_fps
	_reset()
	if requested_special in SpecialShift.KEYS and stress == null:
		_start_special(requested_special, model.seed_value)
	_update_safe_area()
	get_viewport().size_changed.connect(_viewport_changed)
	call_deferred("_update_safe_area")
	if OS.has_feature("web"):
		RenderingServer.frame_post_draw.connect(_browser_ready, CONNECT_ONE_SHOT)
	if stress != null:
		# A focus notification can arrive before command-line options are read.
		# The explicit benchmark must start even when its window opens behind
		# another window.
		window_active = true
		suspended = false
		set_process(true)
		set_physics_process(true)
		stress.board_ready(Time.get_ticks_msec() - setup_started)

func _configure_run() -> void:
	var layout := ""
	var seed_set := false
	var stress_seconds := 0
	var report_path := "user://gridlock-stress-%d.json" % OS.get_process_id()
	for argument in OS.get_cmdline_user_args():
		if argument == "--direct-run":
			direct_run = true
		elif argument.begins_with("--playtest="):
			layout = argument.trim_prefix("--playtest=")
		elif argument.begins_with("--returning-profile="):
			var profile := argument.trim_prefix("--returning-profile=")
			if profile.is_valid_identifier():
				returning_profile = profile
		elif argument == "--hide-mastery":
			mastery_enabled = false
		elif argument.begins_with("--special="):
			requested_special = argument.trim_prefix("--special=")
		elif argument.begins_with("--level="):
			var value := argument.trim_prefix("--level=")
			if value.is_valid_int():
				requested_level = clampi(value.to_int() - 1, 0, Traffic.LEVEL_COUNT - 1)
		elif argument.begins_with("--stress-seconds="):
			var value := argument.trim_prefix("--stress-seconds=")
			if value.is_valid_int():
				stress_seconds = clampi(value.to_int(), 1, 3600)
		elif argument == "--continuous-flow":
			requested_flow = 1
		elif argument == "--single-release":
			requested_flow = 0
		elif argument.begins_with("--time-of-day="):
			requested_time = TownConditions.TIME_NAMES.find(argument.trim_prefix("--time-of-day=").capitalize())
		elif argument.begins_with("--weather="):
			requested_weather = TownConditions.WEATHER_NAMES.find(argument.trim_prefix("--weather=").capitalize())
		elif argument.begins_with("--stress-report="):
			report_path = argument.trim_prefix("--stress-report=")
		elif argument.begins_with("--seed="):
			var value := argument.trim_prefix("--seed=")
			if value.is_valid_int():
				run_seed = clampi(value.to_int(), 0, 2147483647)
				seed_set = true
	if stress_seconds > 0:
		stress = StressRun.new(stress_seconds, report_path)
		requested_level = Traffic.ORIGINAL_LEVEL_COUNT - 1 if requested_level < 0 else requested_level
		save_path = "user://gridlock-stress-%d.cfg" % OS.get_process_id()
		return
	if layout == "single" or layout == "linked" or layout == "global":
		if returning_profile.is_empty():
			requested_level = 0 if layout == "single" else (1 if layout == "linked" else maxi(0, requested_level))
			save_path = "user://gridlock-playtest-%s-%d.cfg" % [layout, OS.get_process_id()]
		else:
			save_path = "user://gridlock-returning-%s.cfg" % returning_profile
		playtest = PlaytestSession.new(layout, "", mastery_enabled)
	elif not requested_special.is_empty():
		save_path = "user://gridlock-special-preview.cfg"
	elif requested_level >= 0:
		save_path = "user://gridlock-preview-level-%d.cfg" % requested_level
	if not seed_set and playtest == null:
		var generator := RandomNumberGenerator.new()
		generator.randomize()
		run_seed = generator.randi_range(1, 2147483647)

func _reset(reason: String = "launch", seed_override: int = -1, title_step := 0) -> void:
	if resetting:
		return
	resetting = true
	inspect_result = false
	if save_dirty:
		_save()
	if playtest != null and model != null:
		playtest.end_run(model, "restart")
		playtest.capture_choice()
	var rebuild := town == null or model == null or model.level != level
	var seed := run_seed if seed_override < 0 else seed_override
	if not daily_date.is_empty():
		seed = int(records.days[daily_date]["seed"])
	elif seed_override < 0:
		run_seed += 1
	var kind: String = arcade.get("kind","")
	if not arcade.is_empty(): seed = int(arcade.seed)+leg*3571
	var next_model := Traffic.new(seed, level, difficulty, continuous_flow, queue_overload and kind!="endless",kind,leg)
	next_model.city.regional_ride = records.book.ride(level)
	next_model.city.seasonal_color = records.book.theme
	preview = null
	preview_elapsed = 0.0
	score_display = carry
	record_pulse = 0.0
	ghost = records.book.ghosts.get(Passport.ladder(next_model,""),[]) if not detour() else []
	if kind in ["endless","week"] and leg > 0:
		next_model.streak = model.streak
		next_model.longest_streak = model.longest_streak
	film = Replay.new()
	slow_ticks = 0
	pullback = 0.0
	card_status = ""
	records.queue_overload = next_model.queue_overload
	var conditions := _conditions_for(seed)
	var selected_time := conditions.x
	var selected_weather := conditions.y
	if rebuild:
		# Resource loading can service queued drawing callbacks. Keep the old
		# model, camera and HUD consistent until the new town is ready.
		var next_town := Town.new()
		next_town.board = next_model
		next_town.time_of_day = selected_time
		next_town.weather = selected_weather
		add_child(next_town)
		if title_step != 0 and not reduced_motion:
			hud.motion.slide_town(town, next_town, title_step)
		elif town != null:
			remove_child(town)
			town.queue_free()
		town = next_town
	else:
		town.clear_vehicles()
		town.board = next_model
		town.set_conditions(selected_time, selected_weather)
	model = next_model
	town.road_arrows.visible = true
	weather_clock = 0.0
	_update_precipitation()
	best = records.best(level, difficulty, continuous_flow) if daily_date.is_empty() else records.daily_best(daily_date, continuous_flow)
	if previous_result.get("key", []) != _result_key():
		previous_result.clear()
	replay_result = previous_result.duplicate()
	if not arcade.is_empty():
		var ranks: Array = records.book.ranks.get(Passport.ladder(model,arcade.id),[])
		best = 0 if ranks.is_empty() else ranks[0][0]
	starting_best = best
	starting_nonstop = records.nonstop_best(level, difficulty, continuous_flow) if daily_date.is_empty() else records.daily_nonstop(daily_date, continuous_flow)
	starting_clear = records.has_clear(level) if daily_date.is_empty() else records.daily_cleared(daily_date, continuous_flow)
	loss_hold = 0.0
	last_grant_phase = -1
	phase_crossings.clear()
	best_batch = 0
	celebrated_best = false
	feedback_time = 0.0
	ring_pulses.resize(model.crossing_count())
	ring_pulses.fill(0.0)
	ring_kinds.resize(model.crossing_count())
	ring_kinds.fill("")
	last_batch = 0
	batch_pulse = 0.0
	score_pulse = 0.0
	_local_business_hours()
	town.sync(model, 1.0, reduced_motion)
	resetting = false
	live.select(level if using_live() else -1, at_title)
	_update_safe_area()
	Town.prefetch_scenery(LevelRoute.next_board(level))
	if playtest != null:
		playtest.begin_run(model, reason, daily_date)
		if suspended:
			playtest.mark(model, "pause")

func _result_key() -> Array:
	return [model.level, model.seed_value, model.difficulty, model.continuous_flow, model.queue_overload, contest_id(), Traffic.SCORE_VERSION]

func classic_best() -> int:
	if not daily_date.is_empty():
		return records.classic_daily_best(daily_date, continuous_flow)
	var previous := records.previous_best(level, difficulty, continuous_flow)
	return previous if previous > 0 else _bests_for(difficulty, continuous_flow)[level]

func _bests_for(mode: int, flow: bool = false) -> Array[int]:
	if flow:
		match mode:
			ArrivalDirector.Difficulty.BUSY:
				return flow_busy_bests
			ArrivalDirector.Difficulty.RUSH_HOUR:
				return flow_rush_hour_bests
		return flow_level_bests
	match mode:
		ArrivalDirector.Difficulty.BUSY:
			return busy_bests
		ArrivalDirector.Difficulty.RUSH_HOUR:
			return rush_hour_bests
	return level_bests

# Always parse into a fresh object. A failed parse can leave partial sections.
func _valid_save(path: String) -> ConfigFile:
	if FileAccess.file_exists(path):
		var data := ConfigFile.new()
		if data.parse(FileAccess.get_file_as_string(path)) == OK and (data.has_section("player") or data.has_section("settings") or data.has_section("drives")):
			return data
	return null

func _read_save() -> ConfigFile:
	var data := _valid_save(save_path)
	return data if data != null else _valid_save(save_path + ".bak")

func _load() -> void:
	var config := _read_save()
	# Read the browser preference only until a player has saved a choice.
	var loaded := config != null
	if not loaded: config = ConfigFile.new()
	if OS.has_feature("web") and not config.has_section_key("settings","reduced_motion"):
		var browser := JavaScriptBridge.get_interface("window")
		if browser != null:
			reduced_motion = bool(browser.matchMedia("(prefers-reduced-motion: reduce)").matches)
	if not loaded: return
	for flow in [false, true]:
		var keys: Array = FLOW_BEST_KEYS if flow else BEST_KEYS
		for mode in range(keys.size()):
			var records := _bests_for(mode, flow)
			records.fill(0)
			var stored: Variant = config.get_value("player", keys[mode], [])
			if stored is Array:
				for i in range(mini(stored.size(), Traffic.LEVEL_COUNT)):
					if stored[i] is int:
						records[i] = maxi(0, stored[i])
	records.load_from(config)
	_load_access(config)
	var selected: Variant = config.get_value("player", "selected_level", 0)
	level = selected if selected is int and level_available(selected) else 0
	# Older profiles have only selected_level. Keep it in its own section.
	var tour: Variant = config.get_value("player", "tour_stop", level)
	var bonus: Variant = config.get_value("player", "bonus_stop", level)
	tour_stop = tour if tour is int and WorldTour.contains(tour) else WorldTour.FIRST
	bonus_stop = bonus if bonus is int and level_available(bonus) and not WorldTour.contains(bonus) else 0
	var stored_sound: Variant = config.get_value("settings", "sound", true)
	var stored_haptics: Variant = config.get_value("settings", "haptics", true)
	var stored_motion: Variant = config.get_value("settings", "reduced_motion", reduced_motion)
	var stored_difficulty: Variant = config.get_value("settings", "difficulty", ArrivalDirector.Difficulty.NORMAL)
	var stored_flow: Variant = config.get_value("settings", "continuous_flow", true)
	var stored_overload: Variant = config.get_value("settings", "queue_overload", true)
	var stored_live: Variant = config.get_value("settings", "live_city", false)
	live_enabled = stored_live is bool and stored_live
	var stored_time: Variant = config.get_value("settings", "time_of_day", TownConditions.TimeOfDay.AUTO)
	var stored_weather: Variant = config.get_value("settings", "weather", TownConditions.Weather.AUTO)
	var stored_directions: Variant = config.get_value("player", "global_directions", 0)
	var stored_multi: Variant = config.get_value("player", "learned_multi", false)
	var stored_roundabout: Variant = config.get_value("player", "learned_roundabout", false)
	sound_enabled = stored_sound if stored_sound is bool else true
	haptics_enabled = stored_haptics if stored_haptics is bool else true
	reduced_motion = stored_motion if stored_motion is bool else false
	difficulty = clampi(stored_difficulty, ArrivalDirector.Difficulty.NORMAL, ArrivalDirector.Difficulty.RUSH_HOUR) if stored_difficulty is int else ArrivalDirector.Difficulty.NORMAL
	continuous_flow = stored_flow if stored_flow is bool else true
	queue_overload = stored_overload if stored_overload is bool else true
	time_choice = stored_time if stored_time is int and stored_time >= 0 and stored_time < TownConditions.TIME_NAMES.size() else TownConditions.TimeOfDay.AUTO
	weather_choice = stored_weather if stored_weather is int and stored_weather >= 0 and stored_weather < TownConditions.WEATHER_NAMES.size() else TownConditions.Weather.AUTO
	learned_directions = clampi(stored_directions, 0, 15) if stored_directions is int else 0
	learned_multi = stored_multi if stored_multi is bool else false
	learned_roundabout = stored_roundabout if stored_roundabout is bool else false

func _save() -> void:
	var good := _valid_save(save_path)
	var config := good if good != null else _valid_save(save_path + ".bak")
	if config == null:
		config = ConfigFile.new()
	var path := ProjectSettings.globalize_path(save_path)
	# Preserve damaged bytes, including on the first launch without a backup.
	if good == null and FileAccess.file_exists(save_path):
		var damaged := path + ".damaged-%d" % Time.get_unix_time_from_system()
		if DirAccess.copy_absolute(path, damaged) != OK:
			push_warning("Could not preserve damaged save")
			return
		push_warning("Recovered profile. Original preserved at " + damaged)
	for mode in range(BEST_KEYS.size()):
		config.set_value("player", BEST_KEYS[mode], _bests_for(mode))
		config.set_value("player", FLOW_BEST_KEYS[mode], _bests_for(mode, true))
	config.set_value("player", "route_version", LevelRoute.SAVE_VERSION)
	config.set_value("player", "available_levels", available_levels)
	records.save_to(config)
	var current := level if not detour() else ordinary_level
	if WorldTour.contains(current):
		tour_stop = current
	else:
		bonus_stop = current
	config.set_value("player", "selected_level", current)
	config.set_value("player", "tour_stop", tour_stop)
	config.set_value("player", "bonus_stop", bonus_stop)
	config.set_value("player", "global_directions", learned_directions)
	config.set_value("player", "learned_multi", learned_multi)
	config.set_value("player", "learned_roundabout", learned_roundabout)
	config.set_value("settings", "sound", sound_enabled)
	config.set_value("settings", "haptics", haptics_enabled)
	config.set_value("settings", "reduced_motion", reduced_motion)
	config.set_value("settings", "difficulty", difficulty if not detour() else ordinary_difficulty)
	config.set_value("settings", "continuous_flow", continuous_flow)
	config.set_value("settings", "queue_overload", queue_overload)
	config.set_value("settings", "live_city", live_enabled)
	config.set_value("settings", "time_of_day", time_choice)
	config.set_value("settings", "weather", weather_choice)
	var temporary := save_path + ".%d.tmp" % OS.get_process_id()
	var error := config.save(temporary)
	if error == OK:
		var tmp := ProjectSettings.globalize_path(temporary)
		if good != null or _valid_save(save_path + ".bak") == null:
			error = DirAccess.copy_absolute(path if good != null else tmp, tmp + ".bak")
			if error == OK: error = DirAccess.rename_absolute(tmp + ".bak", path + ".bak")
		if error == OK: error = DirAccess.rename_absolute(tmp, path)
	if error != OK:
		push_warning("Could not save Gridlock settings: %s" % error_string(error))
		save_dirty = true
	else:
		save_dirty = false
	last_save_ms = Time.get_ticks_msec()

func _update_safe_area() -> void:
	if hud == null or town == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	if render_budget:
		render_budget.resize(get_window())
	# The Web shell already insets the frame on all four sides.
	if OS.has_feature("mobile") and not OS.has_feature("web"):
		var safe := DisplayServer.get_display_safe_area()
		var window := DisplayServer.window_get_size()
		if window.y > 0:
			hud.safe_top = maxf(16, safe.position.y * viewport_size.y / window.y)
			hud.safe_bottom = maxf(16, (window.y - safe.end.y) * viewport_size.y / window.y)
	if viewport_size.x > 0 and viewport_size.y > 0:
		if precipitation_material != null:
			precipitation_material.set_shader_parameter("viewport_size", viewport_size)
		var top := hud.safe_top + StreetLayout.top_margin(get_viewport())
		var bottom := hud.safe_bottom + StreetLayout.bottom_margin()
		if special != null:
			special_town.fit_special(viewport_size, top + 16.0, bottom + 18.0)
		else:
			town.fit_board(viewport_size, top, bottom)
			if loss_hold > 0 and pullback > 0:
				pullback = town.camera.size
		hud.queue_redraw()

func _browser_ready() -> void:
	# Download completion precedes the first rendered town.
	var browser := JavaScriptBridge.get_interface("window")
	if browser != null and browser.gridlockReady != null:
		browser.gridlockReady()

func _fit_browser() -> void:
	if not OS.has_feature("web"): return
	var browser := JavaScriptBridge.get_interface("window")
	if browser == null: return
	var css_size := Vector2i(int(browser.innerWidth), int(browser.innerHeight))
	if css_size.x < 1 or css_size.y < 1: return
	var window := get_window()
	StreetLayout.web_pixel_ratio = float(window.size.y) / css_size.y
	var canvas := StreetLayout.web_canvas(css_size)
	if window.content_scale_size != canvas:
		window.content_scale_size = canvas

func _viewport_changed() -> void:
	_fit_browser()
	_cancel_touch()
	if at_title:
		hud.motion.finish_browse()
	_update_safe_area()

func is_terminal() -> bool:
	return special.terminal() if special != null else model.completed or model.failed_lane >= 0

func _physics_process(_delta: float) -> void:
	if resetting or model == null or suspended or at_title or not window_active:
		return
	if special != null:
		_special_tick()
		return
	if stress != null:
		var direction := stress.command(model)
		if direction >= 0:
			_attempt(direction, "stress")
	if is_terminal(): return
	if slow_ticks > 0:
		slow_ticks -= 1
		if slow_ticks%2: return
	var first_max := model.longest_streak < Traffic.CARS_PER_TIER * (Traffic.MAX_MULTIPLIER - 1)
	model.step()
	film.capture(model)
	if first_max and model.multiplier() == Traffic.MAX_MULTIPLIER:
		_cue("bonus")
	if not model.started and model.start_delay % 60 == 0:
		hud.queue_redraw()
	var terminal := false
	for event in model.take_events():
		var kind: String = event.kind
		if stress != null:
			stress.record_event(model, event)
		if playtest != null:
			playtest.event(model, event)
		if kind == "city_bonus" and event.label != "Chain":
			_cue("bonus")
			score_pulse = 0.24
			if event.label == "Recovery" and not reduced_motion: slow_ticks = 36
		if kind == "warning" or kind == "backup" or kind == "gate_warning" or kind == "queue_alert":
			_feedback("warning", int(event.crossing))
		elif kind == "release":
			var old := learned_directions
			learned_directions |= 1 << int(event.direction)
			if model.continuous_flow:
				learned_directions |= 1 << Traffic.OPPOSITE[event.direction]
				if event.phase != last_grant_phase:
					last_grant_phase = event.phase
					phase_crossings.clear()
				if not phase_crossings.has(event.crossing):
					phase_crossings[event.crossing] = true
					var count := phase_crossings.size()
					best_batch = maxi(best_batch, count)
					if count >= 2 and not learned_multi:
						learned_multi = true
						save_dirty = true
					if event.automatic and not event.following and event.tick - event.requested <= 120:
						last_batch = count
						batch_pulse = 1.0
						if count <= 2: _cue("release" if count == 1 else "catch")
			if old != learned_directions: save_dirty = true
			if event.crossing == model.roundabout and not learned_roundabout:
				learned_roundabout = true
				save_dirty = true
			if event.get("saved_queue", false):
				ring_pulses[event.crossing] = 1.0
				ring_kinds[event.crossing] = "saved"
				if feedback_text != "Queue saved" or feedback_time <= 0:
					_cue("bonus")
				_show_feedback("Queue saved", event.direction, false, event.crossing)
			elif event.get("automatic", false) and not event.get("following", false):
				ring_pulses[event.crossing] = 1.0
				ring_kinds[event.crossing] = "release"
		elif kind == "gate_open":
			if model.local_gate(event.crossing) != null:
				_feedback("release", event.crossing)
			else:
				for crossing in model.gate_crossings:
					_feedback("release", crossing)
		elif kind == "escort" and event.nonstop:
			_show_feedback("Police escort complete", -1)
		elif kind == "tow":
			_show_feedback("Tow arrived · reopening sooner", -1)
		elif kind == "loss":
			loss_hold = 0.0 if reduced_motion else (0.48 if model.overloaded else 0.85)
			if model.overloaded:
				ring_pulses[event.crossing] = 1.0
				ring_kinds[event.crossing] = "loss"
			else:
				ring_pulses.fill(1.0)
				ring_kinds.fill("loss")
				if not reduced_motion: pullback = town.camera.size
			_cue("loss")
			hud.queue_redraw()
		elif kind == "score":
			score_pulse = 0.24
			if mastery_enabled and event.get("nonstop", false):
				ring_pulses[event.crossing] = 1.0
				ring_kinds[event.crossing] = "nonstop"
				if feedback_time <= 0 or (not feedback_warning and last_batch <= 1 and feedback_text != "Queue saved"):
					_show_feedback("Nonstop through %d" % event.stops, -1, false, event.crossing)
		elif kind == "complete":
			if not arcade.is_empty():
				if arcade.kind == "endless" or (arcade.kind=="week" and leg<4):
					_next_leg()
					return
			elif daily_date.is_empty():
				records.record_clear(model)
				_unlock_level(LevelRoute.track_neighbor(level, 1))
				Town.prefetch_scenery(next_destination())
			else:
				records.record_daily(daily_date, model)
			save_dirty = true
			if sound_enabled:
				audio.play_cue("bonus", 3)
		if kind == "loss" or kind == "complete":
			records.book.finish(model,contest_id(),total_score(),total_cars+model.cleared,maxi(recovery_best,model.city.biggest),today())
			if model.city.mode == "survival": best = maxi(best, model.tick)
			elif not arcade.is_empty() and (model.completed or arcade.kind=="endless"): best = maxi(best,total_score())
			save_dirty = true
			previous_result = {"key": _result_key(), "score": model.score, "cleared": model.cleared,
				"completed": model.completed, "wait_ticks": model.cleared_wait_ticks,
				"wait_points": model.wait_points, "nonstop": model.nonstop,
				"nonstop_points": model.nonstop_points, "streak_points": model.streak_points, "city_points":model.city.points}
			terminal = true
			_update_safe_area()
			committed = true
			if playtest != null:
				playtest.end_run(model, kind)
	if arcade.is_empty() and (model.completed or model.goal() == 0) and model.score > best:
		best = model.score
		if daily_date.is_empty():
			records.record_score(model)
		else:
			records.record_daily(daily_date, model)
		save_dirty = true
	var value := model.tick if model.city.mode == "survival" else total_score()
	if not celebrated_best and starting_best > 0 and value > starting_best:
		celebrated_best = true
		record_pulse = 0.85
	if save_dirty and (terminal or Time.get_ticks_msec() - last_save_ms >= 450):
		_save()

func using_live() -> bool:
	return live_enabled and special == null and WorldTour.contains(level)

func _conditions_for(seed_value: int) -> Vector2i:
	if using_live():
		var now := int(Time.get_unix_time_from_system())
		var sample := live.sample_for(level, now)
		if not sample.is_empty():
			return Vector2i(LiveConditions.light_at(sample, now), sample.weather)
	return Vector2i(TownConditions.time_for(time_choice, seed_value), TownConditions.weather_for(weather_choice, seed_value))

func live_status() -> String:
	if not using_live(): return "Match local time and weather"
	var now := int(Time.get_unix_time_from_system())
	var sample := live.sample_for(level, now)
	if not sample.is_empty():
		return "%s local · %s" % [LiveConditions.clock_at(sample, now), condition_summary()]
	return "Checking local conditions…" if live.loading else "Unavailable · using " + condition_summary()

func _refresh_conditions() -> void:
	live_minute = int(Time.get_unix_time_from_system()) / 60
	live.select(level if using_live() else -1)
	_apply_conditions()

func _local_business_hours() -> void:
	if town.activity == null: return
	var now := int(Time.get_unix_time_from_system())
	var sample := live.sample_for(level,now) if using_live() else {}
	town.activity.set_date(town,now,sample)
	town.activity.local_hour = -1 if sample.is_empty() else int(LiveConditions.clock_at(sample,now).left(2))

func _apply_conditions() -> void:
	if resetting or town == null or model == null or special != null: return
	_local_business_hours()
	var choice := _conditions_for(model.seed_value)
	if town.time_of_day != choice.x or town.weather != choice.y:
		town.set_conditions(choice.x, choice.y)
		town.sync(model,1.0,reduced_motion)
		_update_precipitation()
	hud.queue_redraw()

func condition_summary() -> String:
	if special != null:
		return "%s · %s" % [TownConditions.TIME_NAMES[special_town.time_of_day], TownConditions.WEATHER_NAMES[special_town.weather]]
	return "%s · %s" % [TownConditions.TIME_NAMES[town.time_of_day], TownConditions.WEATHER_NAMES[town.weather]]

func _update_precipitation() -> void:
	var current_weather := special_town.weather if special != null else town.weather
	precipitation.visible = current_weather in [TownConditions.Weather.RAIN, TownConditions.Weather.SNOW, TownConditions.Weather.FOG]
	precipitation_material.set_shader_parameter("weather", current_weather)
	precipitation_material.set_shader_parameter("elapsed", weather_clock)

func _change_conditions() -> void:
	if special != null:
		special_town.set_special_conditions(TownConditions.time_for(time_choice, special.seed_value), TownConditions.weather_for(weather_choice, special.seed_value))
		_update_precipitation()
		_save()
		hud.queue_redraw()
		return
	_refresh_conditions()
	_save()
	hud.queue_redraw()

# The title drives a disposable board with its own clock, random streams
# and gates. No command on this board can reach the player's save or replay.
func _title_traffic(delta: float) -> void:
	if reduced_motion or model.tour.is_empty():
		_end_preview()
		return
	var elapsed := minf(delta, 0.1)
	preview_elapsed += elapsed
	if preview == null or preview.failed_lane >= 0 or preview.tick > 5400:
		town.clear_vehicles()
		preview = Traffic.new(model.seed_value, level, 0, true, false, "preview")
		preview.city.regional_ride = model.city.regional_ride
		preview.city.seasonal_color = model.city.seasonal_color
	while preview_elapsed >= Traffic.DT:
		if preview.tick % 45 == 0:
			var direction := GapPolicy.choose(preview)
			if direction >= 0: preview.swipe(direction)
		preview.step()
		preview.take_events()
		preview_elapsed -= Traffic.DT
	var alpha := traffic_clock.sample(preview, preview_elapsed / Traffic.DT, elapsed)
	town.sync(preview, alpha, false, traffic_clock.elapsed)
	town.road_arrows.visible = false
	if precipitation.visible:
		weather_clock += delta
		precipitation_material.set_shader_parameter("elapsed", weather_clock)

func _end_preview() -> void:
	if preview == null: return
	preview = null
	preview_elapsed = 0
	weather_clock = 0
	town.clear_vehicles()
	town.road_arrows.visible = true
	town.sync(model,1.0,reduced_motion)

# During the Recovery effect physics advances traffic every second tick.
# Span both halves of that interval without repeating the first half.
func _traffic_fraction(fraction: float) -> float:
	return (float(slow_ticks % 2) + fraction) * 0.5 if slow_ticks > 0 else fraction

func _process(delta: float) -> void:
	if resetting or model == null or not window_active:
		return
	if render_budget:
		if suspended or Engine.max_fps != active_fps:
			render_budget.reset_sample()
		elif render_budget.sample(Time.get_ticks_usec()):
			get_viewport().scaling_3d_scale = render_budget.scale_for(get_window().size)
	if suspended or at_title:
		if suspended: traffic_clock.reset()
		elif at_title: _title_traffic(delta)
		# Only refresh the visible city clock. Driving keeps its start conditions.
		if suspended and menu == "conditions" and using_live() and int(Time.get_unix_time_from_system()) / 60 != live_minute:
			_refresh_conditions()
		var moving := at_title and not suspended and preview != null
		Engine.max_fps = active_fps if moving or finger != -2 or hud.motion.animating() else 30
		return
	if special != null:
		if not special.terminal() and precipitation.visible and not reduced_motion:
			weather_clock += delta
			precipitation_material.set_shader_parameter("elapsed", weather_clock)
		special_town.sync_shift(Engine.get_physics_interpolation_fraction())
		hud.queue_redraw()
		return
	if film.view != null:
		if film.update(town,delta,reduced_motion): _stop_replay()
		hud.queue_redraw()
		return
	record_pulse = maxf(0,record_pulse-delta)
	var target := float(total_score())
	score_display = target if reduced_motion or absf(target-score_display)<0.6 else lerpf(score_display,target,1.0-exp(-delta*12))
	if loss_hold > 0.0:
		if pullback > 0:
			town.camera.size = pullback * (1.0+0.12*smoothstep(0.0,0.85,0.85-loss_hold))
		loss_hold = maxf(0.0, loss_hold - delta)
		hud.queue_redraw()
	var animating := record_pulse > 0 or score_display != target or score_pulse > 0 or batch_pulse > 0 or feedback_time > 0 or hud.motion.animating()
	feedback_time = maxf(0, feedback_time - delta)
	if feedback_time > 0 and not feedback_warning:
		if model.urgent_queue().x >= 0 or model.blocked_count() > 0 or (model.gate_kind != 0 and (model.gate_state != Traffic.OPEN or model.gate_due - model.tick <= 180)):
			feedback_time = 0.0
			batch_pulse = 0.0
	for crossing in range(model.crossing_count()):
		animating = animating or ring_pulses[crossing] > 0
		ring_pulses[crossing] = maxf(0.0, ring_pulses[crossing] - delta * 3.0)
	score_pulse = maxf(0.0, score_pulse - delta)
	batch_pulse = maxf(0.0, batch_pulse - delta * 1.65)
	var running := model.started and model.failed_lane < 0 and not model.completed
	if precipitation.visible and not reduced_motion and model.failed_lane < 0 and not model.completed:
		weather_clock += delta
		precipitation_material.set_shader_parameter("elapsed", weather_clock)
	Engine.max_fps = active_fps if running or animating or finger != -2 or stress != null else 30
	if running or animating:
		var alpha := 1.0
		if running:
			var fraction := _traffic_fraction(Engine.get_physics_interpolation_fraction())
			alpha = traffic_clock.sample(model, fraction, delta * (0.5 if slow_ticks > 0 else 1.0))
		town.sync(model, alpha, reduced_motion, traffic_clock.elapsed if running else 0.0)
		hud.queue_redraw()
	if stress != null and stress.frame(model, get_viewport()):
		_shutdown()

func _cue(kind: String) -> void:
	if sound_enabled:
		audio.play_cue(kind, 1)
	var now := Time.get_ticks_msec()
	if haptics_enabled and OS.has_feature("mobile") and kind != "reject" and (now - last_haptic_ms >= 70 or kind == "loss"):
		Input.vibrate_handheld(45 if kind == "loss" else 13, 0.75 if kind == "loss" else 0.35)
		last_haptic_ms = now

func _toggle_sound() -> void:
	sound_enabled = not sound_enabled
	if sound_enabled:
		audio.play_cue("ready")
	else:
		audio.stop_all()
	_save()
	hud.queue_redraw()

func _feedback(kind: String, crossing: int) -> void:
	ring_pulses[crossing] = 1.0
	ring_kinds[crossing] = kind
	_cue(kind)
	hud.queue_redraw()

func _suspend() -> void:
	if model == null:
		return
	if not suspended and playtest != null:
		if special != null:
			_special_log("pause")
		else:
			playtest.mark(model, "pause")
	if not suspended:
		menu = "pause"
		_prepare_menu()
	suspended = true
	_cancel_touch()
	audio.stop_all()
	Engine.max_fps = 30
	_save()
	hud.queue_redraw()

func _shutdown() -> void:
	if quitting:
		return
	quitting = true
	set_process(false)
	set_physics_process(false)
	if is_instance_valid(audio):
		audio.stop_all()
	if save_dirty:
		_save()
	await get_tree().create_timer(0.14).timeout
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if stress != null and model != null:
			stress.finish_partial(model, get_viewport())
		_shutdown()
		return
	if stress != null and not OS.has_feature("mobile"):
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		window_active = false
		_cancel_touch()
		if model != null and not suspended and not at_title and not is_terminal():
			_suspend()
		elif is_instance_valid(audio):
			audio.stop_all()
		set_process(false)
		set_physics_process(false)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		window_active = true
		set_process(true)
		set_physics_process(true)
		_update_safe_area()

func _exit_tree() -> void:
	if special != null:
		_end_special_log("quit")
	if not suspended_road.is_empty():
		suspended_road.town.free()
		suspended_road.clear()
	Town.finish_prefetch()
	if save_dirty:
		_save()
	if playtest != null and model != null:
		playtest.end_run(model, "quit")
		playtest.close()

func _resume() -> void:
	if using_live() and not at_title and not is_terminal(): _refresh_conditions()
	suspended = false
	menu = "pause"
	pending_difficulty = special.difficulty if special != null else difficulty
	pending_flow = continuous_flow
	pending_overload = queue_overload
	focus_action = ""
	inspect_result = false
	Engine.max_fps = active_fps
	hud.queue_redraw()
	if playtest != null:
		if special != null:
			_special_log("resume")
		else:
			playtest.mark(model, "resume")

func _load_access(config: ConfigFile) -> void:
	available_levels = LevelRoute.initial_access()
	var stored: Variant = config.get_value("player", "available_levels", [])
	var route_version: Variant = config.get_value("player", "route_version", 0)
	var legacy: bool = route_version != LevelRoute.SAVE_VERSION or not stored is Array
	if legacy:
		var old_city: Variant = config.get_value("player", "unlocked_level", 0)
		var city_limit := clampi(old_city, 0, Traffic.ORIGINAL_LEVEL_COUNT - 1) if old_city is int else 0
		# Apply the original score backfill before converting old unlocks.
		while city_limit < Traffic.ORIGINAL_LEVEL_COUNT - 1 and level_bests[city_limit] >= Traffic.GOALS[city_limit] * 10:
			city_limit += 1
		for board in range(city_limit + 1):
			_unlock_level(board)
		var old_side: Variant = config.get_value("player", "unlocked_new_level", Traffic.ORIGINAL_LEVEL_COUNT)
		var side_limit := clampi(old_side, Traffic.ORIGINAL_LEVEL_COUNT, Traffic.CLASSIC_LEVEL_COUNT - 1) if old_side is int else Traffic.ORIGINAL_LEVEL_COUNT
		for board in range(Traffic.ORIGINAL_LEVEL_COUNT, side_limit + 1):
			_unlock_level(board)
	else:
		for board in stored:
			if board is int:
				_unlock_level(board)
	# A clear earns the next unlock even if a previous save used a
	# different campaign order. Historical scores do not create stamps.
	for board in range(Traffic.LEVEL_COUNT):
		var cleared := records.has_clear(board)
		if legacy and Traffic.GOALS[board] > 0:
			for flow in [false, true]:
				for mode in range(ArrivalDirector.DIFFICULTY_NAMES.size()):
					var target := roundi(Traffic.GOALS[board] * ArrivalDirector.TRAFFIC_RATES[mode]) * 10
					cleared = cleared or _bests_for(mode, flow)[board] >= target
		if cleared:
			_unlock_level(board)
			_unlock_level(LevelRoute.track_neighbor(board, 1))
	available_levels.sort()

func level_available(index: int) -> bool:
	return index in available_levels

func _unlock_level(index: int) -> void:
	if index >= 0 and index < Traffic.LEVEL_COUNT and not level_available(index):
		available_levels.append(index)

func next_destination() -> int:
	var candidate := LevelRoute.next_board(level)
	if candidate == -1 and WorldTour.contains(level):
		# The player can visit the last pin first. Offer a missed stop.
		for board in range(WorldTour.FIRST, level):
			if not records.has_clear(board): return board
	# Players can jump ahead to open routes. If the subsequent board is
	# locked, send them to its nearest available prerequisite.
	while candidate >= 0 and not level_available(candidate):
		candidate = LevelRoute.track_neighbor(candidate, -1)
	return candidate

func shows_mastery() -> bool:
	return mastery_enabled and model.has_nonstop()

func today() -> String:
	return Time.get_date_string_from_system()

func today_drive(date: String = "") -> Dictionary:
	if date.is_empty():
		date = today()
	var existed := records.days.has(date)
	var entry := records.day(date, level_available(1), level_available(2))
	if not entry.is_empty() and not existed:
		save_dirty = true
	return entry

func detour() -> bool:
	return not daily_date.is_empty() or not arcade.is_empty()

func contest_id() -> String:
	return arcade.get("id",daily_date)

func total_score() -> int:
	return carry + model.score

func _start_arcade(kind: String, board := 21) -> void:
	if detour() or special != null: return
	if save_dirty: _save()
	ordinary_level = level
	ordinary_difficulty = difficulty
	_park_road()
	town = null
	at_title = false
	if kind in ["week","season"]:
		arcade = Passport.challenge(browsed_date,kind)
	elif kind == "survival":
		var destination := level if WorldTour.contains(level) else tour_stop
		arcade = {"kind":kind,"level":destination,"seed":randi_range(1,99999999),"title":"City Survival","id":"survival/%d"%destination}
	elif kind == "trial":
		arcade = {"kind":kind,"level":board,"seed":23001+board,"title":Traffic.City.TRIALS[board][0],"id":"trial/%d"%board}
	elif kind == "mission":
		arcade = {"kind":kind,"level":board,"seed":13001+board,"title":Traffic.City.MISSIONS[board][0],"id":"mission/%d"%board}
	else:
		arcade = {"kind":"endless","level":21,"seed":randi_range(1,99999999),"title":"Endless","id":"endless"}
	_restart_arcade(false)
	_resume()

func _restart_arcade(fresh: bool) -> void:
	if fresh and arcade.kind in ["endless","survival"]: arcade.seed = randi_range(1,99999999)
	carry = 0
	total_cars = 0
	total_nonstop = 0
	recovery_best = 0
	leg = 0
	level = arcade.level
	_reset("arcade",arcade.seed)

func _next_leg() -> void:
	records.book.award(model)
	carry += model.score
	total_cars += model.cleared
	total_nonstop += model.nonstop
	recovery_best = maxi(recovery_best,model.city.biggest)
	leg += 1
	level = Passport.rally_stop(arcade.level,leg) if arcade.kind == "week" else Passport.destination(arcade.seed,leg)
	save_dirty = true
	_reset("next_city",arcade.seed,1)
	_show_feedback("Stop %d · %s"%[leg+1,Traffic.LEVEL_NAMES[level]],-1)

func _leave_arcade() -> void:
	if arcade.is_empty(): return
	hud.motion.finish_browse()
	remove_child(town)
	town.queue_free()
	arcade = {}
	carry = 0
	total_cars = 0
	total_nonstop = 0
	recovery_best = 0
	leg = 0
	records.queue_overload = queue_overload
	_restore_road()

func _stop_replay() -> void:
	film.view = null
	town.clear_vehicles()
	town.sync(model,1.0,reduced_motion)
	inspect_result = false
	hud.queue_redraw()

func _save_card() -> void:
	var picture := get_viewport().get_texture().get_image()
	if picture == null: return
	var region: Rect2 = hud.menus.export_bounds
	var ratio := Vector2(picture.get_size()) / hud.size
	picture = picture.get_region(Rect2i(region.position*ratio,region.size*ratio))
	var name := "Gridlock-%d-%d.png"%[level,total_score()]
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(picture.save_png_to_buffer(),name,"image/png")
		card_status = "Download requested"
	else:
		var folder := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
		if folder.is_empty() or OS.has_feature("ios"): folder = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
		var error := picture.save_png(folder.path_join(name))
		card_status = "Saved to "+folder.get_file() if error == OK else "Save failed · take a screenshot"

func _park_road() -> void:
	hud.motion.finish_browse()
	for field in ROAD_STATE:
		var value: Variant = get(field)
		suspended_road[field] = value.duplicate(true) if value is Array or value is Dictionary else value
	remove_child(town)

func _restore_road() -> void:
	for field in suspended_road:
		set(field, suspended_road[field])
	suspended_road.clear()
	add_child(town)
	if model.city.seasonal_color != records.book.theme or model.city.regional_ride != records.book.ride(level):
		model.city.seasonal_color = records.book.theme
		model.city.regional_ride = records.book.ride(level)
		preview = null
		town.clear_vehicles()
		town.road_arrows.visible = true
		town.sync(model,1.0,reduced_motion)
	loss_hold = 0.0
	town.camera.current = true
	_refresh_conditions()
	_update_precipitation()
	suspended = not at_title and not is_terminal()
	menu = "pause"
	Engine.max_fps = 30
	_prepare_menu()
	_cancel_touch()
	_update_safe_area()
	hud.queue_redraw()
	_save()

func _start_daily(tour := false) -> void:
	if detour() or special != null:
		return
	if save_dirty: _save()
	var date := browsed_date if suspended and not browsed_date.is_empty() else today()
	var entry := records.tour_day(date) if tour else today_drive(date)
	if entry.is_empty():
		return
	ordinary_level = level
	ordinary_difficulty = difficulty
	_park_road()
	town = null
	at_title = false
	daily_date = "tour/" + date if tour else date
	level = int(entry.level)
	difficulty = ArrivalDirector.Difficulty.NORMAL
	_reset("daily")
	_save()
	_resume()

func _leave_daily() -> void:
	if daily_date.is_empty():
		return
	if playtest != null: playtest.end_run(model, "leave_daily")
	remove_child(town)
	town.queue_free()
	daily_date = ""
	_restore_road()
	if playtest != null and suspended:
		playtest.begin_run(model, "return", "")
		playtest.mark(model, "pause")

func _browse_title(step: int) -> void:
	if not at_title or suspended:
		return
	var target := level
	if WorldTour.contains(level):
		target = WorldTour.FIRST + posmod(level - WorldTour.FIRST + step, WorldTour.COUNT)
	else:
		var slot := LevelRoute.ORDER.find(level)
		for distance in range(1, LevelRoute.ORDER.size()):
			var board: int = LevelRoute.ORDER[posmod(slot + step * distance, LevelRoute.ORDER.size())]
			if level_available(board):
				target = board
				break
	if target != level:
		_select_level(target, step)
	else:
		hud.motion.return_town()

func _select_level(index: int, title_step := 0) -> void:
	if not level_available(index) or detour():
		return
	if index != level or is_terminal():
		level = index
		save_dirty = true
		_reset("level_select", -1, title_step)
	_resume()

func settings_changed() -> bool:
	return pending_difficulty != difficulty or pending_flow != continuous_flow or pending_overload != queue_overload

func _apply_settings() -> void:
	if settings_changed() and not detour():
		var reason := "overload_change"
		if pending_difficulty != difficulty:
			reason = "difficulty_change"
		elif pending_flow != continuous_flow:
			reason = "flow_change"
		difficulty = pending_difficulty
		continuous_flow = pending_flow
		queue_overload = pending_overload
		_reset(reason)
		_save()
	_finish_settings()

func _show_feedback(message: String, direction: int, warning: bool = false, crossing: int = -1) -> void:
	if warning and feedback_time > 0 and feedback_text == message:
		return
	feedback_text = message
	feedback_direction = direction
	feedback_warning = warning
	feedback_crossing = crossing
	feedback_time = 0.7 if warning else 0.65

func _swipe_status(direction: int) -> String:
	var present := false
	var busy := false
	var gate := false
	for crossing in range(model.crossing_count()):
		var lane := model.road_at(crossing, direction)
		if lane < 0 and model.continuous_flow and direction >= 0 and direction < Traffic.DIRECTIONS.size():
			lane = model.road_at(crossing, Traffic.OPPOSITE[direction])
		if lane < 0:
			continue
		present = true
		gate = gate or model.gate_blocked(crossing)
		busy = busy or model.owners[crossing] != null
	if not present:
		return "No road that way"
	if busy:
		return "Crossing busy"
	if gate:
		return "Gate closed" if model.gate_kind == 0 else ("Bridge closed" if model.gate_kind == Traffic.DRAWBRIDGE else "Train crossing closed")
	return "Road clear"

func _prepare_menu() -> void:
	# A single overlay session holds staged settings and the current chapter.
	pending_difficulty = special.difficulty if special != null else difficulty
	pending_flow = continuous_flow
	pending_overload = queue_overload
	menu_page = LevelRoute.page_of(bonus_stop if WorldTour.contains(level) else level)
	var destination := level if WorldTour.contains(level) else tour_stop
	tour_page = LevelRoute.page_of(destination)
	hud.menus.tour_map.start(destination)
	browsed_date = today()
	special_mode = difficulty

func _open_menu(page: String) -> void:
	if at_title: hud.motion.finish_browse()
	if not suspended:
		_prepare_menu()
		suspended = true
	menu = page
	if page == "conditions" and using_live(): _refresh_conditions()
	focus_action = ""
	Engine.max_fps = 30
	hud.queue_redraw()

func _dismiss_menu() -> void:
	# Only explicitly applied traffic settings can change the active model.
	var terminal := is_terminal()
	_resume()
	inspect_result = terminal
	hud.queue_redraw()

func _finish_settings() -> void:
	if at_title:
		_resume()
	else:
		menu = "pause"
		hud.queue_redraw()

func _menu_action(action: String) -> void:
	focus_action = ""
	if action in ["sound","haptics","live_city"]: hud.motion.switch(action)
	if action in ["arcade","passport","rankings","card","missions","trials"]:
		if action=="arcade":
			card_status = ""
			passport_page = Passport.page_for(level)
			mission_page = maxi(0,Traffic.City.MISSIONS.keys().find(level))/4
		_open_menu(action)
	elif action.begins_with("region_"):
		passport_page = int(action.trim_prefix("region_"))
	elif action=="mission_page":
		mission_page = 1-mission_page
	elif action.begins_with("mission_"):
		_start_arcade("mission",int(action.trim_prefix("mission_")))
	elif action == "trial_page": trial_page = (trial_page + 1) % (Traffic.City.TRIALS.size() / 4)
	elif action.begins_with("trial_"):
		_start_arcade("trial",int(action.trim_prefix("trial_")))
	elif action == "paint":
		records.book.next_theme()
		model.city.seasonal_color = records.book.theme
		_end_preview()
		town.clear_vehicles()
		town.sync(model,1.0,reduced_motion)
		_save()
	elif action in ["endless","week","season","survival"]:
		_start_arcade(action)
	elif action=="leave_arcade": _leave_arcade()
	elif action=="save_card" and menu=="card": _save_card()
	elif action=="watch" and not film.frames.is_empty():
		_resume()
		inspect_result = true
		town.clear_vehicles()
		film.begin(model)
		film.update(town,0,reduced_motion)
	elif action in ["previous_stop", "next_stop"]:
		_browse_title(1 if action == "next_stop" else -1)
	elif action == "dismiss":
		_dismiss_menu()
	elif action in ["run_tab","card_back"]:
		_open_menu("pause")
	elif action == "play" and at_title:
		_resume()
		_attempt(Traffic.NORTH, "button")
	elif action == "pause":
		_suspend()
	elif action == "advance" and is_terminal():
		_resume()
		_attempt(Traffic.NORTH, "button")
	elif action == "inspect" or action == "show_result":
		_resume()
		inspect_result = action == "inspect"
	elif hud.menus.tour_visible() and (action.begins_with("map_") or action.begins_with("pin_")):
		hud.menus.tour_map.activate(action)
		tour_page = LevelRoute.page_of(hud.menus.tour_map.selected)
	elif action == "conditions":
		_open_menu(action)
	elif action == "live_city" and special == null and WorldTour.contains(level):
		live_enabled = not live_enabled
		_change_conditions()
	elif action == "city_source":
		OS.shell_open(LiveConditions.SOURCE)
	elif special != null and _special_menu_action(action):
		pass
	elif action == "specials" and daily_date.is_empty() and special == null:
		_open_menu("specials")
	elif action.begins_with("special_mode_") and menu == "specials":
		special_mode = clampi(int(action.trim_prefix("special_mode_")), 0, 2)
	elif action.begins_with("special_") and menu == "specials":
		var key := action.trim_prefix("special_")
		if key in SpecialShift.KEYS:
			_start_special(key)
	else:
		match action:
			"resume": _resume()
			"tour":
				_open_menu("tour")
				hud.menus.tour_map.enabled = true
				hud.menus.tour_map.cards = false
				tour_page = LevelRoute.page_of(hud.menus.tour_map.selected)
			"neighborhoods":
				_open_menu("neighborhoods")
				today_drive(browsed_date)
				if save_dirty:
					_save()
			"postcards":
				hud.menus.tour_map.cards = true
				records.tour_day(browsed_date)
			"unvisited", "challenge":
				var map: TourMap = hud.menus.tour_map
				var destination := records.next_task(map.selected, difficulty, continuous_flow, action == "unvisited")
				if destination >= 0:
					map.focus(destination)
					tour_page = LevelRoute.page_of(destination)
			"world_map":
				var map: TourMap = hud.menus.tour_map
				var boards := LevelRoute.page_levels(tour_page)
				if map.selected not in boards: map.focus(boards.front())
				map.enabled = true
				map.cards = false
				tour_page = LevelRoute.page_of(map.selected)
			"world_list":
				hud.menus.tour_map.enabled = false
				hud.menus.tour_map.cards = false
				tour_page = LevelRoute.page_of(hud.menus.tour_map.selected)
			"settings": _open_menu("settings")
			"sound": _toggle_sound()
			"haptics":
				haptics_enabled = not haptics_enabled
				_save()
			"motion":
				reduced_motion = not reduced_motion
				_save()
			"queue_overload":
				if special == null and daily_date.is_empty():
					pending_overload = not pending_overload
					hud.motion.switch(action)
			"apply": _apply_settings()
			"tour_daily": _start_daily(true)
			"daily": _start_daily()
			"leave_daily": _leave_daily()
			"same_seed":
				if is_terminal():
					if not arcade.is_empty(): _restart_arcade(false)
					else: _reset("same_seed", model.seed_value)
					_resume()
			_:
				if action.begins_with("time_"):
					if using_live(): live_enabled = false
					time_choice = clampi(int(action.trim_prefix("time_")), 0, TownConditions.TIME_NAMES.size() - 1)
					_change_conditions()
				elif action.begins_with("weather_"):
					if using_live(): live_enabled = false
					weather_choice = clampi(int(action.trim_prefix("weather_")), 0, TownConditions.WEATHER_NAMES.size() - 1)
					_change_conditions()
				elif action in ["single", "continuous"] and daily_date.is_empty():
					pending_flow = action == "continuous"
				elif action.begins_with("difficulty_") and daily_date.is_empty():
					pending_difficulty = clampi(int(action.trim_prefix("difficulty_")), 0, 2)
				elif action.begins_with("page_"):
					var page := int(action.trim_prefix("page_"))
					if menu == "tour":
						tour_page = clampi(page, LevelRoute.CHAPTERS.size(), LevelRoute.page_count() - 1)
					else:
						menu_page = clampi(page, 0, LevelRoute.CHAPTERS.size() - 1)
				elif action.begins_with("level_"):
					var index := int(action.trim_prefix("level_"))
					if index >= 0 and index < Traffic.LEVEL_COUNT and level_available(index):
						_select_level(index)
	hud.queue_redraw()

func _cancel_touch(confirmed := false) -> void:
	if hud and hud.motion:
		hud.motion.release(confirmed)
		if title_gesture == TitleGesture.BROWSE:
			hud.motion.return_town()
	title_gesture = TitleGesture.PENDING
	if suspended: Engine.max_fps = 30
	finger = -2
	preview_direction = -1
	committed = false
	touch_moved = false
	touch_started_suspended = false
	touch_started_overlay = false
	touch_started_map = false
	touch_preview = false
	menu_gesture_cancelled = false
	menu_drag_offset = 0.0
	menu_dismiss_drag = false
	touch_started_result = false
	tap_action = ""

func _begin(at: Vector2, id: int) -> void:
	if film.view != null:
		_stop_replay()
		return
	if finger != -2:
		hud.motion.release()
		tap_action = ""
		menu_gesture_cancelled = true
		menu_drag_offset = 0.0
		hud.queue_redraw()
		return
	finger = id
	Engine.max_fps = active_fps
	origin = at
	committed = false
	touch_moved = false
	focus_action = ""
	touch_started_suspended = suspended
	touch_started_overlay = hud.menus.overlay_visible()
	touch_started_result = touch_started_overlay and is_terminal() and (not suspended or menu == "pause")
	menu_gesture_cancelled = false
	menu_drag_offset = 0.0
	menu_dismiss_drag = false
	hud.motion.begin()
	tap_action = hud.menu_action_at(at)
	hud.motion.press(tap_action)
	touch_started_map = hud.menus.map_visible() and hud.menus.tour_map.bounds.has_point(at-hud.motion.input_offset())
	if touch_started_map:
		map_drag_center = hud.menus.tour_map.center
	elif hud.menus.tour_visible() and hud.menus.tour_map.preview_bounds.has_point(at):
		touch_preview = true
		preview_yaw = hud.menus.tour_map.preview.yaw
		hud.menus.tour_map.preview.turn_left = 0.0
	if suspended and not touch_started_result:
		committed = true
	preview_direction = -1
	hud.queue_redraw()

# The title uses screen axes. Projected road directions only apply during a run.
func _drag_title(movement: Vector2, id: int) -> void:
	if menu_gesture_cancelled:
		return
	if title_gesture == TitleGesture.PENDING:
		if movement.length() < 12.0:
			return
		if absf(movement.x) > absf(movement.y) * 1.15:
			title_gesture = TitleGesture.BROWSE
		elif absf(movement.y) > absf(movement.x) * 1.15:
			title_gesture = TitleGesture.START if movement.y < 0 else TitleGesture.IGNORE
		else:
			return
	if title_gesture == TitleGesture.BROWSE:
		hud.motion.pull_town(movement.x)
	elif title_gesture == TitleGesture.START and -movement.y >= SWIPE and -movement.y > absf(movement.x):
		committed = true
		_attempt(Traffic.NORTH, "drag" if id == -1 else "touch")

func _drag(at: Vector2, id: int) -> void:
	if finger != id:
		return
	var movement := at - origin
	if movement.length() >= 12.0 and not tap_action.is_empty():
		hud.motion.release()
		tap_action = ""
	if touch_preview and not menu_dismiss_drag and not menu_gesture_cancelled and hud.menus.tour_map.preview:
		if touch_moved or (absf(movement.x)>=12 and absf(movement.x)>absf(movement.y)):
			touch_moved = true
			hud.menus.tour_map.preview.yaw = preview_yaw + movement.x*TAU/hud.menus.tour_map.preview_bounds.size.x
			hud.queue_redraw()
			return
	if touch_started_map:
		if not menu_gesture_cancelled and (touch_moved or movement.length()>=12.0):
			touch_moved = true
			hud.menus.tour_map.pan(map_drag_center,movement)
			hud.queue_redraw()
		return
	if touch_started_overlay:
		# A downward drag follows the finger, then either dismisses or snaps
		# back. No movement from a menu touch can leak into road commands.
		if not menu_gesture_cancelled and movement.y > 12 and movement.y > absf(movement.x) * 1.15 and (touch_started_suspended or is_terminal()):
			menu_dismiss_drag = true
			menu_drag_offset = 0.0 if reduced_motion else minf(movement.y, hud.menus.box.size.y)
		else:
			menu_drag_offset = 0.0
		hud.queue_redraw()
		# Terminal results retain their upward retry shortcut.
		if menu_gesture_cancelled or menu_dismiss_drag or not touch_started_result or committed or movement.y >= 0:
			return
	elif committed or suspended:
		return
	elif at_title:
		_drag_title(movement, id)
		return
	touch_moved = touch_moved or movement.length() >= SWIPE
	preview_direction = -1 if movement.length() < 7.0 else _direction_for_swipe(movement.normalized())
	hud.queue_redraw()
	if preview_direction < 0 or movement.length() < SWIPE:
		return
	if touch_started_result:
		if preview_direction != Traffic.NORTH:
			return
		_resume()
	committed = true
	_attempt(preview_direction, "drag" if id == -1 else "touch")

func _direction_for_swipe(direction: Vector2) -> int:
	var best_direction := -1
	var alignment := COS_35
	for heading in range(Traffic.DIRECTIONS.size()):
		var score := maxf(direction.dot(hud.travel_direction(heading)), direction.dot(CARDINALS[heading]))
		if score > alignment:
			alignment = score
			best_direction = heading
	return best_direction

func _attempt(direction: int, source: String) -> void:
	if film.view != null:
		_stop_replay()
		return
	if at_title:
		hud.motion.finish_browse()
		_end_preview()
		at_title = false
		if using_live(): _refresh_conditions()
		Engine.max_fps = active_fps
	if special != null:
		_special_attempt(direction)
		return
	if model.failed_lane >= 0 or model.completed:
		if direction != Traffic.NORTH:
			return
		if not arcade.is_empty():
			_restart_arcade(true)
		else:
			var reason := "retry_loss"
			if model.completed:
				reason = "replay_clear"
				var destination := next_destination() if daily_date.is_empty() else -1
				if destination >= 0:
					level = destination
					reason = "advance"
					save_dirty = true
			_reset(reason)
	var ready: Array[int] = []
	var lane_grants := 0
	for crossing in range(model.crossing_count()):
		var groups := model.swipe_groups(crossing, direction)
		if not groups.is_empty():
			ready.append(crossing)
			lane_grants += groups.size()
	var before := model.commands.size()
	var prior_choice := model.phase.pending if model.phase.pending >= 0 else model.green_direction
	var repeat := model.continuous_flow and Traffic.same_phase(direction, prior_choice)
	var previous_buffer := model.phase.pending
	var accepted := model.swipe(direction)
	var selected := model.commands.size() > before
	if selected and (repeat or model.changing_phase() or previous_buffer >= 0 or model.phase.pending >= 0):
		if not repeat: _cue("ready")
		hud.queue_redraw()
	elif selected:
		var prior_directions := learned_directions
		var prior_multi := learned_multi
		var prior_roundabout := learned_roundabout
		if accepted > 0:
			learned_directions |= 1 << direction
			if model.continuous_flow:
				learned_directions |= 1 << Traffic.OPPOSITE[direction]
		learned_multi = learned_multi or accepted > 1
		learned_roundabout = learned_roundabout or model.roundabout in ready
		# Ordinary phase changes do not need to rewrite the profile and backup.
		if prior_directions != learned_directions or prior_multi != learned_multi or prior_roundabout != learned_roundabout:
			save_dirty = true
		for crossing in ready:
			ring_pulses[crossing] = 1.0
			ring_kinds[crossing] = "release"
		last_batch = accepted
		best_batch = maxi(best_batch, accepted)
		batch_pulse = 1.0
		if accepted > 1:
			_show_feedback("%d crossings" % accepted, direction)
		elif lane_grants > 1:
			_show_feedback("%d lanes" % lane_grants, direction)
		elif accepted == 0:
			var status := _swipe_status(direction)
			_show_feedback("Green %s · %s" % [Traffic.phase_name(direction), "road clear" if status == "Road clear" else "waiting"], direction)
		else:
			_show_feedback("Traffic moving", direction)
		_cue("ready" if accepted == 0 else ("release" if accepted == 1 else "catch"))
	else:
		var status := _swipe_status(direction)
		if feedback_time <= 0 or feedback_text != status:
			_cue("reject")
			var affected := -1
			for crossing in range(model.crossing_count()):
				if model.road_at(crossing, direction) >= 0:
					affected = crossing
					break
			_show_feedback(status, direction, true, affected)
	if playtest != null:
		playtest.gesture(model, direction, "accepted" if selected else "unavailable", source, accepted, repeat)
		hud.queue_redraw()

func _end(id: int, cancelled: bool = false, at: Vector2 = Vector2.INF) -> void:
	if finger != id:
		return
	var action := tap_action
	if title_gesture == TitleGesture.BROWSE:
		var distance := at.x - origin.x
		if not cancelled and not menu_gesture_cancelled and absf(distance) >= SWIPE:
			title_gesture = TitleGesture.PENDING
			_cancel_touch()
			_browse_title(1 if distance < 0 else -1)
		else:
			_cancel_touch()
		return
	if not cancelled and touch_started_overlay and not touch_started_map and not (touch_preview and touch_moved) and not menu_gesture_cancelled and (not touch_started_result or is_terminal()):
		var movement := at - origin
		var threshold := StreetLayout.touch_size(get_viewport()) * 1.1
		if movement.y >= threshold and movement.y > absf(movement.x) * 1.15:
			_cancel_touch()
			_dismiss_menu()
			return
	if not cancelled and not action.is_empty() and origin.distance_to(at) < 12.0 and hud.menu_action_at(at) == action:
		_cancel_touch(true)
		_menu_action(action)
		# One small selection cue on native touch devices. Keep the road's
		# existing haptic interval and avoid buzzing on dismissals and drags.
		if id>=0 and OS.has_feature("mobile") and not OS.has_feature("web") and haptics_enabled and action!="dismiss":
			var now := Time.get_ticks_msec()
			if now-last_haptic_ms>=70:
				Input.vibrate_handheld(10,0.25)
				last_haptic_ms = now
		return
	if playtest != null and special == null and not committed and not touch_started_suspended and not suspended:
		var outcome := "cancelled" if cancelled else ("wrong_direction" if touch_moved else "short")
		playtest.gesture(model, preview_direction, outcome, "drag" if id == -1 else "touch")
	_cancel_touch()
	hud.queue_redraw()

func _input(event: InputEvent) -> void:
	if resetting or model == null or not window_active or stress != null:
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			_end(event.index, true)
		elif event.pressed:
			_begin(event.position, event.index)
		else:
			_drag(event.position, event.index)
			_end(event.index, false, event.position)
	elif event is InputEventScreenDrag:
		_drag(event.position, event.index)
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed and finger == -2 and hud.menus.map_visible() and hud.menus.tour_map.bounds.has_point(event.position-hud.motion.offset()):
			hud.menus.tour_map.zoom_at(2.0 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.5,event.position-hud.motion.offset())
			focus_action = ""
			hud.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(event.position, -1)
		else:
			_drag(event.position, -1)
			_end(-1, false, event.position)
	elif event is InputEventMouseMotion and finger == -1:
		_drag(event.position, -1)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if hud.menus.overlay_visible():
				_dismiss_menu()
			elif at_title:
				_open_menu("settings")
			elif is_terminal():
				_menu_action("show_result")
			else:
				_suspend()
		elif event.keycode == KEY_TAB:
			hud.menus.layout()
			var options: Array = hud.menus.actions.keys()
			if not options.is_empty():
				var index := options.find(focus_action)
				focus_action = options[posmod(index + (-1 if event.shift_pressed else 1), options.size())]
				hud.queue_redraw()
		elif event.keycode in [KEY_ENTER, KEY_SPACE] and not focus_action.is_empty():
			hud.motion.press(focus_action)
			hud.motion.release(true)
			_menu_action(focus_action)
		elif event.keycode in [KEY_ENTER, KEY_SPACE] and at_title and not suspended:
			_menu_action("play")
		elif not suspended:
			var direction: int = {KEY_W: Traffic.NORTH, KEY_UP: Traffic.NORTH, KEY_D: Traffic.EAST, KEY_RIGHT: Traffic.EAST, KEY_A: Traffic.WEST, KEY_LEFT: Traffic.WEST, KEY_S: Traffic.SOUTH, KEY_DOWN: Traffic.SOUTH}.get(event.keycode, -1)
			if at_title and direction in [Traffic.WEST, Traffic.EAST]:
				_browse_title(1 if direction == Traffic.EAST else -1)
			elif direction >= 0 and (not at_title or direction == Traffic.NORTH):
				_attempt(direction, "keyboard")

func _start_special(key: String, seed_override: int = -1, mode_override: int = -1) -> void:
	if not daily_date.is_empty():
		return
	var mode := (special_mode if special == null else special.difficulty) if mode_override < 0 else mode_override
	var seed := seed_override if seed_override >= 0 else randi_range(1, 2147483646)
	var launch_reason := "select"
	if special != null:
		launch_reason = "difficulty_change" if mode_override >= 0 else ("same_seed" if seed == special.seed_value else "new_shift")
	if special == null:
		live.select(-1)
		_park_road()
	else:
		_end_special_log("restart")
		remove_child(special_town)
		special_town.queue_free()
	match key:
		"canal": special = CanalShift.new(seed, mode)
		"pine_pass": special = RailShift.new(seed, mode)
		"beacon": special = AirShift.new(seed, mode)
	special_best = records.special_best(key, mode)
	var signature := [key, mode, seed, SpecialShift.RULES_VERSION]
	special_prior = special_previous.duplicate() if special_previous.get("key", []) == signature else {}
	special_feedback = ""
	special_feedback_until = 0
	special_town = SpecialTown.new()
	special_town.shift = special
	special_town.time_of_day = TownConditions.time_for(time_choice, seed)
	special_town.weather = TownConditions.weather_for(weather_choice, seed)
	add_child(special_town)
	weather_clock = 0.0
	_update_precipitation()
	at_title = false
	inspect_result = false
	suspended = false
	menu = "pause"
	Engine.max_fps = active_fps
	_cancel_touch()
	_update_safe_area()
	special_log_open = true
	_special_log("start", {"reason": launch_reason})

func _end_special() -> void:
	_end_special_log("return")
	remove_child(special_town)
	special_town.queue_free()
	special_town = null
	special = null
	_restore_road()

func _special_attempt(direction: int) -> void:
	if special.terminal():
		if direction == Traffic.NORTH:
			_start_special(special.key)
		return
	var preview := special.preview(direction)
	var accepted := special.dispatch(direction)
	special_feedback = preview.text
	special_feedback_until = special.tick if accepted else special.tick + 90
	_cue("release" if accepted else "reject")
	_special_events()
	hud.queue_redraw()

func _special_tick() -> void:
	var was_terminal := special.terminal()
	special.step()
	_special_events()
	if not was_terminal and special.terminal():
		if special.completed:
			records.record_special(special)
			special_previous = {"key": [special.key, special.difficulty, special.seed_value, SpecialShift.RULES_VERSION], "score": special.score, "delay": special.delay_ticks, "summary": special.summary()}
			_save()
		_cue("bonus" if special.completed else "loss")
		_end_special_log("complete" if special.completed else "loss")
		_update_safe_area()
		special_town.sync_shift(0)
	hud.queue_redraw()

func _special_events() -> void:
	for event in special.take_events():
		_special_log("event", event)
		if event.kind == "go_around":
			special_feedback = "Go-around"
			special_feedback_until = special.tick + 120
			_cue("warning")

func _special_menu_action(action: String) -> bool:
	match action:
		"special_return":
			_end_special()
		"same_seed":
			_start_special(special.key, special.seed_value)
		"special_settings":
			_open_menu("special_settings")
		"special_apply":
			if special.difficulty != pending_difficulty:
				_start_special(special.key, special.seed_value, pending_difficulty)
				suspended = true
				menu = "pause"
				_prepare_menu()
			else:
				_finish_settings()
		_:
			if action.begins_with("difficulty_"):
				pending_difficulty = clampi(int(action.trim_prefix("difficulty_")), 0, 2)
			else:
				return false
	return true

func _special_log(kind: String, detail: Dictionary = {}) -> void:
	if playtest != null and special_log_open:
		playtest.special_event(special, kind, detail)

func _end_special_log(reason: String) -> void:
	if not special_log_open:
		return
	_special_log("end", {"reason": reason, "score": special.score, "cleared": special.cleared, "delay": special.delay_ticks, "summary": special.summary()})
	special_log_open = false
