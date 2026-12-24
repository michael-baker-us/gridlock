class_name StreetHUD
extends StreetCanvas

const AMBER := Color("#ffcb77")
const RED := Color("#e76653")
var game: Node3D
var safe_top := 20.0
var safe_bottom := 20.0
var menus: StreetMenus
var motion := StreetMotion.new()
var readout_rect := Rect2()
var notice_rect := Rect2()
var protected_areas: Array[Rect2] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	motion.setup(self, game)
	menus = StreetMenus.new(self, game)

func screen(lane: int, progress: float) -> Vector2:
	var position: Vector3 = game.model.world(lane, progress) + Vector3(0, 0.10, 0)
	return game.town.camera.unproject_position(position)

func junction(which: int) -> Vector2:
	return game.town.camera.unproject_position(game.model.centers[which] + Vector3(0, 0.10, 0))

func travel_direction(direction: int) -> Vector2:
	var camera: Camera3D = game.special_town.camera if game.special != null else game.town.camera
	return (camera.unproject_position(Traffic.DIRECTIONS[direction]) - camera.unproject_position(Vector3.ZERO)).normalized()

func road_direction(lane: int, progress: float = INF) -> Vector2:
	if not is_inf(progress) and (game.model.roads[lane].route != null or (game.model.roads[lane].bend != null and progress < game.model.roads[lane].bend_end)):
		return (screen(lane, progress + 0.04) - screen(lane, progress - 0.04)).normalized()
	return travel_direction(game.model.roads[lane].direction)

func road_normal(lane: int, progress: float = INF) -> Vector2:
	if game.model.multi_lane():
		var at: float = game.model.stop_for(lane) if is_inf(progress) else progress
		var point: Vector3 = game.model.world(lane, at)
		var heading: Vector3 = game.model.heading_at(lane, at - 0.01)
		var side := -1.0 if (game.model.level == Traffic.STATION and lane == 0) or (not game.model.tour.is_empty() and game.model.tour.left) else 1.0
		return (game.town.camera.unproject_position(point + heading.cross(Vector3.UP) * side) - game.town.camera.unproject_position(point)).normalized()
	return road_direction(lane, progress).orthogonal()

func road_offset(lane: int, progress: float = INF) -> float:
	var at := 0.0 if is_inf(progress) else progress
	var world_point: Vector3 = game.model.world(lane, at) + Vector3(0, 0.10, 0)
	var travel: Vector3 = Traffic.DIRECTIONS[game.model.roads[lane].direction]
	if not is_inf(progress) and (game.model.roads[lane].route != null or (game.model.roads[lane].bend != null and progress < game.model.roads[lane].bend_end)):
		travel = game.model.heading_at(lane, at)
	var edge: Vector2 = game.town.camera.unproject_position(world_point + travel.cross(Vector3.UP).normalized() * Traffic.CROSS_HALF)
	return absf((edge - screen(lane, at)).dot(road_normal(lane, progress))) + 5.0

func direction_arrow(at: Vector2, direction: Vector2, color: Color, scale_factor: float = 1.0) -> void:
	var normal := Vector2(-direction.y, direction.x)
	var tip := at + direction * 9.0 * scale_factor
	var tail := at - direction * 9.0 * scale_factor
	draw_line(tail, tip, color, 3.0 * scale_factor, true)
	draw_line(tip, tip - direction * 7.0 * scale_factor + normal * 6.0 * scale_factor, color, 3.0 * scale_factor, true)
	draw_line(tip, tip - direction * 7.0 * scale_factor - normal * 6.0 * scale_factor, color, 3.0 * scale_factor, true)

func pause_rect() -> Rect2:
	return StreetLayout.pause_rect(size, safe_top, StreetLayout.touch_size(get_viewport()))

func action_rect(action: String) -> Rect2:
	return menus.rect_for(action)

func menu_action_at(at: Vector2) -> String:
	return menus.action_at(at)

func page_levels(page: int) -> Array:
	return LevelRoute.page_levels(page)

func _draw() -> void:
	if game == null or game.model == null or game.town == null:
		return
	readout_rect = Rect2()
	protected_areas.clear()
	notice_rect = Rect2()
	menus.sync_layers()
	if game.film.view != null:
		_replay_frame()
		return
	if game.special != null:
		_draw_special()
		return
	var model: Traffic = game.model
	for lane in range(model.lane_count()):
		if not model.lane_enabled(lane):
			continue
		for segment in range(model.segment_count(lane)):
			_draw_queue(lane, segment)
	for crossing in range(model.crossing_count()):
		_draw_available_groups(crossing)
		if model.blocked_crossings[crossing]:
			_draw_blocked_crossing(crossing, AMBER)
		if crossing in model.gate_crossings and model.started and (model.gate_state != Traffic.OPEN or model.gate_due - model.tick <= 180):
			var badge := Rect2(junction(crossing) + Vector2(-45, -26), Vector2(90, 18))
			protected_areas.append(badge)
			panel(badge, INK, 6)
			var status := "CLOSING"
			if model.gate_state == Traffic.CLOSED:
				status = "CLOSED %ds" % ceili(float(model.gate_duration - model.tick + model.gate_started) / 60.0)
			elif model.gate_state == Traffic.OPEN:
				status = "CLOSE %ds" % ceili(float(model.gate_due - model.tick) / 60.0)
			label(badge.get_center() + Vector2(0, 4), status, 12, AMBER, true, true)
	if model.level == Traffic.GARAGE and model.started and model.due[Traffic.GARAGE_LANE] - model.tick <= 180:
		var at := screen(Traffic.GARAGE_LANE, -7.0) + Vector2(0, -22)
		var eta: int = maxi(0, model.due[Traffic.GARAGE_LANE] - model.tick)
		var count := model.garage_wave_size() - model.garage_spawned % model.garage_wave_size()
		panel(Rect2(at - Vector2(43, 9), Vector2(86, 18)), INK, 6)
		label(at + Vector2(0, 4), "%d OUT · %ds" % [count, ceili(eta / 60.0)], 11, AMBER, true, true)
	for closure in model.local_gates:
		if closure.kind == "convert" and closure.state == Traffic.CLOSED:
			continue
		if not game.is_terminal() and model.started and (closure.state != Traffic.OPEN or closure.due - model.tick <= 180):
			var status := "CLOSING"
			if closure.state == Traffic.OPEN:
				status = "CLOSE %ds" % ceili(maxi(0, closure.due - model.tick) / 60.0)
			elif closure.state == Traffic.CLOSED:
				status = "CLOSED %ds" % ceili(model.closure_remaining(closure.crossing) / 60.0)
			var badge := Rect2(junction(closure.crossing) + Vector2(-45, -26), Vector2(90, 18))
			if closure.kind == "walk":
				# Clear the far corner even when the camera fits a tall phone.
				var corner := model.centers[closure.crossing] + Town.Scramble.diagonal(1) * 4.25 + Vector3.UP * 0.75
				badge.position.y = game.town.camera.unproject_position(corner).y - 23
				if closure.state == Traffic.OPEN:
					status = "WALK IN %ds" % ceili((closure.due - model.tick) / 60.0)
				elif closure.state == Traffic.DRAINING:
					status = "CLEARING"
				else:
					status = "WALK %ds" % ceili(model.closure_remaining(closure.crossing) / 60.0)
			protected_areas.append(badge)
			panel(badge, INK, 6)
			label(badge.get_center() + Vector2(0, 4), status, 12, AMBER, true, true)
	if model.level == Traffic.INCIDENT:
		for cars in model.lanes:
			for car: Traffic.Vehicle in cars:
				if car.service != 0 and not car.scored:
					var at := screen(car.lane, car.front - car.length / 2.0) + Vector2(0, -22)
					var badge := Rect2(at - Vector2(21, 8), Vector2(42, 16))
					protected_areas.append(badge)
					panel(badge, INK, 6)
					label(at + Vector2(0, 4), "POLICE" if car.service == 1 else "TOW", 10, MINT, true, true)
	if game.is_terminal():
		if model.overloaded and model.failed_lane >= 0:
			_draw_pressure(model.failed_lane, model.failed_segment, 1.0)
		for crossing in range(model.crossing_count()):
			if model.blocked_crossings[crossing]:
				_draw_blocked_crossing(crossing, RED)
	if game.suspended or game.is_terminal() or game.at_title:
		menus.draw_backdrop()
		return
	if not model.tour.is_empty(): _city_feedback(model)
	_draw_feedback()
	_draw_awards()
	_draw_scoreboard(size.x)
	if not model.tour.is_empty(): _city_status(model)
	_draw_direction_hint(size.x, size.y)
	if game.finger != -2 and not game.committed and game.preview_direction < 0:
		draw_arc(game.origin, 13, 0, TAU, 24, Color(CREAM, 0.48), 2, true)
	_draw_controls()

