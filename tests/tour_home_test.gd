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

func close() -> void:
	game.queue_free()
	await process_frame

func run() -> void:
	root.size = Vector2i(390,844)
	await launch()
	check(game.level == WorldTour.FIRST, "Start in Barcelona")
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
	check(game.hud.menus.title == "Tour complete" and game.next_destination() == -1, "All 48 stamps finish the tour")
	await close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Tour home: %d checks, %d errors" % [checks,errors])
	quit(int(errors>0))
