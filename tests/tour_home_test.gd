extends SceneTree
## Exercise the launch screen across real save/reload boundaries.
var path := "user://gridlock-home-%d.cfg" % OS.get_process_id()
var game: Node3D
var checks := 0
var errors := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)
		errors += 1

func launch() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = path
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.window_active = true
	game.sound_enabled = false
	game.haptics_enabled = false
	game.reduced_motion = true
	await process_frame
	check(game.at_title and not game.model.started, "Home waits for a swipe")
	check(game.hud.action_rect("tour").size.x > game.hud.action_rect("neighborhoods").size.x, "Tour has the largest dock target")

func tap(key: String) -> void:
	var target: Rect2 = game.hud.action_rect(key)
	check(target.has_area(),"Missing control "+key)
	if not target.has_area(): return
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = target.get_center()
		event.pressed = pressed
		game._input(event)

func touch(at: Vector2, pressed: bool, cancelled := false, index := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.index = index
	event.pressed = pressed
	event.canceled = cancelled
	game._input(event)

func drag(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = at
	game._input(event)

func swipe(delta: Vector2, origin := Vector2(200, 425)) -> void:
	touch(origin, true)
	drag(origin + delta)
	touch(origin + delta, false)

func browse() -> void:
	var home := WorldTour.FIRST
	var last := Traffic.LEVEL_COUNT - 1
	var seed: int = game.model.seed_value
	var pos := Vector2(200, 425)
	swipe(Vector2(18, 0))
	swipe(Vector2(0, 94))
	swipe(Vector2(-62, -62))
	touch(pos, true)
	drag(pos + Vector2(70, 0))
	touch(pos, false, true)
	touch(pos, true)
	drag(pos + Vector2(-73, 5))
	touch(pos, true, false, 1)
	touch(pos + Vector2(-73, 5), false)
	touch(pos, false, false, 1)
	touch(pos, true)
	drag(pos + Vector2(-75, 0))
	touch(pos + Vector2(-5, -120), false)
	check(game.at_title and game.level == home and game.model.seed_value == seed, "Short, diagonal, downward, cancelled and reversed drags stay home")
	swipe(Vector2(96, 15))
	check(game.level == last and game.tour_stop == last, "Right wraps to the final stop")
	swipe(Vector2(-90, -6), game.hud.action_rect("play").get_center())
	check(game.level == home, "Left on the start button wraps forward")
	touch(pos, true)
	drag(pos - Vector2(31, 0))
	drag(pos - Vector2(124, 10))
	check(game.level == home and game.town.camera.h_offset == 0, "Reduced motion holds the current city until release")
	touch(pos - Vector2(165, 10), false)
	check(game.level == home + 1 and game.at_title and game.model.tick == 0 and game.model.commands.is_empty(), "Long swipe changes one city without playing")
	tap("next_stop")
	check(game.level == home + 2 and game.town.camera.h_offset == 0, "Next arrow selects Tokyo")
	tap("previous_stop")
	check(game.level == home + 1, "Previous arrow returns to Rio")
	tap("settings")
	swipe(Vector2(-100, 3))
	check(game.suspended and game.level == home + 1, "Sheet gestures stay in the sheet")
	tap("dismiss")
	await close()
	await launch()
	check(game.level == home + 1, "Reload restores the browsed city")
	tap("neighborhoods")
	tap("level_0")
	swipe(Vector2(-90, 0))
	check(game.level == Traffic.ORIGINAL_LEVEL_COUNT and not game.level_available(1), "Bonus follows chapter order and skips locked roads")
	swipe(Vector2(90, 0))
	check(game.level == 0 and game.tour_stop == home + 1, "Bonus stays separate")
	tap("tour")
	check(game.hud.menus.tour_map.selected == home + 1, "Map opens at the browsed city")
	tap("level_%d" % (home + 1))
	game.reduced_motion = false
	swipe(Vector2(80, 2))
	await process_frame
	swipe(Vector2(4, -76), game.hud.action_rect("tour").get_center())
	check(not game.at_title and game.model.started and game.model.commands.size() == 1, "Up over the dock starts the selected city once")
	check(game.level == home and is_zero_approx(game.town.camera.h_offset), "Starting mid-slide centers the new board immediately")
	swipe(Vector2(-90, 0))
	check(game.level == home and game.model.commands.size() == 2, "In play, horizontal swipes operate traffic")
	await close()
	await launch()

func close() -> void:
	game.queue_free()
	await process_frame

func keypress(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._input(event)

func resize_and_drive() -> void:
	game.hud.keyboard_hints = true
	game.reduced_motion = false
	keypress(KEY_RIGHT)
	root.size = Vector2i(1440, 900)
	await process_frame
	var play: Rect2 = game.hud.action_rect("play")
	check(is_equal_approx(play.get_center().x, game.hud.size.x / 2) and game.hud.menu_action_at(play.get_center()) == "play", "Wide title centers Play and its hit area")
	check(game.at_title and is_zero_approx(game.town.camera.h_offset), "Resize settles the browsing camera")
	keypress(KEY_ENTER)
	var drive: Traffic = game.model
	check(not game.at_title and drive.commands.size() == 1, "Enter starts one drive")
	keypress(KEY_D)
	check(drive.commands.size() == 2, "A horizontal key controls traffic")
	keypress(KEY_ESCAPE)
	check(game.suspended, "Escape pauses")
	root.size = Vector2i(390, 844)
	await process_frame
	check(game.suspended and game.model == drive and drive.commands.size() == 2, "Resize preserves pause and traffic")
	keypress(KEY_ESCAPE)
	check(not game.suspended and game.model == drive, "Escape resumes the same drive")

func run() -> void:
	root.size = Vector2i(390,844)
	await launch()
	check(game.level == WorldTour.FIRST, "Start in Barcelona")
	await browse()
	tap("tour")
	check(game.hud.menus.map_visible(), "Title opens the map directly")
	tap("world_list")
	tap("level_23")
	check(game.level == 23 and game.at_title, "The list prepares Tokyo")
	tap("neighborhoods")
	tap("page_1")
	tap("level_%d" % Traffic.MAPLE)
	check(game.level == Traffic.MAPLE and game.at_title, "Bonus can prepare a road from home")
	await close()
	await launch()
	check(game.level == 23 and game.model.level == 23, "A bonus visit preserves the last tour stop")
	tap("neighborhoods")
	check(game.menu_page == LevelRoute.page_of(Traffic.MAPLE), "Bonus remembers the last chapter")
	tap("tour")
	check(game.hud.menus.tour_map.selected == 23, "Map remembers Tokyo")
	tap("map_next")
	tap("neighborhoods")
	tap("tour")
	check(game.hud.menus.tour_map.selected == 24 and game.level == 23, "Browsing does not change the drive")
	tap("run_tab")
	tap("dismiss")
	await close()
	var old := ConfigFile.new()
	old.set_value("player","selected_level",3)
	old.set_value("player","unlocked_level",5)
	old.set_value("player","level_bests",[124])
	old.save(path)
	await launch()
	check(game.level == WorldTour.FIRST and game.bonus_stop == 3, "Old city selection migrates to Bonus")
	check(game.level_available(5) and game.level_bests[0] == 124, "Old scores and unlocks survive")
	tap("neighborhoods")
	check(game.hud.action_rect("level_3").has_area(), "Last bonus choice is accessible")
	await close()
	old.set_value("player","selected_level",Traffic.LEVEL_COUNT-1)
	old.save(path)
	await launch()
	check(game.level == Traffic.LEVEL_COUNT-1, "Existing tour selection survives the upgrade")
	game.at_title = false
	game.model.completed = true
	game.records.clears[str(game.level)] = true
	check(game.next_destination() == WorldTour.FIRST, "Last pin leads back to missed stops")
	for board in range(WorldTour.FIRST,Traffic.LEVEL_COUNT):
		game.records.clears[str(board)] = true
	game.hud.menus.layout()
	check(game.hud.menus.title == "Tour complete" and game.next_destination() == -1, "All 100 stamps finish the tour")
	await close()
	await launch()
	await resize_and_drive()
	await close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Tour home: %d checks, %d errors" % [checks,errors])
	quit(int(errors>0))