func _draw_queue(lane: int, segment: int) -> void:
	var model: Traffic = game.model
	var stop := model.stop_for(lane, segment)
	var capacity := model.capacity_for(lane, segment)
	var end := stop - capacity * Traffic.UNIT
	var used := model.occupancy(lane, segment)
	var warning: int = model.warning[lane][segment]
	var outward := -road_direction(lane, end)
	var bent := model.roads[lane].curves_between(end, stop)
	var straight_normal := road_normal(lane, stop - 0.05)
	var straight_shoulder := road_offset(lane, stop - 0.05)
	var gate := model.local_gate(model.roads[lane].crossings[segment])
	if gate != null and gate.kind == "walk":
		straight_shoulder -= 6.0
	if not model.automatic_crossing(model.roads[lane].crossings[segment]) and Traffic.same_phase(model.green_direction,model.direction_at(lane, segment)) and model.failed_lane < 0 and not model.completed:
		var marker := screen(lane, stop) + straight_normal * straight_shoulder
		var along := road_direction(lane, stop - 0.05)
		draw_line(marker - along * 7, marker + along * 7, INK, 8, true)
		if model.gate_blocked(model.roads[lane].crossings[segment], lane) or model.held_exit_direction(lane, segment) >= 0:
			draw_circle(marker, 8, INK)
			for sign_value in [-1, 1]:
				var diagonal := Vector2(4, 4 * sign_value)
				draw_line(marker - diagonal, marker + diagonal, AMBER, 2.5, true)
		elif model.changing_phase():
			for side in [-1,1]:
				draw_line(marker+along*side*2, marker+along*side*6, AMBER, 4, true)
		else:
			draw_line(marker - along * 6, marker + along * 6, MINT, 4, true)
	for i in range(capacity):
		var progress := stop - (i + 0.5) * Traffic.UNIT
		var heading := road_direction(lane, progress) if bent else -outward
		var offset := road_normal(lane, progress) * road_offset(lane, progress) if bent else straight_normal * straight_shoulder
		var at := screen(lane, progress) + offset
		var occupied_color := CREAM if game.town.time_of_day == TownConditions.TimeOfDay.NIGHT else INK
		var color := AMBER if i < used and warning > 0 else (occupied_color if i < used else Color(occupied_color, 0.28))
		draw_line(at - heading * 5, at + heading * 5, color, 3.2, true)
	if model.spillback and segment + 1 == model.segment_count(lane) and model.roads[lane].receiver < 0:
		# Two stripes mark the receiving space at a backed-up city exit.
		var exit := model.outlet_for(lane)
		var normal := road_normal(lane, exit) * 6.0
		for step in [0.08, 0.31]:
			var point := screen(lane, exit + step)
			draw_line(point - normal, point + normal, INK, 4, true)
			draw_line(point - normal, point + normal, AMBER, 2, true)
	var pressure := model.queue_pressure(lane, segment)
	if pressure > 0.0 and model.failed_lane < 0 and not model.completed:
		if pressure >= model.warning_fraction():
			protected_areas.append(Rect2(screen(lane,stop-0.4)-Vector2(21,21),Vector2(42,42)))
		_draw_pressure(lane, segment, pressure)

func _draw_pressure(lane: int, segment: int, pressure: float) -> void:
	var model: Traffic = game.model
	var stop := model.stop_for(lane, segment)
	var end := stop - model.capacity_for(lane, segment) * Traffic.UNIT
	var steps := 12 if model.roads[lane].curves_between(end, stop) else 1
	var path := PackedVector2Array()
	var gate := model.local_gate(model.roads[lane].crossings[segment])
	var margin := 8.0
	if gate != null and gate.kind == "walk":
		# Hug the curb so pressure never paints over the waiting group.
		margin = -5.0
		stop -= 0.52
	for i in range(steps + 1):
		var progress := lerpf(stop, end, float(i) / steps)
		var offset := road_offset(lane, progress)
		path.append(screen(lane, progress) + road_normal(lane, progress) * (offset + margin if model.multi_lane() else -offset))
	var last := ceili(pressure * steps)
	var fill := path.slice(0, last + 1)
	fill[last] = path[last - 1].lerp(path[last], pressure * steps - last + 1)
	var tint := RED if pressure >= Traffic.CRITICAL_FRACTION else AMBER
	draw_polyline(path, INK, 7, true)
	draw_polyline(fill, tint, 4.5, true)
	var across := road_normal(lane, end) * 4.5
	draw_line(path[-1] - across, path[-1] + across, CREAM, 2, true)
	if not model.tour.is_empty():
		var index := steps * Traffic.SPILL_FRACTION
		var mark := path[floori(index)].lerp(path[ceili(index)], fmod(index, 1.0))
		draw_circle(mark, 4.5, INK)
		draw_circle(mark, 3.0 if pressure >= Traffic.SPILL_FRACTION else 1.5, tint if pressure >= Traffic.SPILL_FRACTION else CREAM)
	if pressure >= Traffic.CRITICAL_FRACTION:
		draw_circle(path[-1], 8, INK)
		label(path[-1] + Vector2(0, 4), "!", 13, CREAM, true, true)

func _draw_blocked_crossing(crossing: int, tint: Color) -> void:
	var center: Vector3 = game.model.centers[crossing] + Vector3(0, 0.10, 0)
	var camera: Camera3D = game.town.camera
	if crossing == game.model.roundabout:
		var radius: float = junction(crossing).distance_to(camera.unproject_position(center + Vector3.RIGHT * Traffic.ROUNDABOUT_EDGE))
		draw_arc(junction(crossing), radius, 0, TAU, 48, Color(INK, 0.8), 6, true)
		draw_arc(junction(crossing), radius, 0, TAU, 48, tint, 3, true)
		return
	var corners := PackedVector2Array()
	for point in game.model.crossing_corners(crossing, 1.0):
		corners.append(camera.unproject_position(point + Vector3(0, 0.10, 0)))
	for i in range(4):
		var corner := corners[i]
		var before := corner.lerp(corners[(i + 3) % 4], 0.36)
		var after := corner.lerp(corners[(i + 1) % 4], 0.36)
		var stroke := PackedVector2Array([before, corner, after])
		draw_polyline(stroke, Color(INK, 0.9), 6, true)
		draw_polyline(stroke, tint, 3.5, true)

