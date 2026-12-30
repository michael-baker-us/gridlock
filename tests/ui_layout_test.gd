extends SceneTree
var game: Node3D
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func check_page(description: String) -> void:
	var hud: StreetHUD = game.hud
	hud.menus.layout()
	var safe := Rect2(0, hud.safe_top, hud.size.x, hud.size.y - hud.safe_top - hud.safe_bottom)
	var actions: Dictionary = hud.menus.actions
	for action in actions:
		var rect: Rect2 = actions[action]
		check(safe.grow(0.5).encloses(rect), "%s: %s fits" % [description, action])
		check(minf(rect.size.x, rect.size.y) >= StreetLayout.touch_size(root) - 0.5, "%s: %s touch dimensions" % [description, action])
		for other in actions:
			if other != action:
				check(not rect.intersects(actions[other]), "%s: separate targets %s/%s" % [description, action, other])
	if hud.menus.overlay_visible():
		if StreetLayout.wide(hud.size):
			check(hud.menus.box.get_center().is_equal_approx(hud.size / 2), description + ": centered menu")
		check(hud.menus.box.position.y >= hud.safe_top - 0.5, description + ": sheet fits safe area")
		var used: float = 0.0
		for row in hud.menus.rows:
			used += float(row.height)
		check(used <= hud.menus.body_height + 0.5, description + ": all content fits above the pinned footer")

