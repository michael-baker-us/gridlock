extends SceneTree
## Run with a renderer. Exercise the isolated preview and terrain viewports.
var game: Node3D
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func touch(point: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.position = point
	ev.pressed = down
	game._input(ev)

func draw_frame() -> void:
	game.hud.queue_redraw()
	await process_frame
	RenderingServer.force_draw()

func check_tour_resize(map: TourMap) -> void:
	# Shrink from side-by-side to a stacked preview with exposed margins.
	for window_size in [Vector2i(960,720), Vector2i(850,720), Vector2i(620,790)]:
		root.size = window_size
		root.content_scale_size = StreetLayout.web_canvas(window_size)
		await draw_frame()
		await draw_frame()
		if StreetLayout.wide(game.hud.size): continue
		var sheet: Rect2 = game.hud.menus.box
		check(sheet.position.x > 16 and map.preview_bounds.end.y <= sheet.position.y, "Stacked Tour leaves side margins")
		var frame := root.get_texture().get_image()
		for fraction in [0.65, 0.9]:
			var sky := map.preview.sky_color.gradient.sample(fraction)
			for x in [8, frame.get_width() - 9]:
				var pixel := frame.get_pixel(x, int(frame.get_height() * fraction))
				check(absf(pixel.r - sky.r) < 0.06 and absf(pixel.g - sky.g) < 0.06 and absf(pixel.b - sky.b) < 0.06,
					"Tour sky covers the streets beside the sheet at %s, x=%d" % [window_size, x])

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Tour scenes require a rendering display")
		quit(1)
		return
	root.size = Vector2i(390,844)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://tour-scenes-%d.cfg" % OS.get_process_id()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.window_active = true
	game.hud.safe_top = 55
	game.hud.safe_bottom = 34
	game.sound_enabled = false
	game.haptics_enabled = false
	game.reduced_motion = true
	game._menu_action("tour")
	await draw_frame()
	var map: TourMap = game.hud.menus.tour_map
	var tick: int = game.model.tick
	var preview := map.preview
	var terrain := map.terrain
	check(preview.own_world_3d and terrain.own_world_3d,"Both cameras isolated")
	check(not preview.is_processing() and not terrain.is_processing(),"Reduced motion holds both scenes still")
	var angle := preview.yaw
	var spin: Vector2 = game.hud.action_rect("map_spin").get_center()
	touch(spin,true)
	touch(spin,false)
	check(is_equal_approx(preview.yaw,angle+PI/2),"Button turns the island one quarter turn without motion")
	var from := map.preview_bounds.get_center()
	var to := from + Vector2(root.size.x*0.25,0)
	touch(from,true)
	var drag := InputEventScreenDrag.new()
	drag.position = to
	game._input(drag)
	touch(to,false)
	check(is_equal_approx(preview.yaw,angle+PI) and game.suspended,"Drag turns the island without closing the sheet")
	var signatures := {}
	var gallery := Image.create_empty(6*195,WorldTour.SETS.size()*138,false,Image.FORMAT_RGB8)
	for board in range(WorldTour.FIRST,Traffic.LEVEL_COUNT):
		map.focus(board)
		await draw_frame()
		check(preview.board==board and preview.car.visible,"Correct diorama %d"%board)
		check(terrain.chunks.size()>0 and terrain.chunks.size()<=35,"Bounded terrain tiles %d"%board)
		var frame := root.get_texture().get_image()
		var photo := frame.get_region(Rect2i(0,0,390,int(map.preview_bounds.end.y)-1))
		var signature := hash(photo.get_data())
		check(not signatures.has(signature),"Distinct preview %d"%board)
		signatures[signature] = true
		photo.convert(Image.FORMAT_RGB8)
		photo.resize(195,138,Image.INTERPOLATE_BILINEAR)
		var index := board - WorldTour.FIRST
		gallery.blit_rect(photo,Rect2i(0,0,195,138),Vector2i(index%6*195,index/6*138))
	if "--gallery" in OS.get_cmdline_user_args():
		gallery.save_png("user://tour-scenes.png")
		print(ProjectSettings.globalize_path("user://tour-scenes.png"))
	game.reduced_motion = false
	game._menu_action("map_world")
	await draw_frame()
	var pos := preview.car.position
	var plane := terrain.plane.position
	await process_frame
	await process_frame
	check(pos!=preview.car.position and plane!=terrain.plane.position,"Car and plane travel")
	check(game.model.tick==tick and game.model.commands.is_empty(),"Map never dispatches traffic")
	await check_tour_resize(map)
	game._menu_action("world_list")
	await draw_frame()
	await process_frame
	check(not is_instance_valid(preview) and not is_instance_valid(terrain),"List releases both scenes")
	game.queue_free()
	await process_frame
	print("Tour scenes: %d previews, %d checks, %d failures"%[signatures.size(),checks,failures])
	quit(int(failures>0))