func _draw_available_groups(crossing: int) -> void:
	var model: Traffic = game.model
	if model.owners[crossing] != null and not model.multi_lane():
		return
	var selected: int = game.preview_direction if not game.committed and game.preview_direction >= 0 else model.green_direction
	if selected < 0 and not model.started:
		var lesson := _multi_hint()
		selected = lesson.x if lesson.x >= 0 else Traffic.NORTH
	if model.multi_lane():
		for lane in range(model.lane_count()):
			var segment := model.roads[lane].crossings.find(crossing)
			if segment < 0:
				continue
			var direction := model.direction_at(lane, segment)
			var previewed := Traffic.same_phase(selected, direction) if model.continuous_flow else selected == direction
			var held := model.held_exit_direction(lane, segment) >= 0
			var group := model._lane_candidates(crossing, lane, model.continuous_flow and previewed)
			if group.is_empty() and not held:
				continue
			var stop := model.stop_for(lane, segment)
			var at := screen(lane, stop)
			var across := road_normal(lane, stop - 0.04) * 8
			var tint := AMBER if held or (previewed and model.changing_phase()) else (MINT if previewed else Color(CREAM, 0.84))
			draw_line(at - across, at + across, INK, 5, true)
			if tint == AMBER:
				draw_dashed_line(at - across, at + across, tint, 3, 5, true, true)
			else:
				draw_line(at - across, at + across, tint, 3, true)
		return
	for direction in range(Traffic.DIRECTIONS.size()):
		var group := model.candidates(crossing, direction)
		if group.is_empty():
			continue
		var first: Traffic.Vehicle = group.front()
		var last: Traffic.Vehicle = group.back()
		var p1 := screen(first.lane, first.front)
		var p2 := screen(last.lane, last.rear)
		var orth := (p2 - p1).normalized().orthogonal()
		var previewed := Traffic.same_phase(selected, direction) if model.continuous_flow else selected == direction
		var bracket := MINT if previewed else Color(CREAM, 0.84)
		if model.spill_risk(group) > 0 or (previewed and model.changing_phase()):
			bracket = AMBER
		for side in [-1, 1]:
			if model.roads[first.lane].curves_between(last.rear, first.front):
				var path := PackedVector2Array()
				for i in range(11):
					var progress := lerpf(last.rear, first.front, i / 10.0)
					path.append(screen(first.lane, progress) + road_normal(first.lane, progress) * 11.0 * side)
				if bracket == AMBER:
					for i in range(0, 10, 2):
						draw_line(path[i], path[i + 1], bracket, 2, true)
				else:
					draw_polyline(path, bracket, 2, true)
				draw_line(path[0], path[0] - road_normal(first.lane, last.rear) * side * 4, bracket, 2, true)
				draw_line(path[-1], path[-1] - road_normal(first.lane, first.front) * side * 4, bracket, 2, true)
			else:
				var offset: Vector2 = orth * 11.0 * side
				if bracket == AMBER:
					draw_dashed_line(p1 + offset, p2 + offset, bracket, 2, 6, true, true)
				else:
					draw_line(p1 + offset, p2 + offset, bracket, 2, true)
				draw_line(p1 + offset, p1 + offset - orth * side * 4, bracket, 2, true)
				draw_line(p2 + offset, p2 + offset - orth * side * 4, bracket, 2, true)

func _draw_feedback() -> void:
	for crossing in range(game.model.crossing_count()):
		var pulse: float = game.ring_pulses[crossing]
		if pulse <= 0:
			continue
		var kind: String = game.ring_kinds[crossing]
		var tint := RED if kind == "loss" else (AMBER if kind == "warning" else MINT)
		var radius := 25.0 if game.reduced_motion else 21.0 + (1.0 - pulse) * 27.0
		if kind in ["saved", "nonstop"]:
			var at := junction(crossing)
			if kind == "saved":
				draw_polyline(PackedVector2Array([at + Vector2(-7, 0), at + Vector2(-2, 6), at + Vector2(9, -7)]), MINT, 4, true)
			else:
				for offset in [-5, 5]:
					draw_line(at + Vector2(offset - 3, 4), at + Vector2(offset + 3, -4), MINT, 3, true)
		elif kind == "release":
			for i in range(4):
				var start := i * PI/2 + PI/8
				draw_arc(junction(crossing),radius,start,start+PI/4,10,Color(tint,pulse),3.5,true)
		else:
			draw_arc(junction(crossing), radius, 0, TAU, 48, Color(tint, pulse), 3.5, true)

func _draw_awards() -> void:
	var placed: Array[Rect2] = []
	var model: Traffic = game.model
	if game.awards.is_empty():
		return
	# Choose an anchor once per award. A passing car must never cause
	# the number to jump to the opposite side of the junction.
	var cars: Array[Rect2] = []
	if game.awards.values().any(func(award: Dictionary) -> bool: return not award.has("anchor")):
		for lane in model.lanes:
			for car: Traffic.Vehicle in lane:
				var radius := 16 if car.units == 2 else 11
				cars.append(Rect2(screen(car.lane,car.front-car.length/2),Vector2.ZERO).grow(radius))
	var exits: Array = game.awards.keys()
	exits.reverse()
	for crossing in exits:
		if placed.size() == 3:
			break
		var award: Dictionary = game.awards[crossing]
		var text := "%.1fs stopped" % (award.stop / 60.0) if award.has("stop") else "+%d" % award.points
		var extra := 14 if award.nonstop else 0
		var width := bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 14 + extra
		var rise: float = 0.0 if game.reduced_motion else 10.0 * (1.0 - award.time / game.AWARD_SECONDS)
		var center := junction(crossing)
		# Keep the road centre, timers, other junctions and critical queues clear.
		var offsets := [Vector2(0,-46), Vector2(0,53), Vector2(58,0), Vector2(-58,0), Vector2(0,-70), Vector2(0,76)]
		if award.has("anchor"):
			offsets = [award.anchor]
		for offset in offsets:
			var box := Rect2((center + offset - Vector2(width/2, 11 + rise)).round(), Vector2(width,22))
			if box.position.y < safe_top + 50 or box.end.y > size.y - safe_bottom - 48 or box.position.x < 4 or box.end.x > size.x - 4:
				continue
			if placed.any(func(rect: Rect2) -> bool: return rect.grow(3).intersects(box)):
				continue
			var blocked := protected_areas.any(func(rect: Rect2) -> bool: return rect.grow(3).intersects(box))
			for i in range(model.crossing_count()):
				if box.grow(24).has_point(junction(i)):
					blocked = true
					break
			if blocked:
				continue
			if not award.has("anchor") and cars.any(func(rect: Rect2) -> bool: return rect.intersects(box.grow_individual(0,10,0,0))):
				continue
			award.anchor = offset
			placed.append(box)
			panel(box, INK, 7)
			var color := AMBER if award.has("stop") else (StreetLayout.YELLOW if award.boosted else MINT)
			label(box.position + Vector2(7,16),text,16,color,false,true)
			if award.nonstop:
				for dx in [7,12]:
					var at := box.end - Vector2(dx,11)
					draw_line(at+Vector2(-2,4),at+Vector2(2,-4),MINT,2.5,true)
			break