func check_wide_arrivals() -> void:
	var model: Traffic = game.model
	var town: Town = game.town
	for lane in model.lane_count():
		if model.is_receiver(lane) or not model.lane_enabled(lane): continue
		if model.level == Traffic.GARAGE and lane == Traffic.GARAGE_LANE: continue
		check(model._spawn_incoming(lane, 2), "Spawn an incoming van on each approach")
		var van: Traffic.Vehicle = model.lanes[lane].back()
		town.sync(model, 1.0, true)
		var position: Vector3 = town.vehicles[van.id].position
		check(not root.get_visible_rect().has_point(town.camera.unproject_position(position)),
			"Level %d lane %d van enters from outside the desktop view" % [model.level, lane])
		check(van.front == model.entry_for(lane), "Framing preserves simulation progress")
		van.front = model.entrance_boundary(lane)
		town.sync(model, 1.0, true)
		var expected := model.world(lane, van.front - van.length/2) + Vector3.UP * 0.10
		check(expected.is_equal_approx(town.vehicles[van.id].position), "Van meets the queue at its actual position")

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.direct_run = true
	game.save_path = "user://gridlock-ui-layout-%d.cfg" % OS.get_process_id()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	game.window_active = true
	game.sound_enabled = false
	game.haptics_enabled = false
	for level in range(Traffic.LEVEL_COUNT):
		game._unlock_level(level)
	for resolution in [Vector2i(320,568), Vector2i(320,693), Vector2i(375,667), Vector2i(390,844), Vector2i(430,932),
			Vector2i(844,390), Vector2i(1024,768), Vector2i(1920,1080)]:
		root.size = resolution
		root.content_scale_size = StreetLayout.web_canvas(resolution)
		await process_frame
		var inset: bool = resolution.x >= 390 and resolution.y > resolution.x
		game.hud.safe_top = 60 if inset else 20
		game.hud.safe_bottom = 34 if inset else 20
		game.hud.keyboard_hints = resolution.x >= 1024
		game.at_title = true
		game.suspended = false
		check_page("Title %s" % resolution)
		for page in ["arcade","missions","trials","passport","rankings","card"]:
			game._menu_action(page)
			check_page(page + " %s" % resolution)
		game._resume()
		game.at_title = false
		for level in range(Traffic.LEVEL_COUNT):
			game.suspended = false
			game.level = level
			game._reset("layout", 1725)
			var hud: StreetHUD = game.hud
			var visible := Rect2(0,hud.safe_top+46,hud.size.x,hud.size.y-hud.safe_top-46-hud.safe_bottom-48)
			for lane in range(game.model.lane_count()):
				for segment in range(game.model.segment_count(lane)):
					var stop: float = game.model.stop_for(lane,segment)
					var tail: float = stop - game.model.capacity_for(lane,segment)*Traffic.UNIT
					for progress in [stop,tail]:
						check(visible.has_point(hud.curb_point(lane,progress)), "%s level %d: curb %d/%d fits" % [resolution,level,lane,segment])
						var at := hud.screen(lane,progress)
						var offset := hud.road_normal(lane,progress)*hud.road_offset(lane,progress)
						check(visible.has_point(at+offset) and visible.has_point(at-offset), "%s level %d: queue %d/%d fits" % [resolution,level,lane,segment])
			if resolution == Vector2i(1920,1080):
				check_wide_arrivals()
			game._suspend()
			check_page("Pause %d %s" % [level,resolution])
			var overlay: Rect2 = hud.menus.box
			var tabs: Array[Rect2] = hud.menus.tab_bounds.duplicate()
			var footer: Rect2 = hud.menus.footer_bounds
			game._menu_action("tour")
			check_page("Tour map %d %s" % [level,resolution])
			check(hud.menus.box == overlay and hud.menus.tab_bounds == tabs, "Map keeps the same sheet")
			game._menu_action("postcards")
			check_page("Postcards %d %s" % [level,resolution])
			check(hud.menus.box == overlay and hud.menus.tab_bounds == tabs, "Cards keep the same sheet")
			game._menu_action("world_list")
			check_page("Tour list %d %s" % [level,resolution])
			game._menu_action("neighborhoods")
			check_page("Levels %d %s" % [level,resolution])
			check(hud.menus.box == overlay and hud.menus.tab_bounds == tabs and hud.menus.footer_bounds == footer, "Levels keeps the exact sheet and tabs")
			game._menu_action("specials")
			check_page("Specials %s" % resolution)
			check(hud.menus.box == overlay and hud.menus.tab_bounds == tabs and hud.menus.footer_bounds == footer, "Specials keeps the exact sheet and tabs")
			game._menu_action("settings")
			check_page("Settings %s" % resolution)
			if level == WorldTour.FIRST:
				game.pending_flow = true
				game.pending_difficulty = ArrivalDirector.Difficulty.RUSH_HOUR
				check_page("Rush Hour settings %s" % resolution)
				game.pending_difficulty = game.difficulty
				game.pending_flow = game.continuous_flow
			check(hud.menus.box == overlay and hud.menus.tab_bounds == tabs and hud.menus.footer_bounds == footer, "Settings keeps the exact sheet and tabs")
			game._menu_action("conditions")
			check_page("Conditions %s" % resolution)
			if level == WorldTour.FIRST:
				game.live._retry_after[level] = int(Time.get_unix_time_from_system()) + 120
				game._menu_action("live_city")
				check_page("Live conditions %s" % resolution)
				check(hud.menus.actions.has("city_source") and hud.menus.actions.has("live_city"),"Live attribution and switch fit")
				game._menu_action("live_city")
			check(hud.menus.box == overlay and hud.menus.tab_bounds == tabs and hud.menus.footer_bounds == footer, "Weather keeps the exact sheet and tabs")
			game._menu_action("run_tab")
			check_page("Run %s" % resolution)
			game._resume()
			game.model.failed_lane=0
			game.model.failed_segment=0
			check_page("Result %d %s" % [level,resolution])
			if level == WorldTour.FIRST:
				game.replay_result = {"score": 1234, "wait_ticks": 321, "cleared": 10}
				check_page("Replay result %s" % resolution)
				game.replay_result = {}
		for key in SpecialShift.KEYS:
			game._start_special(key,1725)
			check_page(key + " running")
			game._suspend()
			check_page(key + " pause")
			var special_box: Rect2 = game.hud.menus.box
			var special_tabs: Array[Rect2] = game.hud.menus.tab_bounds.duplicate()
			var special_footer: Rect2 = game.hud.menus.footer_bounds
			game._menu_action("special_settings")
			check_page(key + " settings")
			check(game.hud.menus.box == special_box and game.hud.menus.tab_bounds == special_tabs and game.hud.menus.footer_bounds == special_footer, key + " settings retains sheet")
			game._menu_action("conditions")
			check_page(key + " conditions")
			check(game.hud.menus.box == special_box and game.hud.menus.tab_bounds == special_tabs and game.hud.menus.footer_bounds == special_footer, key + " weather retains sheet")
			game._menu_action("run_tab")
			game._resume()
			game.special.failed = true
			check_page(key + " result")
			check(game.hud.menus.box == special_box, key + " result retains sheet")
			game._end_special()
		game._resume()
		game._start_daily()
		game._suspend()
		check_page("Daily pause " + str(resolution))
		var daily_box: Rect2 = game.hud.menus.box
		game._menu_action("settings")
		check_page("Daily settings " + str(resolution))
		check(game.hud.menus.box == daily_box, "Daily settings retains sheet")
		game._menu_action("conditions")
		check_page("Daily conditions " + str(resolution))
		check(game.hud.menus.box == daily_box, "Daily conditions retains sheet")
		game._resume()
		game.model.failed_lane = 0
		game.model.failed_segment = 0
		check_page("Daily result " + str(resolution))
		check(game.hud.menus.box == daily_box, "Daily result retains sheet")
		game._leave_daily()
	var path: String = game.save_path
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("UI layout: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
