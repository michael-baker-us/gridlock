extends SceneTree

# Render the real HUD over a frozen scene. In particular, do not sync the
# town between captures. Its physical road arrows have their own test.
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

func capture() -> Image:
	game.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run() -> void:
	root.size = Vector2i(390,844)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://quiet-hud-%d.cfg" % OS.get_process_id()
	game.direct_run = true
	root.add_child(game)
	for i in 5: await process_frame
	game.sound_enabled = false
	game.haptics_enabled = false
	game.set_process(false)
	game.set_physics_process(false)
	game.window_active = true
	game.at_title = false
	game.level = 21
	game.difficulty = 2
	game.continuous_flow = true
	game._reset("test",1725)
	game.suspended = false
	var hud: StreetHUD = game.hud
	var m: Traffic = game.model
	await capture()
	check(not hud.notice_rect.has_area() and hud.readout_rect.has_area(), "The first swipe hint fits inside the score strip")
	m.started = true
	m.phase.target = -1
	game.ring_pulses.fill(0.0)
	var idle := await capture()
	var street := Rect2i(0,100,idle.get_width(),idle.get_height()-100)
	var header := Rect2i(0,0,idle.get_width(),100)
	m.phase.target = Traffic.NORTH
	m.phase.green_at = 0
	game.ring_pulses.fill(1.0)
	game.ring_kinds.fill("release")
	game.score_pulse = 0.23
	game.record_pulse = 0.61
	game.score_display = 1700
	var active := await capture()
	check(idle.get_region(header).get_data() != active.get_region(header).get_data(), "The header acknowledges a change")
	check(idle.get_region(street).get_data() == active.get_region(street).get_data(), "No phase switches, rings or floating scores on the board")
	var stop := m.stop_for(0,0)
	var end := stop - m.capacity_for(0,0)*Traffic.UNIT
	var transform := hud.get_global_transform_with_canvas()
	var bounds := Rect2(transform * hud.curb_point(0,stop),Vector2.ZERO)
	for i in 13:
		bounds = bounds.expand(transform * hud.curb_point(0,lerpf(stop,end,i/12.0)))
	bounds = bounds.grow(9)
	var limit := m.pressure_limit(0,0)
	m.pressure[0][0] = int(limit*0.32)
	var early := await capture()
	m.pressure[0][0] = int(limit*0.87)
	m.urgent_queues[Vector2i(0,0)] = true
	game.reduced_motion = true
	var urgent := await capture()
	var outside := 0
	var early_pixels := 0
	var urgent_pixels := 0
	for y in range(street.position.y,street.end.y):
		for x in street.size.x:
			var changed := active.get_pixel(x,y) != urgent.get_pixel(x,y)
			var waiting := active.get_pixel(x,y) != early.get_pixel(x,y)
			if changed: urgent_pixels += 1
			if waiting: early_pixels += 1
			if (changed or waiting) and not bounds.has_point(Vector2(x,y)): outside += 1
	check(early_pixels > 0, "Ordinary waits are visible")
	check(urgent_pixels > early_pixels, "The urgent cue gains visible area even with reduced motion")
	check(outside == 0, "Every changed street pixel belongs to the affected curb (%d outside)" % outside)
	m.pressure[0][0] = 0
	m.urgent_queues.clear()
	var cleared := await capture()
	check(active.get_region(street).get_data() == cleared.get_region(street).get_data(), "No lingering badges or paint after release")
	print("Quiet HUD: %d checks, %d failures" % [checks, failures])
	game.queue_free()
	await process_frame
	quit(int(failures > 0))