func _header(width: float) -> void:
	var available := pause_rect().position.x - 22.0
	readout_rect = Rect2(14, safe_top + 5, minf(width,available), StreetLayout.HEADER_HEIGHT)
	panel(Rect2(readout_rect.position+Vector2(0,2),readout_rect.size),Color(INK,0.30),11)
	panel(readout_rect, INK, 11)

func _shift_readout(primary: String, secondary: String, urgent: bool) -> void:
	var primary_width := bold.get_string_size(primary, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var secondary_width := bold.get_string_size(secondary, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_header(maxf(212, 41 + primary_width + secondary_width))
	var available := readout_rect.size.x - 41
	var first := minf(primary_width, available * 0.57)
	var at := readout_rect.position + Vector2(12,19)
	fit_label(at + Vector2(0,7),primary,21,first,AMBER if urgent else CREAM)
	at.x += first
	draw_line(at+Vector2(8,-9),at+Vector2(8,9),Color("#7b9296"),1)
	fit_label(at+Vector2(17,5),secondary,16,available-first,MINT)

func _draw_scoreboard(_width: float) -> void:
	var model: Traffic = game.model
	var axis_width := 34 if model.continuous_flow else 0
	_header(253 + axis_width)
	var left := readout_rect.position.x
	var y := readout_rect.get_center().y
	var pulse := 0 if game.reduced_motion else roundi(3.0 * game.score_pulse / 0.24)
	var usable := readout_rect.size.x - axis_width - 52
	var divider := left + roundf(usable * 0.54)
	var at := Vector2(left+18,y-1)
	draw_colored_polygon(PackedVector2Array([at+Vector2(-10,7),at+Vector2(-10,-1),at+Vector2(-6,-8),at+Vector2(6,-8),at+Vector2(10,-1),at+Vector2(10,7)]),StreetLayout.YELLOW)
	draw_rect(Rect2(at+Vector2(-5,-5),Vector2(10,5)),INK)
	for side in [-1,1]:
		draw_rect(Rect2(at+Vector2(side*7-1,2),Vector2(3,2)),INK)
	var count := "%d/%d" % [model.cleared,model.goal()] if model.goal() > 0 else str(model.cleared)
	fit_label(Vector2((left+31+divider)/2,y+6), count,20+pulse,divider-left-35,CREAM,true)
	if model.goal() > 0:
		var start := Vector2(left+10,y+15)
		var length := divider - left - 17
		draw_line(start,start+Vector2.RIGHT*length,Color("#506974"),3)
		var fraction := clampf(float(model.cleared)/model.goal(),0,1)
		if fraction > 0:
			draw_line(start,start+Vector2.RIGHT*length*fraction,StreetLayout.YELLOW,3)
		if not model.tour.is_empty():
			draw_line(start+Vector2(length*2/3,-2),start+Vector2(length*2/3,2),CREAM,2)
	draw_line(Vector2(divider,y-10),Vector2(divider,y+10),Color("#547078"),1)
	var badge := Rect2(left+usable+3,y-15,43,30)
	var score_color := StreetLayout.YELLOW if model.multiplier() > 1 else MINT
	fit_label(Vector2((divider+badge.position.x)/2,y+7), "%d pts" % game.total_score(),20+pulse,badge.position.x-divider-8,score_color,true)
	panel(badge,score_color,8)
	label(badge.get_center()+Vector2(0,4),"%d×" % model.multiplier(),18,INK,true,true)
	for i in range(Traffic.CARS_PER_TIER):
		var filled := model.multiplier() == Traffic.MAX_MULTIPLIER or i < model.streak % Traffic.CARS_PER_TIER
		draw_rect(Rect2(badge.position+Vector2(6+i*11,23),Vector2(9,3)),INK if filled else Color(INK,0.23))
	if model.green_direction >= 0:
		var center := Vector2(readout_rect.end.x-20,y)
		var axis := Vector2.UP if Traffic.same_phase(model.green_direction,Traffic.NORTH) else Vector2.RIGHT
		var color := AMBER if model.changing_phase() else MINT
		if model.changing_phase():
			var progress: float = 1.0 - float(model.green_at - model.tick) / Traffic.CHANGE_TICKS[model.difficulty]
			draw_arc(center,14,-PI/2,TAU*progress-PI/2,28,color,2,true)
		draw_line(center-axis*9,center+axis*9,color,2.5,true)
		for side in [-1,1]:
			var end: Vector2 = center+axis*9*side
			var base: Vector2 = end-axis*5*side
			draw_polyline(PackedVector2Array([base+axis.orthogonal()*5,end,base-axis.orthogonal()*5]),color,2.5,true)

func _draw_controls() -> void:
	var center := pause_rect().get_center()
	var pressure := motion.pressure("pause")
	var travel := 0.0 if game.reduced_motion else roundf(3.0*pressure)
	draw_circle(center+Vector2.DOWN,19,INK,true,-1,true)
	draw_circle(center+Vector2.DOWN,17,Color("#cb7623"),true,-1,true)
	center.y += travel - 2
	draw_circle(center,16.5,Color("#eba235") if pressure>0.45 else StreetLayout.YELLOW,true,-1,true)
	draw_arc(center,15,PI*1.16,PI*1.84,16,Color("#ffe4a1"),1.5,true)
	for x in [-4,4]:
		panel(Rect2(center+Vector2(x-2,-7),Vector2(4,14)),INK,1)
	if game.focus_action == "pause":
		draw_arc(center, 21, 0, TAU, 32, CREAM, 2, true)

func _direction_words(text: String) -> String:
	return text.replace("↑", "Up").replace("↓", "Down").replace("←", "Left").replace("→", "Right").replace("✓", "reserved")

func _message(text: String, tint: Color = CREAM, detail: String = "") -> void:
	text = _direction_words(text)
	detail = _direction_words(detail)
	if text.is_empty():
		return
	var width := minf(size.x - 28, maxf(bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, font.get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) + 28)
	var height := StreetLayout.MESSAGE_HEIGHT if detail.is_empty() else 54.0
	notice_rect = Rect2((size.x - width) / 2, size.y - safe_bottom - height - 7, width, height)
	panel(Rect2(notice_rect.position+Vector2.DOWN*2,notice_rect.size), Color(INK,0.24),10)
	panel(notice_rect, INK, 10)
	if tint==AMBER:
		panel(Rect2(notice_rect.position+Vector2(4,8),Vector2(4,height-16)),AMBER,2)
	fit_label(notice_rect.get_center() + Vector2(0, 5 if detail.is_empty() else -5), text, 16, width-16, tint, true)
	if not detail.is_empty():
		fit_label(notice_rect.get_center() + Vector2(0, 15), detail, 14, width-16, CREAM, true, false)

## The first shared release is taught only when it can actually be performed.
func _multi_hint() -> Vector2i:
	var model: Traffic = game.model
	var best := Vector2i(-1, 1)
	if game.learned_multi or model.tick >= 900:
		return best
	for direction in range(Traffic.DIRECTIONS.size()):
		var count := 0
		for crossing in range(model.crossing_count()):
			if not model.swipe_candidates(crossing, direction).is_empty():
				count += 1
		if count > best.y:
			best = Vector2i(direction, count)
	return best

func direction_hint() -> Dictionary:
	var model: Traffic = game.model
	if model.failed_lane >= 0 or model.completed:
		return {}
	var multi := _multi_hint()
	if not model.started:
		if game.feedback_time > 0 and game.feedback_warning:
			return {"title": game.feedback_text, "detail": "Traffic starts in %ds" % ceili(model.start_delay * Traffic.DT), "direction": game.feedback_direction, "tint": AMBER}
		var heading := multi.x if multi.x >= 0 else Traffic.NORTH
		var title := "Swipe %s to send these cars" % Traffic.NAMES[heading]
		if model.continuous_flow:
			title = "Swipe %s to turn both ways green" % Traffic.phase_name(heading)
		elif multi.x >= 0:
			title = "Swipe %s • move both streets" % Traffic.NAMES[heading]
		if model.level == Traffic.STATION:
			title = "Swipe up/down for both turns" if model.continuous_flow else "Swipe up for both turns"
			heading = Traffic.NORTH
		return {"title": title, "detail": "Traffic starts in %ds" % ceili(model.start_delay * Traffic.DT), "direction": heading, "tint": MINT}
	var urgent := model.urgent_queue()
	if urgent.x >= 0:
		var heading := model.direction_at(urgent.x, urgent.y)
		var pressure := model.queue_pressure(urgent.x, urgent.y)
		var tint := RED.lightened(0.2) if pressure >= Traffic.CRITICAL_FRACTION else AMBER
		if model.gate_blocked(model.roads[urgent.x].crossings[urgent.y],urgent.x):
			var closure := model.local_gate(model.roads[urgent.x].crossings[urgent.y])
			var hint := _local_gate_hint(model, closure) if closure != null else _gate_hint(model)
			hint["detail"] = "Queue filling · hold traffic upstream"
			hint["queue"] = urgent
			hint["tint"] = tint
			return hint
		var held := model.held_exit_direction(urgent.x, urgent.y)
		if held >= 0:
			return {"title": "Swipe %s to clear the exit" % (Traffic.phase_name(held) if model.continuous_flow else Traffic.NAMES[held]), "detail": "Waiting for space ahead", "direction": held, "tint": tint, "queue": urgent}
		if model.automatic_crossing(model.roads[urgent.x].crossings[urgent.y]):
			var exit_heading := Traffic.NORTH
			if model.level == Traffic.EXPRESS:
				for car: Traffic.Vehicle in model.lanes[0]:
					if car.segment == 1 and not car.granted:
						exit_heading = model.direction_at(car.destination, 0)
						break
			return {"title": "Swipe %s to drain the exit" % Traffic.NAMES[exit_heading], "detail": "Waiting for space ahead", "direction": exit_heading, "tint": tint, "queue": urgent}
		return {"title": "Swipe %s" % (Traffic.phase_name(heading) if model.continuous_flow else Traffic.NAMES[heading]), "detail": "Clear the highlighted queue before its bar fills" if model.queue_overload else "Clear the highlighted queue to keep traffic moving", "direction": heading, "tint": tint, "queue": urgent}
	if model.spillback and model.blocked_count() == model.crossing_count():
		return {"title": "All crossings blocked", "direction": -1, "tint": AMBER}
	var lane_relief := model.relief_direction() if model.multi_lane() else -1
	if lane_relief >= 0:
		return {"title": "Swipe %s to clear the exit" % (Traffic.phase_name(lane_relief) if model.continuous_flow else Traffic.NAMES[lane_relief]), "detail": "A lane is waiting for space", "direction": lane_relief, "tint": AMBER, "exit": true}
	if model.blocked_count() > 0:
		var relief := model.relief_direction()
		return {"title": "%d of %d intersections blocked" % [model.blocked_count(), model.crossing_count()], "detail": "Swipe %s to free the exit" % Traffic.NAMES[relief] if relief >= 0 else "Waiting for traffic to clear", "direction": relief, "tint": AMBER}
	if model.gate_kind != 0 and (model.gate_state != Traffic.OPEN or model.gate_due - model.tick <= 180):
		return _gate_hint(model)
	for closure in model.local_gates:
		if closure.kind == "convert" and closure.state == Traffic.CLOSED:
			continue
		if closure.state != Traffic.OPEN or closure.due - model.tick <= 180:
			return _local_gate_hint(model, closure)
	if model.level == Traffic.GARAGE:
		var eta: int = model.due[Traffic.GARAGE_LANE] - model.tick
		if eta <= 180:
			var count := model.garage_wave_size() - model.garage_spawned % model.garage_wave_size()
			return {"title": "Garage wave in %ds" % ceili(maxi(0, eta) / 60.0) if eta > 0 else "Garage queue waiting", "detail": "%d cars to leave · clear the frontage" % count, "direction": -1, "tint": AMBER}
	if not model.tour.is_empty():
		for cars in model.lanes:
			for car: Traffic.Vehicle in cars:
				if car.role not in ["ambulance","fire","double"] or car.granted or car.scored or car.segment<0 or car.stopped_ticks>=300: continue
				if model.stop_for(car.lane,car.segment)-car.front > Traffic.UNIT*3: continue
				var heading := model.direction_at(car.lane,car.segment)
				var axis: String = Traffic.phase_name(heading) if model.continuous_flow else Traffic.NAMES[heading]
				var verb := "Hold" if model.is_green(heading) else "Swipe"
				return {"title":"%s %s · %s +75"%[verb,axis,"Bus" if car.role=="double" else "Rescue"],"direction":heading,"tint":MINT,"priority":true}
		for lane in model.tour.waves:
			var eta: int = model.due[lane] - model.tick
			if eta <= 120 and model.wave_counts[lane] % model.wave_size(lane) == 0:
				var wave: String = {"station":"Station pickups", "alternating":"Sea-link wave", "stadium":"Stadium wave"}.get(model.tour.get("pulse",""), "Arrival wave")
				if model.upcoming[lane] == 2: wave = "Coach · 2 spaces"
				return {"title": wave + (" · %ds" % ceili(eta / 60.0) if eta > 0 else " waiting"),
					"wave": lane, "detail":"Leave space at the next light","direction":-1,"tint":AMBER}
	if model.phase.pending >= 0:
		return {"title": "%s next · %s queued" % [Traffic.phase_name(model.green_direction), Traffic.phase_name(model.phase.pending)], "direction": -1, "tint": AMBER}
	if game.feedback_time > 0 and game.feedback_text in ["Queue saved", "New personal best!"]:
		return {"title":game.feedback_text,"direction":-1,"tint":MINT,"priority":true}
	if game.first_visit and not model.tour.is_empty() and model.tick < 300:
		var teach := model.level == WorldTour.FIRST and model.continuous_flow and model.tick < 140
		return {"title":"Green holds both ways · swipe to switch" if teach else model.tour.tip, "direction":-1, "tint":CREAM, "priority":true}
	if game.rush_notice > 0:
		return {"title": "Final rush · %d cars left" % maxi(0,model.goal()-model.cleared), "detail": "", "direction": -1, "tint": AMBER}
	if game.streak_notice > 0 and model.multiplier() > 1:
		return {"title": "%d× · Keep stops under 2s per car" % model.multiplier(), "detail": "", "direction": -1, "tint": MINT, "streak": true}
	if game.feedback_time > 0:
		return {"title": game.feedback_text, "detail": "", "direction": game.feedback_direction, "tint": AMBER if game.feedback_warning else MINT, "crossing": game.feedback_crossing if game.feedback_warning else -1}
	if game.batch_pulse > 0 and game.last_batch > 1:
		return {"title": "%d crossings" % game.last_batch, "detail": "", "direction": -1, "tint": MINT}
	if model.roundabout >= 0 and not game.learned_roundabout:
		for direction in range(Traffic.DIRECTIONS.size()):
			if not model.candidates(model.roundabout, direction).is_empty():
				return {"title": "Swipe %s through the circle" % Traffic.NAMES[direction], "detail": "", "direction": direction, "tint": MINT}
	if model.level == Traffic.EXPRESS and model.tick < 720:
		for car: Traffic.Vehicle in model.lanes[0]:
			if car.destination == Traffic.FORK_EXIT and car.segment >= 0 and not car.granted:
				return {"title": "Exit-bound traffic", "detail": "Keep the right-hand exit clear", "direction": Traffic.EAST, "tint": MINT}
	if model.level == Traffic.RETURN_ROAD and model.nonstop == 0:
		for car: Traffic.Vehicle in model.lanes[0]:
			if car.segment > 0 and car.segment < model.segment_count(0) and not car.granted and model.owners[model.roads[0].crossings[car.segment]] == null:
				var heading := model.direction_at(0, car.segment)
				return {"title": "Next green · %s" % (Traffic.phase_name(heading) if model.continuous_flow else Traffic.NAMES[heading]), "detail": "Catch the returning cars", "direction": heading, "tint": MINT}
	if game.shows_mastery() and game.starting_nonstop < 0 and model.nonstop == 0:
		for crossing in range(model.crossing_count()):
			for direction in range(Traffic.DIRECTIONS.size()):
				var group := model.candidates(crossing, direction)
				if not group.is_empty() and group.front().segment > 0 and not group.front().stopped_between:
					return {"title": "Keep this car rolling", "detail": "Swipe %s for a nonstop trip" % Traffic.NAMES[direction], "direction": direction, "tint": MINT}
	if model.level == Traffic.SPIRAL and model.tick < 600:
		return {"title": "Up the spiral", "detail": "Manage both floors with the same swipes", "direction": -1, "tint": MINT}
	if model.continuous_flow and model.green_direction < 0:
		return {"title": "Swipe to choose green", "detail": "", "direction": Traffic.NORTH, "tint": MINT}
	if multi.x >= 0:
		return {"title": "Swipe %s for %d crossings" % [Traffic.phase_name(multi.x) if model.continuous_flow else Traffic.NAMES[multi.x], multi.y], "detail": "", "direction": multi.x, "tint": MINT}
	if model.tick < 900:
		for direction in range(Traffic.DIRECTIONS.size()):
			if (int(game.learned_directions) & (1 << direction)) == 0 and model.available(direction):
				return {"title": "Swipe %s to move traffic" % (Traffic.phase_name(direction) if model.continuous_flow else Traffic.NAMES[direction]), "detail": "", "direction": direction, "tint": MINT}
	return {}

func _local_gate_hint(model: Traffic, closure: Traffic.LocalGate) -> Dictionary:
	if not model.tour.is_empty():
		if closure.kind == "convert":
			var title := "Lane change" if model.tour.get("special","")=="reverse" else ("Park opens" if model.tour.feature=="highpark" else "Tunnel evacuation")
			return {"title":title+(" · clear the road" if closure.state==Traffic.DRAINING else " · %ds" % ceili(maxi(0,closure.due-model.tick)/60.0)),"detail":"Drain the marked route","direction":-1,"tint":AMBER}
		var obstacle: String = {"walk":"Pedestrians", "herd":"Wildlife", "bridge":"Bridge lift", "train":"Train", "tram":"Tram", "plane":"Aircraft", "works":"Road closure"}.get(closure.kind,"Crossing")
		var title := obstacle + " approaching"
		var detail := "Clear space ahead"
		if closure.state == Traffic.DRAINING:
			title = obstacle + " · clearing road"
			detail = "Hold traffic upstream"
		elif closure.state == Traffic.CLOSED:
			title = obstacle + " · %ds" % ceili(model.closure_remaining(closure.crossing)/60.0)
			detail = "Queues keep building"
		else:
			title += " · %ds" % ceili(maxi(0,closure.due-model.tick)/60.0)
		return {"title":title,"detail":detail,"direction":-1,"tint":AMBER}
	var tram := model.level == Traffic.TRAM
	var title := "Tram approaching" if tram else "Lane closure ahead"
	var detail := "Clear the approach before closure"
	if closure.state == Traffic.DRAINING:
		title = "Tram crossing closing" if tram else "Incident · lane closing"
		detail = "Hold traffic upstream"
	elif closure.state == Traffic.CLOSED:
		title = ("Tram passing · %ds" if tram else "Incident · opens in %ds") % ceili(model.closure_remaining(closure.crossing) / 60.0)
		detail = "Keep other streets moving" if tram else "Clear a route for the tow truck"
	else:
		title += " · %ds" % ceili(maxi(0, closure.due - model.tick) / 60.0)
	return {"title": title, "detail": detail, "direction": -1, "tint": AMBER}

func _gate_hint(model: Traffic) -> Dictionary:
	var bridge := model.gate_kind == Traffic.DRAWBRIDGE
	var title: String
	var detail: String
	if model.gate_state == Traffic.DRAINING:
		title = "Bridge preparing to raise" if bridge else "Train gates closing"
		detail = "Cars clearing · hold traffic upstream"
	elif model.gate_state == Traffic.CLOSED:
		var seconds := ceili(float(model.gate_duration - model.tick + model.gate_started) / 60.0)
		title = ("Bridge opens in %ds" if bridge else "Train passing · %ds") % seconds
		detail = "Queues keep building · use other streets"
	else:
		var seconds := ceili(float(model.gate_due - model.tick) / 60.0)
		title = ("Bridge closes in %ds" if bridge else "Train arrives in %ds") % seconds
		detail = "Clear the approach before closure"
	return {"title": title, "detail": detail, "direction": -1, "tint": AMBER}

func _draw_wave(lane: int) -> void:
	var model: Traffic = game.model
	var entry := model.entrance_boundary(lane)
	var along := road_direction(lane, entry)
	var side := road_normal(lane, entry)
	var start := screen(lane, entry) + side * (road_offset(lane, entry) + 10)
	var count := mini(3, model.wave_size(lane))
	for index in range(count):
		var at := start - along * (index * 13)
		var box := Rect2(at - Vector2(7, 7), Vector2(14, 14))
		if not Rect2(0, safe_top+48, size.x, size.y-safe_top-safe_bottom-102).encloses(box): continue
		if protected_areas.any(func(area: Rect2) -> bool: return area.intersects(box)): continue
		draw_line(at-along*6, at+along*6, INK, 10, true)
		draw_line(at-along*5, at+along*5, AMBER, 6, true)
		draw_line(at+along*2-side*2, at+along*2+side*2, INK, 2, true)

func _draw_direction_hint(_width: float, _height: float) -> void:
	if game.model.city.mode == "mission" and game.model.tick<210:
		_message(Traffic.City.MISSIONS[game.level][1],MINT)
		return
	var hint := direction_hint()
	if hint.is_empty():
		return
	var model: Traffic = game.model
	var urgent: bool = hint.has("queue") or hint.tint == AMBER or hint.tint == RED.lightened(0.2)
	if not urgent and model.started and not hint.has("streak") and not hint.has("priority"):
		if game.feedback_time > 0 or game.batch_pulse > 0:
			return
		if game.learned_directions == 15 and game.learned_multi and (model.roundabout < 0 or game.learned_roundabout):
			return
		if model.tick > 900:
			return
	if hint.has("wave"):
		_draw_wave(hint.wave)
	var title: String = hint.title
	if not model.started and not game.feedback_warning:
		title = "Swipe %s · %ds" % [Traffic.phase_name(hint.direction) if model.continuous_flow else Traffic.NAMES[hint.direction], ceili(model.start_delay * Traffic.DT)]
	if hint.has("queue"):
		var queue: Vector2i = hint.queue
		var stop: float = model.stop_for(queue.x, queue.y)
		var at := screen(queue.x, stop - 0.4)
		draw_arc(at, 17, 0, TAU, 30, INK, 5, true)
		draw_arc(at, 17, 0, TAU, 30, hint.tint, 2.5, true)
		if model.gate_blocked(model.roads[queue.x].crossings[queue.y],queue.x):
			title = "Hold upstream · " + title
		elif Traffic.same_phase(hint.direction, model.green_direction):
			title = "Wait for green" if model.changing_phase() else "Keep %s green" % Traffic.phase_name(hint.direction)
		elif hint.direction >= 0:
			title = ("Clear exit · swipe %s" if hint.detail == "Waiting for space ahead" else "Swipe %s") % (Traffic.phase_name(hint.direction) if model.continuous_flow else Traffic.NAMES[hint.direction])
	elif hint.get("crossing", -1) >= 0:
		draw_arc(junction(hint.crossing), 16, 0, TAU, 24, hint.tint, 3, true)
	if not hint.has("queue") and hint.direction >= 0 and (hint.get("exit", false) or model.blocked_count() > 0):
		if Traffic.same_phase(hint.direction,model.green_direction):
			title = "Wait for green" if model.changing_phase() else "Keep %s green" % Traffic.phase_name(hint.direction)
		else:
			title = "Clear exit · swipe " + (Traffic.phase_name(hint.direction) if model.continuous_flow else Traffic.NAMES[hint.direction])
	if model.spillback and hint.direction >= 0 and urgent:
		var blocked := model.blocked_count()
		var status := "%d/%d blocked" % [blocked, model.crossing_count()] if blocked > 0 else "Exits backing up"
		title = status + " · " + title.trim_prefix("Clear exit · ")
	_message(title, MINT if hint.has("streak") else (AMBER if urgent else CREAM))

func _special_legend(shift: SpecialShift) -> String:
	match shift.key:
		"canal": return "Up lift · Down lower"
		"pine_pass": return "Up siding · Left freight · Right local"
	return "Right depart · Up reserve"

func _draw_special() -> void:
	var shift: SpecialShift = game.special
	var index := SpecialShift.KEYS.find(shift.key)
	if game.suspended or shift.terminal():
		menus.draw_backdrop()
		return
	var remaining := maxf(0, (shift.deadline - shift.tick) / 60.0)
	_shift_readout("%.1fs" % remaining, "%d / %d %s" % [shift.cleared, shift.units.size(), shift.noun()], remaining < 10)
	var camera: Camera3D = game.special_town.camera
	if not shift.terminal():
		var directions := [Traffic.NORTH, Traffic.SOUTH] if index == 0 else ([Traffic.NORTH, Traffic.WEST, Traffic.EAST] if index == 1 else [Traffic.EAST, Traffic.NORTH])
		var shown: Dictionary = {}
		if game.preview_direction >= 0 and not game.committed and shift.preview(game.preview_direction).ok:
			_draw_special_route(shift, game.preview_direction, camera)
		for direction in directions:
			var preview: Dictionary = shift.preview(direction)
			if not preview.ok or (game.preview_direction >= 0 and game.preview_direction != direction):
				continue
			for id in preview.ids:
				if shown.has(id):
					continue
				shown[id] = true
				var unit: SpecialShift.Unit = shift.units[id]
				var sample: Dictionary = shift.pose(unit, shift.tick)
				if not sample.visible:
					continue
				var at := camera.unproject_position(sample.position + Vector3.UP * 0.75)
				var color := MINT if game.preview_direction < 0 or game.preview_direction == direction else CREAM
				var radius := 14.0 if unit.length == 1 else 18.0
				draw_arc(at, radius, 0, TAU, 32, Color(INK, 0.8), 4, true)
				draw_arc(at, radius, 0, TAU, 32, color, 2, true)
				if game.preview_direction == direction:
					direction_arrow(at + Vector2(0, -24), travel_direction(direction), MINT)
		var message := shift.status()
		var hint := shift.hint()
		if shift.key == "pine_pass" and hint.begins_with("Freight braking"):
			message = hint.replace(" · plan the meet", "").replace(" · wait for the track to clear", " · wait")
		elif shift.key == "canal" and hint.contains("boat in"):
			message = hint.replace(" · fill spare space", "")
		elif shift.key == "beacon" and hint.begins_with("Returning plane"):
			message = "Swipe up · reserve returning plane"
		if shift.commands.is_empty() and shift.started and not hint.begins_with("Freight braking"):
			message = _special_legend(shift)
		if not shift.started:
			message = _special_legend(shift)
		elif game.preview_direction >= 0 and not game.committed:
			message = shift.preview(game.preview_direction).text
		elif game.special_feedback_until > shift.tick and not game.special_feedback.begins_with("+") and not game.special_feedback.is_empty():
			message = game.special_feedback
		var detail := shift.status() if shift.started and shift.status() != message else ""
		if not shift.started:
			detail = "Starting in %d" % ceili(shift.countdown / 60.0)
		_message(message, CREAM, detail)
		if game.special_feedback_until > shift.tick and game.special_feedback.begins_with("+") and not game.reduced_motion:
			var gain_width := font.get_string_size(game.special_feedback, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 12
			var at := readout_rect.position + Vector2(0, readout_rect.size.y + 3)
			panel(Rect2(at, Vector2(gain_width, 23)), INK, 4)
			label(at + Vector2(6, 16), game.special_feedback, 14, MINT)
	_draw_controls()

func _draw_special_route(shift: SpecialShift, direction: int, camera: Camera3D) -> void:
	var route := PackedVector3Array()
	match shift.key:
		"canal":
			var sign_z := 1.0 if direction == Traffic.NORTH else -1.0
			var entry := 0.0 if sign_z > 0 else 1.3
			route = PackedVector3Array([Vector3(-1.9 * sign_z, entry, 6.0 * sign_z), Vector3(0, entry, 2.6 * sign_z), Vector3(0, 1.3 - entry, -2.6 * sign_z), Vector3(-1.9 * sign_z, 1.3 - entry, -6.0 * sign_z)])
		"pine_pass":
			var rail := shift as RailShift
			var sign_x := -1.0 if direction == Traffic.WEST else 1.0
			var a := 0.85 if direction == Traffic.EAST and rail.parked >= 0 else -6.4
			var b := 0.85 if direction == Traffic.NORTH else 6.4
			for i in range(32):
				var x := lerpf(a, b, i / 31.0)
				var z := rail.incoming_z(x, 1.0)
				if direction == Traffic.NORTH or a > 0:
					z += rail.siding_z(x)
				route.append(Vector3(x * sign_x, 0.22, z))
		"beacon":
			if direction == Traffic.EAST:
				route = PackedVector3Array([Vector3(-4.3, 0.1, 5.4), Vector3(0, 0.1, 5.4), Vector3(0, 0.1, -8.5)])
			else:
				route = PackedVector3Array([Vector3(0, 2.7, 11.5), Vector3(0, 0.2, 5.4), Vector3(0, 0.1, -5.7), Vector3(-4.4, 0.1, -5.7)])
	var points := PackedVector2Array()
	for point in route:
		points.append(camera.unproject_position(point))
	if points.size() > 1:
		draw_polyline(points, Color(INK, 0.78), 6, true)
		draw_polyline(points, MINT, 3, true)
		direction_arrow(points[-1], (points[-1] - points[-2]).normalized(), MINT)

func _replay_frame() -> void:
	var frame: Dictionary = game.film.frames[game.film.index]
	for i in frame.blocks.size():
		if frame.blocks[i]:
			_draw_blocked_crossing(i,RED if frame.last == i else AMBER)
	var d: int = frame.phase
	var phase := "No green" if d < 0 else Traffic.phase_name(d)+" green"
	if not game.model.continuous_flow: phase = "Single release" if d<0 else "Swipe "+Traffic.NAMES[d]
	var target: int = frame.last
	if game.model.overloaded: target = game.model.roads[game.model.failed_lane].crossings[game.model.failed_segment]
	if target >= 0:
		var at := junction(target)
		draw_arc(at,25,0,TAU,32,RED,4,true)
		panel(Rect2(at+Vector2(-38,-41),Vector2(76,19)),INK,5)
		label(at+Vector2(0,-27),"Last queue" if game.model.overloaded else "Last block",12,CREAM,true,true)
	_message("Replay  ·  %.1fs  ·  %s"%[(game.model.tick-frame.tick)/60.0,phase],MINT,"Tap to return to results")

func _city_feedback(m: Traffic) -> void:
	var city := m.city
	for fx in game.highlights:
		if fx.left <= 0: continue
		var at := junction(fx.crossing)
		if fx.kind == "city_bonus":
			at.y -= 34 if game.reduced_motion else 28+(1.1-fx.left)*20
			var badge := Rect2(at-Vector2(52,10),Vector2(104,20))
			badge.position.x = clampf(badge.position.x,6,size.x-110)
			panel(badge,INK,7)
			label(badge.get_center()+Vector2(0,4),"%s +%d"%[fx.label,fx.value],12,StreetLayout.YELLOW,true,true)
			protected_areas.append(badge)
		elif not game.reduced_motion:
			var t: float = 1.0-fx.left/0.55
			if fx.kind=="link":
				var start := junction(fx.from)
				var end := start.lerp(at,minf(1,t*1.6))
				draw_line(start.lerp(at,t*t),end,Color(MINT,0.78),2,true)
				draw_circle(end,3.5,StreetLayout.YELLOW)
			else:
				draw_arc(at,10+20*t,0,TAU,30,Color(MINT,1-t),2.5,true)
	for lane in m.lane_count():
		for car: Traffic.Vehicle in m.lanes[lane]:
			if car.scored: continue
			var priority := car.role in ["ambulance","fire","double"]
			var held := car.hold_until > m.tick
			if not priority and not held and city.stage<2 and (m.streak<3 or not car.granted or game.reduced_motion): continue
			var center := screen(lane,car.front-car.length/2)
			if center.y<safe_top+85 or center.y>size.y-safe_bottom-30: continue
			if car.stalled and city.stage==2 and car.stopped_ticks>90 and not game.reduced_motion and (m.tick+car.id*31)%180<22:
				draw_line(center+Vector2(5,-9),center+Vector2(8,-14),AMBER,2,true)
				draw_line(center+Vector2(8,-6),center+Vector2(13,-9),AMBER,2,true)
			if m.streak>=3 and car.granted and not game.reduced_motion:
				var trail := screen(lane,car.rear)
				draw_line(trail,screen(lane,car.rear-0.14*m.multiplier()),MINT if m.multiplier()<4 else StreetLayout.YELLOW,2,true)
			if held or priority:
				var token := "BUS" if car.role=="double" else "+"
				if held: token = ("Stop" if car.role=="school" else "Drop")+" %d"%ceili((car.hold_until-m.tick)/60.0)
				var width := 50 if held else (32 if token=="BUS" else 18)
				var rect := Rect2(center-Vector2(width/2.0,27),Vector2(width,17))
				if protected_areas.any(func(box: Rect2): return box.intersects(rect)): continue
				panel(rect,INK if held or car.stopped_ticks>=300 else Color("#ae3841"),5)
				if priority:
					draw_line(rect.position,rect.position+Vector2.RIGHT*width*maxf(0,1.0-car.stopped_ticks/300.0),AMBER,2)
				label(rect.get_center()+Vector2(0,4),token,12 if token!="+" else 16,AMBER if held else CREAM,true,true)
				protected_areas.append(rect)
	var note := ""
	var lane := -1
	if m.tick < city.incident_until:
		lane = city.incident_lane
		note = "Crash · %ds"%ceili((city.incident_until-m.tick)/60.0)
	elif city.surge_left>0 and m.tick-city.surge_start<270:
		lane = city.surge_lane
		note = city.surge_name
	if lane>=0:
		var at := screen(lane,m.stop_for(lane)-2.2)
		var rect := Rect2(at-Vector2(49,28),Vector2(98,19))
		rect.position.x = clampf(rect.position.x,5,size.x-103)
		rect.position.y = clampf(rect.position.y,safe_top+90,size.y-safe_bottom-95)
		for offset in [0,-24,24,-48]:
			var candidate := Rect2(rect.position+Vector2.DOWN*offset,rect.size)
			if candidate.position.y<safe_top+76 or candidate.end.y>size.y-safe_bottom-60: continue
			if protected_areas.any(func(box: Rect2): return box.grow(2).intersects(candidate)): continue
			if m.centers.any(func(p: Vector3): return candidate.grow(20).has_point(game.town.camera.unproject_position(p))): continue
			panel(candidate,INK,5)
			label(candidate.get_center()+Vector2(0,4),note,12,AMBER,true,true)
			protected_areas.append(candidate)
			break

func _city_status(m: Traffic) -> void:
	var city := m.city
	var text: String = Traffic.City.STAGES[city.stage]
	if city.mode == "mission":
		var spec: Array = Traffic.City.MISSIONS[m.level]
		text += "  ·  %s  %d/%d"%[spec[0],city.milestone,spec[2]]
		if m.level==44: text += "  ·  %ds"%ceili((2700-m.tick%2700)/60.0)
	elif city.mode=="endless":
		text += "  ·  %d  %s"%[game.leg+1,m.tour.name]
	elif city.mode=="season": text += "  ·  Quick %d/15"%mini(m.quick_trips,15)
	elif city.stage==0 and m.tick>210: return
	var width := minf(size.x-35,bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+22)
	var rect := Rect2(readout_rect.position.x+4,readout_rect.end.y+4,width,21)
	panel(rect,INK,7)
	fit_label(rect.get_center()+Vector2(0,5),text,13,width-12,[MINT,AMBER,RED.lightened(0.35),CREAM][city.stage],true)
