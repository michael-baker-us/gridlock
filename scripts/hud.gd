class_name StreetHUD
extends Control

const INK := StreetLayout.INK
const CREAM := StreetLayout.PAPER
const MINT := Color("#adf7be")
const AMBER := Color("#ffcb77")
const RED := Color("#e76653")
var game: Node3D
const TYPEFACE := preload("res://assets/Nunito-Bold.ttf")
const HEAVY_TYPEFACE := preload("res://assets/Nunito-Black.ttf")
var font: Font = TYPEFACE
var bold: Font = HEAVY_TYPEFACE
var styles: Dictionary = {}
var safe_top := 20.0
var safe_bottom := 20.0
var menus: StreetMenus
var readout_rect := Rect2()
var notice_rect := Rect2()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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

func panel(rect: Rect2, color: Color, radius: int = 16) -> void:
	var key := Vector4(color.r, color.g, color.b, color.a)
	var cache_key := str(key) + ":" + str(radius)
	if not styles.has(cache_key):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(radius)
		styles[cache_key] = style
	draw_style_box(styles[cache_key], rect)

func label(at: Vector2, value: String, size_px: int, color: Color = INK, centered: bool = false, heavy: bool = false) -> void:
	var face := bold if heavy else font
	var offset := face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x / 2.0 if centered else 0.0
	draw_string(face, at - Vector2(offset, 0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)

func card(rect: Rect2, color: Color, radius: int = 18) -> void:
	panel(Rect2(rect.position + Vector2(0, 4), rect.size), Color(INK, 0.22), radius)
	panel(rect, color, radius)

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

func fit_label(at: Vector2, value: String, font_size: int, max_width: float, color: Color = CREAM, centered: bool = false, heavy: bool = true) -> void:
	var face := bold if heavy else font
	while font_size > 11 and face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
		font_size -= 1
	label(at, value, font_size, color, centered, heavy)

func _draw() -> void:
	if game == null or game.model == null or game.town == null:
		return
	readout_rect = Rect2()
	notice_rect = Rect2()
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
		if model.started and (closure.state != Traffic.OPEN or closure.due - model.tick <= 180):
			var status := "CLOSING"
			if closure.state == Traffic.OPEN:
				status = "CLOSE %ds" % ceili(maxi(0, closure.due - model.tick) / 60.0)
			elif closure.state == Traffic.CLOSED:
				status = "CLOSED %ds" % ceili(model.closure_remaining(closure.crossing) / 60.0)
			var badge := Rect2(junction(closure.crossing) + Vector2(-45, -26), Vector2(90, 18))
			panel(badge, INK, 6)
			label(badge.get_center() + Vector2(0, 4), status, 12, AMBER, true, true)
	if model.level == Traffic.INCIDENT:
		for cars in model.lanes:
			for car: Traffic.Vehicle in cars:
				if car.service != 0 and not car.scored:
					var at := screen(car.lane, car.front - car.length / 2.0) + Vector2(0, -22)
					var badge := Rect2(at - Vector2(21, 8), Vector2(42, 16))
					panel(badge, INK, 6)
					label(at + Vector2(0, 4), "POLICE" if car.service == 1 else "TOW", 10, MINT, true, true)
	if game.is_terminal():
		if model.overloaded and model.failed_lane >= 0:
			_draw_pressure(model.failed_lane, model.failed_segment, 1.0)
		for crossing in range(model.crossing_count()):
			if model.blocked_crossings[crossing]:
				_draw_blocked_crossing(crossing, RED)
	if game.suspended or game.is_terminal() or game.at_title:
		menus.draw()
		return
	_draw_feedback()
	_draw_scoreboard(size.x)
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
	if not model.automatic_crossing(model.roads[lane].crossings[segment]) and model.is_green(model.direction_at(lane, segment)) and not model.gate_blocked(model.roads[lane].crossings[segment],lane) and model.failed_lane < 0 and not model.completed:
		var marker := screen(lane, stop) + straight_normal * straight_shoulder
		var along := road_direction(lane, stop - 0.05)
		draw_line(marker - along * 7, marker + along * 7, INK, 8, true)
		draw_line(marker - along * 6, marker + along * 6, AMBER if model.held_exit_direction(lane, segment) >= 0 else MINT, 4, true)
	for i in range(capacity):
		var progress := stop - (i + 0.5) * Traffic.UNIT
		var heading := road_direction(lane, progress) if bent else -outward
		var offset := road_normal(lane, progress) * road_offset(lane, progress) if bent else straight_normal * straight_shoulder
		var at := screen(lane, progress) + offset
		var occupied_color := CREAM if game.town.time_of_day == TownConditions.TimeOfDay.NIGHT else INK
		var color := AMBER if i < used and warning > 0 else (occupied_color if i < used else Color(occupied_color, 0.28))
		draw_line(at - heading * 5, at + heading * 5, color, 3.2, true)
	var pressure := model.queue_pressure(lane, segment)
	if pressure > 0.0 and model.failed_lane < 0 and not model.completed:
		_draw_pressure(lane, segment, pressure)

func _draw_pressure(lane: int, segment: int, pressure: float) -> void:
	var model: Traffic = game.model
	var stop := model.stop_for(lane, segment)
	var end := stop - model.capacity_for(lane, segment) * Traffic.UNIT
	var steps := 12 if model.roads[lane].curves_between(end, stop) else 1
	var path := PackedVector2Array()
	for i in range(steps + 1):
		var progress := lerpf(stop, end, float(i) / steps)
		var offset := road_offset(lane, progress)
		path.append(screen(lane, progress) + road_normal(lane, progress) * (offset + 8 if model.multi_lane() else -offset))
	var last := ceili(pressure * steps)
	var fill := path.slice(0, last + 1)
	fill[last] = path[last - 1].lerp(path[last], pressure * steps - last + 1)
	var tint := RED if pressure >= Traffic.CRITICAL_FRACTION else AMBER
	draw_polyline(path, INK, 7, true)
	draw_polyline(fill, tint, 4.5, true)
	var across := road_normal(lane, end) * 4.5
	draw_line(path[-1] - across, path[-1] + across, CREAM, 2, true)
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
			var tint := AMBER if held else (MINT if previewed else Color(CREAM, 0.84))
			draw_line(at - across, at + across, INK, 5, true)
			if held:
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
		if model.spill_risk(group) > 0:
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
		else:
			draw_arc(junction(crossing), radius, 0, TAU, 48, Color(tint, pulse), 3.5, true)

func _readout(primary: String, secondary: String, axis: int = -1, urgent: bool = false, car: bool = false) -> void:
	var left := 14.0
	var top := safe_top + 5.0
	var max_width := pause_rect().position.x - left - 8
	var primary_width := bold.get_string_size(primary, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var secondary_width := bold.get_string_size(secondary, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var icon_width := 25.0 if car else 0.0
	var axis_width := 24.0 if axis >= 0 else 0.0
	var divider := 17.0 if not secondary.is_empty() else 0.0
	var width := minf(max_width, maxf(229.0 if car else 212.0, 24 + icon_width + primary_width + divider + secondary_width + axis_width))
	readout_rect = Rect2(left, top, width, StreetLayout.HEADER_HEIGHT)
	panel(readout_rect, INK, 5)
	var x := left + 12
	var center_y := readout_rect.get_center().y
	if car:
		var at := Vector2(x + 9, center_y)
		draw_colored_polygon(PackedVector2Array([at+Vector2(-10,7),at+Vector2(-10,-1),at+Vector2(-6,-8),at+Vector2(6,-8),at+Vector2(10,-1),at+Vector2(10,7)]), StreetLayout.YELLOW)
		draw_rect(Rect2(at+Vector2(-5,-5),Vector2(10,5)),INK)
		for side in [-1,1]:
			draw_rect(Rect2(at+Vector2(side*7-1,2),Vector2(3,2)),INK)
		x += icon_width
	var available := width - 24 - icon_width - axis_width - divider
	var first_width := minf(primary_width, available if secondary.is_empty() else available * 0.57)
	fit_label(Vector2(x, center_y + 7), primary, 21, first_width, AMBER if urgent else CREAM)
	x += first_width
	if not secondary.is_empty():
		draw_line(Vector2(x+8, center_y-9),Vector2(x+8,center_y+9),Color("#7b9296"),1)
		x += divider
		fit_label(Vector2(x, center_y+5),secondary,16,available-first_width,MINT)
	if axis >= 0:
		var at := Vector2(readout_rect.end.x - 13, center_y)
		var direction := Vector2.UP if Traffic.same_phase(axis, Traffic.NORTH) else Vector2.RIGHT
		draw_line(at - direction * 9, at + direction * 9, MINT, 2.5, true)
		for sign_value in [-1, 1]:
			var end: Vector2 = at + direction * 9 * sign_value
			var base: Vector2 = end - direction * 5 * sign_value
			draw_polyline(PackedVector2Array([base + direction.orthogonal()*5,end,base-direction.orthogonal()*5]),MINT,2.5,true)

func _draw_scoreboard(_width: float) -> void:
	var model: Traffic = game.model
	var axis := model.green_direction if model.continuous_flow else -1
	if model.goal() > 0:
		_readout("%d / %d" % [model.cleared,model.goal()], "%d pts" % model.score, axis, false, true)
	else:
		_readout("%d pts" % model.score, "", axis)
	if game.score_pulse > 0 and not game.reduced_motion:
		var text := "+%d" % game.score_gain
		var at := readout_rect.position + Vector2(10, readout_rect.size.y + 17)
		var gain_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		panel(Rect2(at - Vector2(5,14),Vector2(gain_width+10,20)), INK,4)
		label(at, text, 14, MINT)

func _draw_controls() -> void:
	var center := pause_rect().get_center()
	draw_circle(center, 18, StreetLayout.MUTED if game.tap_action == "pause" else INK)
	for x in [-4, 4]:
		draw_line(center + Vector2(x, -7), center + Vector2(x, 7), CREAM, 3.5, true)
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
	panel(notice_rect, INK, 4)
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
	var lane_relief := model.relief_direction() if model.multi_lane() else -1
	if lane_relief >= 0:
		return {"title": "Swipe %s to clear the exit" % (Traffic.phase_name(lane_relief) if model.continuous_flow else Traffic.NAMES[lane_relief]), "detail": "A lane is waiting for space", "direction": lane_relief, "tint": AMBER}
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
		return {"title": "Swipe %s" % (Traffic.phase_name(heading) if model.continuous_flow else Traffic.NAMES[heading]), "detail": "Clear the highlighted queue before its bar fills", "direction": heading, "tint": tint, "queue": urgent}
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
		for lane in model.tour.waves:
			var eta: int = model.due[lane] - model.tick
			if eta <= 120 and model.wave_counts[lane] % (3 + model.difficulty) == 0:
				return {"title":"Arrival wave · %ds" % ceili(maxi(0,eta)/60.0),"detail":"Leave space at the next light","direction":-1,"tint":AMBER}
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

func _draw_direction_hint(_width: float, _height: float) -> void:
	var hint := direction_hint()
	if hint.is_empty():
		return
	var model: Traffic = game.model
	var urgent: bool = hint.has("queue") or hint.tint == AMBER or hint.tint == RED.lightened(0.2)
	if not urgent and model.started:
		if game.feedback_time > 0 or game.batch_pulse > 0:
			return
		if game.learned_directions == 15 and game.learned_multi and (model.roundabout < 0 or game.learned_roundabout):
			return
		if model.tick > 900:
			return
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
		elif hint.direction >= 0:
			title = ("Clear exit · swipe %s" if hint.detail == "Waiting for space ahead" else "Swipe %s") % (Traffic.phase_name(hint.direction) if model.continuous_flow else Traffic.NAMES[hint.direction])
	elif hint.get("crossing", -1) >= 0:
		draw_arc(junction(hint.crossing), 16, 0, TAU, 24, hint.tint, 3, true)
	if model.blocked_count() > 0 and hint.direction >= 0 and not hint.has("queue"):
		title = "Clear exit · swipe " + (Traffic.phase_name(hint.direction) if model.continuous_flow else Traffic.NAMES[hint.direction])
	_message(title, AMBER if urgent else CREAM)

func landmark(at: Vector2, index: int, earned: bool) -> void:
	# Small original landmark silhouettes derived from each town's theme.
	var colors := [Color("#d98167"), Color("#70aaa8"), Color("#8bbabb"), Color("#91b2ca"), Color("#e6aa69"), Color("#b3a498"), Color("#87aa85"), Color("#69c7ca"), Color("#dcb88b"), Color("#94bc78"), Color("#9acac0")]
	var tint: Color = colors[index % colors.size()]
	panel(Rect2(at - Vector2(25, 25), Vector2(50, 50)), Color("#294a4c"), 12)
	if index == 2 or index == 6 or index == 10:
		draw_circle(at, 17, tint)
		draw_circle(at, 10, Color("#446463"))
		draw_circle(at, 5, CREAM)
	elif index == 3:
		for i in range(3):
			draw_rect(Rect2(at + Vector2(-17 + i * 12, -18 + i * 5), Vector2(10, 34 - i * 5)), tint.lightened(i * 0.15))
	elif index in [4, 5, 7, 9]:
		draw_rect(Rect2(at - Vector2(19, 9), Vector2(38, 18)), tint)
		for offset in [-11, 0, 11]:
			draw_line(at + Vector2(offset, -16), at + Vector2(offset, 16), CREAM, 3, true)
	else:
		draw_rect(Rect2(at - Vector2(16, 5), Vector2(32, 22)), tint)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-20, -5), at + Vector2(0, -20), at + Vector2(20, -5)]), CREAM)
		draw_rect(Rect2(at + Vector2(-5, 4), Vector2(10, 13)), Color("#446463"))
	if earned:
		draw_circle(at + Vector2(19, 19), 10, MINT)
		var stamp := at + Vector2(19, 19)
		draw_polyline(PackedVector2Array([stamp + Vector2(-5, 0), stamp + Vector2(-1, 4), stamp + Vector2(6, -5)]), INK, 2.5, true)

