extends SceneTree
## Exercise real menu input, including dense European and Pacific stops.
var game: Node3D
var map: TourMap
var failures := 0
var checks := 0
var paths := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func touch(point: Vector2, down: bool, id: int = 0, cancel: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.pressed = down
	event.index = id
	event.canceled = cancel
	game._input(event)

func tap(action: String) -> void:
	var rect: Rect2 = game.hud.action_rect(action)
	check(rect.has_area(), "Missing button " + action)
	if not rect.has_area(): return
	touch(rect.get_center(),true)
	touch(rect.get_center(),false)

func drag(from: Vector2, to: Vector2) -> void:
	touch(from,true)
	var event := InputEventScreenDrag.new()
	event.position = to
	event.index = 0
	game._input(event)
	touch(to,false)

func find_marker(board: int) -> Dictionary:
	for marker in map.markers:
		if board in marker.boards: return marker
	return {}

func validate_targets() -> void:
	var targets: Dictionary = game.hud.menus.actions
	for label in map._labels:
		check(map.bounds.encloses(label.rect), "City name fits the map")
		var action: String = game.hud.menu_action_at(label.rect.get_center()+game.hud.motion.offset())
		if game.hud.menus.map_visible():
			check(action == label.action, "City name selects the matching pin")
		else:
			check(not action.begins_with("pin_"), "Hidden city names cannot capture list taps")
	var occupied: Array[Rect2] = []
	for action in targets:
		var rect: Rect2 = targets[action]
		check(minf(rect.size.x,rect.size.y)>=StreetLayout.touch_size(root)-0.5,"Small target " + action)
		if action.begins_with("pin_"):
			check(map.bounds.encloses(rect),"Pin stays within the map")
		for other in occupied:
			check(not rect.intersects(other),"Overlapping controls " + action + " at " + str(root.size))
		occupied.append(rect)

func locate(board: int) -> void:
	tap("map_world")
	for i in range(5):
		game.hud.menus.layout()
		validate_targets()
		var marker := find_marker(board)
		check(not marker.is_empty(), "Zoom lost %s at %s step %d" % [Traffic.LEVEL_NAMES[board],root.size,i])
		if marker.is_empty(): return
		var before := map.zoom
		tap(marker.action)
		if marker.boards.size()==1:
			check(map.selected==board and game.hud.action_rect("level_%d"%board).has_area(),"Selected the intended pin")
			paths += 1
			return
		check(map.zoom>before,"Each cluster must zoom in")
	check(false,"Could not isolate " + Traffic.LEVEL_NAMES[board])

func _run() -> void:
	var mask: Image = load(TourRelief.MASK)
	check(mask.get_width()==TourRelief.RESOLUTION and mask.get_height()==TourRelief.RESOLUTION/2, "Full map mask included")
	check(mask.get_format()==Image.FORMAT_L8, "Single-channel CPU coastline grid")
	check(mask.get_pixel(1030,510).r==0.0 and mask.get_pixel(1140,390).r==1.0, "Ocean and land occupy the correct cells")
	game = load("res://scenes/main.tscn").instantiate()
	var path := "user://tour-map-%d.cfg" % OS.get_process_id()
	game.save_path = path
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	await process_frame
	game.window_active = true
	game.sound_enabled = false
	game.haptics_enabled = false
	map = game.hud.menus.tour_map
	var original: Traffic = game.model
	tap("tour")
	check(game.hud.menus.map_visible(),"World Tour opens the map")
	for size in [Vector2i(320,568), Vector2i(320,693), Vector2i(375,667), Vector2i(390,844), Vector2i(430,932),
			Vector2i(844,390), Vector2i(1280,720)]:
		root.size = size
		root.content_scale_size = StreetLayout.web_canvas(size)
		await process_frame
		for board in range(WorldTour.FIRST,Traffic.LEVEL_COUNT):
			locate(board)
		game.hud.menus.layout()
		var sheet: Rect2 = game.hud.menus.box
		if size.x > size.y:
			check(sheet.get_center().is_equal_approx(game.hud.size / 2), "Tour stays centered with the city beside it")
			check(game.hud.action_rect("map_spin").end.x < sheet.position.x, "Spin stays beside the map")
		var zoom := map.zoom
		var center := map.center
		tap("postcards")
		game.hud.menus.layout()
		validate_targets()
		check(map.cards and game.hud.menus.box==sheet and game.hud.action_rect("tour_daily").has_area(), "Cards stay in the Tour sheet")
		tap("world_map")
		check(map.selected==Traffic.LEVEL_COUNT-1 and map.zoom==zoom and map.center==center, "Postcard preserves selected stop and camera")
		tap("world_list")
		game.hud.menus.layout()
		validate_targets()
		check(not game.hud.menus.map_visible() and game.hud.action_rect("level_%d"%(Traffic.LEVEL_COUNT-1)).has_area(),"List opens on the same destination")
		tap("world_map")
		game.hud.menus.layout()
		check(game.hud.menus.box==sheet and center==map.center and zoom==map.zoom,"List preserves framing")
	tap("map_next")
	check(map.selected==WorldTour.FIRST,"Next wraps to Barcelona")
	tap("map_prev")
	check(map.selected==Traffic.LEVEL_COUNT-1,"Previous wraps to the last city")
	tap("map_world")
	tap("map_plus")
	check(map.zoom==2.0,"One-thumb zoom in")
	var start := map.center
	# Like rect_for(), use the displayed position during a menu transition.
	var middle: Vector2 = map.bounds.get_center()+game.hud.motion.offset()
	drag(middle,middle+Vector2(20,92))
	check(map.center!=start and game.suspended and game.menu_drag_offset==0,"Map pan does not dismiss the sheet")
	tap("map_minus")
	check(map.center==TourMap.HOME and map.zoom==1,"Zoom out restores overview")
	var pin: Vector2 = map.markers.front().at+game.hud.motion.offset()
	touch(pin,true)
	touch(pin,false,0,true)
	check(map.zoom==1,"Cancelled presses do not zoom")
	touch(pin,true)
	touch(pin,true,1)
	touch(pin,false)
	touch(pin,false,1)
	check(map.zoom==1 and game.suspended,"Second touch cancels selection")
	locate(64)
	check(game.model==original and original.tick==0 and original.commands.is_empty(),"Browsing keeps the original traffic frozen")
	tap("level_64")
	check(game.at_title and not game.suspended and game.level==64,"Confirmation prepares London at title")
	tap("play")
	var opening: Array = game.model.commands.duplicate()
	check(opening.size() == 1 and game.model.is_green(Traffic.SOUTH), "Tap starts one vertical phase")
	tap("pause")
	tap("tour")
	check(game.hud.menus.map_visible() and map.selected==64,"Reopen on current board")
	locate(27)
	var model: Traffic = game.model
	var handle: Vector2 = game.hud.menus.box.position+game.hud.motion.offset()
	drag(handle+Vector2(120,12),handle+Vector2(120,110))
	check(not game.suspended and game.model==model and game.level==64 and model.commands == opening,"Pulling handle keeps London and sends no traffic")
	tap("pause")
	tap("tour")
	locate(27)
	tap("level_27")
	check(not game.suspended and game.level==27 and game.model.commands.is_empty(),"Switch from pause without leaking a swipe")
	tap("pause")
	tap("neighborhoods")
	check(not game.hud.menus.map_visible() and game.menu_page==0,"Bonus starts on Basics")
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Tour map: %d routes, %d checks, %d failures" % [paths, checks, failures])
	quit(int(failures>0))
