extends SceneTree
## Run with a display and --fixed-fps 60 to inspect intermediate animation frames.
var game: Node3D
var hud: StreetHUD
var motion: StreetMotion
var checks := 0
var failures := 0
var frame := 0
var snapshots := ""

func _initialize() -> void:
	call_deferred("_run")

func check(valid: bool, message: String) -> void:
	checks += 1
	if not valid:
		failures += 1
		push_error(message)

func frames(count: int) -> void:
	for i in range(count):
		await RenderingServer.frame_post_draw
		if not snapshots.is_empty() and frame%2==0:
			root.get_texture().get_image().save_png(snapshots.path_join("%04d.png"%frame))
		frame += 1
		await process_frame

func touch(at: Vector2, down: bool, cancel := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	event.canceled = cancel
	game._input(event)

func drag(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = at
	game._input(event)

func target(action: String) -> Vector2:
	var rect := hud.action_rect(action)
	check(rect.has_area(),"Available "+action)
	return rect.get_center()

func tap(action: String) -> void:
	var at := target(action)
	touch(at,true)
	touch(at,false)

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Use a renderer for the motion fixture")
		quit(1)
		return
	root.size = Vector2i(390,844)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://motion-%d.cfg"%OS.get_process_id()
	root.add_child(game)
	game.set_physics_process(false)
	game.window_active = true
	game.sound_enabled = false
	game.haptics_enabled = false
	game.reduced_motion = false
	game.time_choice = TownConditions.TimeOfDay.DAY
	game.weather_choice = TownConditions.Weather.CLEAR
	game._change_conditions()
	hud = game.hud
	motion = hud.motion
	if "--frames" in OS.get_cmdline_user_args():
		snapshots = ProjectSettings.globalize_path("res://build/release-%s/verification/frames"%ProjectSettings.get_setting("application/config/version"))
		DirAccess.make_dir_recursive_absolute(snapshots)
	await frames(26)
	var center := Vector2(204,454)
	var dock := target("tour")
	touch(center,true)
	drag(center-Vector2(19,1))
	await frames(2)
	check(game.town.camera.h_offset>0 and game.level==WorldTour.FIRST, "Drag pans the street before selecting")
	touch(center,false,true)
	await frames(12)
	check(is_zero_approx(game.town.camera.h_offset) and game.level==WorldTour.FIRST,"Cancelled drag recenters")
	touch(center,true)
	drag(center-Vector2(111,2))
	touch(center-Vector2(111,2),false)
	await frames(4)
	check(game.level==WorldTour.FIRST+1 and game.town.camera.h_offset<0 and dock==target("tour"),"Incoming city slides behind the stationary title")
	await frames(20)
	check(is_zero_approx(game.town.camera.h_offset) and game.model.tick==0 and game.at_title,"Street settles before play")
	tap("previous_stop")
	await frames(4)
	check(game.level==WorldTour.FIRST and game.town.camera.h_offset>0, "Reverse slide enters from the left")
	tap("next_stop")
	await frames(2)
	check(game.level==WorldTour.FIRST+1 and game.town.camera.h_offset<0, "A second selection interrupts the first")
	var settings := target("settings")
	touch(settings,true)
	check(motion.pressure("settings")>0,"Down has immediate feedback")
	await frames(7)
	check(is_equal_approx(motion.pressure("settings"),1.0) and settings==target("settings"),"Fully down with stable target")
	touch(settings,false)
	check(game.suspended and game.menu=="settings" and is_zero_approx(game.town.camera.h_offset),"Opening a menu restores the camera")
	await frames(4)
	check(motion.sheet.position.y>0 and motion.sheet.position.y<hud.menus.box.size.y,"Sheet enters")
	var sound := target("sound")
	check(hud.menu_action_at(sound)=="sound","Visible target maps through translation")
	touch(sound,true)
	await frames(13)
	check(motion.sheet.position.y==0,"Sheet comes to rest")
	touch(sound,false)
	check(game.sound_enabled,"Press captured mid-slide activates on release")
	await frames(20)
	check(is_zero_approx(motion.depth) and is_zero_approx(motion.switch_left),"Release and switch settle")
	var before := motion.indicator
	var levels := target("neighborhoods")
	touch(levels,true)
	await frames(5)
	touch(levels,false)
	await frames(4)
	check(motion.indicator.position.x<before.position.x and motion.indicator.position.x>hud.action_rect("neighborhoods").position.x,"Tab indicator crosses the rail")
	check(motion.sheet.position==Vector2.ZERO,"Changing tabs keeps the sheet fixed")
	await frames(23)
	var grip := hud.menus.box.position+Vector2(120,12)
	touch(grip,true)
	for i in range(1,7):
		drag(grip+Vector2.DOWN*i*7)
		await frames(1)
	touch(grip+Vector2.DOWN*42,false)
	await frames(3)
	check(game.suspended and motion.sheet.position.y>0 and motion.sheet.position.y<42,"Short pull returns smoothly")
	await frames(15)
	check(motion.sheet.position.y==0,"Short pull settles")
	touch(grip,true)
	for i in range(1,9):
		drag(grip+Vector2.DOWN*i*16)
		await frames(1)
	touch(grip+Vector2.DOWN*128,false)
	await frames(4)
	check(not game.suspended and motion.sheet.visible and motion.sheet.position.y>128,"Closing follows the pull while input resumes")
	await frames(18)
	check(not motion.sheet.visible and game.model.commands.is_empty(),"Closed sheet sends no traffic")
	var play := target("play")
	touch(play,true)
	await frames(7)
	touch(play,false)
	await frames(15)
	check(not game.at_title and not motion.title.visible,"Title exits")
	var pause := target("pause")
	touch(pause,true)
	await frames(6)
	check(motion.pressure("pause")==1.0 and not game.suspended,"Pause defers until release")
	touch(pause,false)
	await frames(28)
	tap("resume")
	await frames(3)
	tap("pause")
	await frames(18)
	check(game.suspended and motion.sheet.visible and motion.sheet.position.y==0,"Reopening interrupts exit")
	var paused_tick: int = game.model.tick
	game.reduced_motion = true
	tap("settings")
	await frames(3)
	check(motion.indicator==hud.action_rect("settings"),"Reduced motion jumps to the selected tab")
	check(game.model.tick == paused_tick, "Settings keeps traffic paused")
	tap("dismiss")
	await frames(2)
	check(not motion.sheet.visible,"Reduced motion dismisses immediately")
	tap("pause")
	paused_tick = game.model.tick
	await frames(2)
	check(motion.sheet.position==Vector2.ZERO and motion.sheet.visible,"Reduced motion opens immediately")
	var resume := target("resume")
	touch(resume,true)
	touch(resume,false,true)
	await frames(3)
	check(game.suspended and motion.pressure("resume")==0,"Cancelled press returns without activation")
	check(game.model.tick==paused_tick and game.model.commands == [Vector2i(0,Traffic.NORTH)],"Only Play sends traffic, paused presentation freezes the road")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.queue_free()
	await process_frame
	print("UI motion: %d checks, %d failures"%[checks,failures])
	quit(int(failures>0))