func special_icon(at: Vector2, index: int) -> void:
	panel(Rect2(at - Vector2(29, 29), Vector2(58, 58)), Color("#294a4c"), 12)
	var tint := [Color("#70bac9"), Color("#e8b066"), Color("#acd5d5")][index] as Color
	if index == 0:
		draw_colored_polygon(PackedVector2Array([at + Vector2(-17, -12), at + Vector2(17, -12), at + Vector2(17, 11), at + Vector2(0, 21), at + Vector2(-17, 11)]), tint)
		draw_rect(Rect2(at + Vector2(-10, -9), Vector2(20, 17)), CREAM)
		draw_line(at + Vector2(0, -21), at + Vector2(0, -10), CREAM, 3)
	elif index == 1:
		panel(Rect2(at - Vector2(15, 20), Vector2(30, 39)), tint, 6)
		draw_rect(Rect2(at - Vector2(10, 14), Vector2(20, 10)), INK)
		for x in [-8, 8]:
			draw_circle(at + Vector2(x, 10), 4, CREAM)
			draw_line(at + Vector2(x, 20), at + Vector2(x * 2, 27), CREAM, 2)
	else:
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -24), at + Vector2(5, -10), at + Vector2(23, 5), at + Vector2(23, 11), at + Vector2(5, 4), at + Vector2(4, 16), at + Vector2(10, 22), at + Vector2(0, 19), at + Vector2(-10, 22), at + Vector2(-4, 16), at + Vector2(-5, 4), at + Vector2(-23, 11), at + Vector2(-23, 5), at + Vector2(-5, -10)]), tint)

func _special_legend(shift: SpecialShift) -> String:
	match shift.key:
		"canal": return "Up lift · Down lower"
		"pine_pass": return "Up siding · Left freight · Right local"
	return "Right depart · Up reserve"

func _draw_special() -> void:
	var shift: SpecialShift = game.special
	var index := SpecialShift.KEYS.find(shift.key)
	if game.suspended or shift.terminal():
		menus.draw()
		return
	var remaining := maxf(0, (shift.deadline - shift.tick) / 60.0)
	_readout("%.1fs" % remaining, "%d / %d %s" % [shift.cleared, shift.units.size(), shift.noun()], -1, remaining < 10)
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
