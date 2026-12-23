class_name StreetHUD
extends Control

const INK := Color("#203c40")
const CREAM := Color("#fff6df")
const MINT := Color("#baf3ad")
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

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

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
		var side := -1.0 if game.model.level == Traffic.STATION and lane == 0 else 1.0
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
	return Rect2(size.x - 74, safe_top + 15, 57, 57)

func sound_rect() -> Rect2:
	var rect := pause_rect()
	rect.position.x -= 63
	return rect

func pause_top() -> float:
	return maxf(safe_top, (size.y - 732 + safe_top - safe_bottom) / 2.0)

func sheet() -> Rect2:
	var width := minf(size.x - 24, 460)
	return Rect2((size.x - width) / 2, pause_top(), width, 732)

func menu_row(y: float, height: float = 58) -> Rect2:
	var box := sheet()
	return Rect2(box.position.x + 16, box.position.y + y, box.size.x - 32, height)

func toggle_rect(row: int) -> Rect2:
	return menu_row(136 if row == 3 else 334 + row * 64)

func flow_rect(index: int) -> Rect2:
	var box := toggle_rect(3)
	var width := (box.size.x - 6) / 2
	return Rect2(box.position + Vector2(index * (width + 6), 0), Vector2(width, box.size.y))

func difficulty_rect(index: int) -> Rect2:
	var box := menu_row(232)
	var width := (box.size.x - 12) / 3
	return Rect2(box.position + Vector2(index * (width + 6), 0), Vector2(width, box.size.y))

func level_rect(index: int) -> Rect2:
	var slot := LevelRoute.page_levels(LevelRoute.page_of(index)).find(index)
	return menu_row(145 + slot * 80, 72)

func retry_rect() -> Rect2:
	return Rect2(14, size.y - safe_bottom - 66, size.x - 28, 58)

func replay_rect() -> Rect2:
	var split: bool = game.level_available(1) or not game.daily_date.is_empty()
	var width := (size.x - 36) / 2 if split else size.x - 28
	return Rect2(14, size.y - safe_bottom - 130, width, 58)

func result_daily_rect() -> Rect2:
	var replay := replay_rect()
	return Rect2(replay.end.x + 8, replay.position.y, size.x - replay.end.x - 22, 58)

func resume_rect() -> Rect2:
	return menu_row(658)

func conditions_sheet() -> Rect2:
	var width := minf(size.x - 24, 460)
	return Rect2((size.x - width) / 2.0, size.y - safe_bottom - 452, width, 444)

func condition_rect(index: int, is_weather: bool) -> Rect2:
	var box := conditions_sheet()
	var width := (box.size.x - 44) / 3.0
	var row := index / 3
	var column := index % 3
	return Rect2(box.position + Vector2(16 + column * (width + 6), (218 if is_weather else 55) + row * 62), Vector2(width, 58))

func condition_back_rect() -> Rect2:
	var box := conditions_sheet()
	return Rect2(box.position + Vector2(16, 370), Vector2(box.size.x - 32, 58))

func result_action_at(at: Vector2) -> String:
	if game.special != null:
		if special_result_rect(false).has_point(at):
			return "same_seed"
		if special_result_rect(true).has_point(at):
			return "special_return"
		return ""
	if replay_rect().has_point(at):
		return "same_seed"
	if game.level_available(1) and result_daily_rect().has_point(at):
		return "daily" if game.daily_date.is_empty() else "leave_daily"
	return ""

func page_levels(page: int) -> Array:
	return LevelRoute.page_levels(page)

func page_rect(page: int) -> Rect2:
	var row := menu_row(76)
	return Rect2(Vector2(row.position.x if page < game.menu_page else row.end.x - 54, row.position.y), Vector2(54, row.size.y))


func menu_action_at(at: Vector2) -> String:
	if game.special != null and game.menu != "conditions":
		return special_menu_action(at)
	if game.menu == "specials":
		for i in range(SpecialShift.KEYS.size()):
			if special_card_rect(i).has_point(at):
				return "special_" + SpecialShift.KEYS[i]
		if resume_rect().has_point(at):
			return "special_back"
		return ""
	if game.menu == "neighborhoods" and specials_rect().has_point(at):
		return "specials"
	if game.menu == "pause":
		if resume_rect().has_point(at):
			return "resume"
		if menu_row(256).has_point(at):
			return "neighborhoods" if game.daily_date.is_empty() else "leave_daily"
		if menu_row(320).has_point(at):
			return "settings"
		if menu_row(384).has_point(at):
			return "conditions"
		if game.level_available(1) and game.daily_date.is_empty() and menu_row(448).has_point(at):
			return "daily"
	elif game.menu == "conditions":
		for i in range(TownConditions.TIME_NAMES.size()):
			if condition_rect(i, false).has_point(at):
				return "time_%d" % i
		for i in range(TownConditions.WEATHER_NAMES.size()):
			if condition_rect(i, true).has_point(at):
				return "weather_%d" % i
		if condition_back_rect().has_point(at):
			return "back"
	elif game.menu == "settings":
		if flow_rect(0).has_point(at):
			return "single"
		if flow_rect(1).has_point(at):
			return "continuous"
		for i in range(3):
			if toggle_rect(i).has_point(at):
				return ["sound", "haptics", "motion"][i]
			if difficulty_rect(i).has_point(at):
				return "difficulty_%d" % i
		if menu_row(590).has_point(at):
			return "apply"
		if resume_rect().has_point(at):
			return "back"
	elif game.menu == "neighborhoods":
		for page in [game.menu_page - 1, game.menu_page + 1]:
			if page >= 0 and page < LevelRoute.CHAPTERS.size() and page_rect(page).has_point(at):
				return "page_%d" % page
		for index in page_levels(game.menu_page):
			if game.level_available(index) and level_rect(index).has_point(at):
				return "level_%d" % index
		if game.level_available(1) and menu_row(505, 112).has_point(at):
			return "daily"
		if resume_rect().has_point(at):
			return "back"
	return ""

func fit_label(at: Vector2, value: String, font_size: int, max_width: float, color: Color = CREAM, centered: bool = false, heavy: bool = true) -> void:
	var face := bold if heavy else font
	while font_size > 11 and face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
		font_size -= 1
	label(at, value, font_size, color, centered, heavy)

func button(rect: Rect2, title: String, active: bool = false) -> void:
	panel(rect, MINT if active else Color("#446463"), 15)
	fit_label(rect.get_center() + Vector2(0, 6), title, 18, rect.size.x - 16, INK if active else CREAM, true)

func _draw() -> void:
	if game == null or game.model == null or game.town == null:
		return
	if game.special != null:
		_draw_special()
		return
	var model: Traffic = game.model
	for lane in range(model.lane_count()):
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
	_draw_feedback()
	_draw_scoreboard(size.x)
	if not game.suspended:
		_draw_direction_hint(size.x, size.y)
	if game.finger != -2 and not game.committed and not game.suspended and game.preview_direction < 0:
		draw_arc(game.origin, 13, 0, TAU, 24, Color(CREAM, 0.48), 2, true)
	if model.failed_lane >= 0 or model.completed:
		_draw_result(size.x)
	_draw_controls()
	if game.suspended:
		_draw_pause(size.x, size.y)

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
	if not model.automatic_crossing(model.roads[lane].crossings[segment]) and model.is_green(model.direction_at(lane, segment)) and not model.gate_blocked(model.roads[lane].crossings[segment]) and model.failed_lane < 0 and not model.completed:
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

func _draw_scoreboard(width: float) -> void:
	var model: Traffic = game.model
	card(Rect2(14, safe_top, width - 28, 105), INK, 21)
	var title: String = Traffic.LEVEL_NAMES[model.level]
	if not game.daily_date.is_empty():
		title = "TODAY · " + title
	elif model.difficulty != ArrivalDirector.Difficulty.NORMAL:
		title += " · " + ("Busy" if model.difficulty == ArrivalDirector.Difficulty.BUSY else "Rush")
	fit_label(Vector2(27, safe_top + 24), title, 15, width - 182, CREAM)
	var gain := ""
	if game.score_pulse > 0 and not game.reduced_motion:
		gain = "  +%d" % game.score_gain
		if game.mastery_enabled and game.score_nonstop_gain > 0 and width >= 390:
			gain += " · %d Nonstop" % game.score_nonstop_gain
	if model.goal() > 0:
		fit_label(Vector2(27, safe_top + 49), "%d / %d cars" % [model.cleared, model.goal()], 25, width - 169, CREAM)
		fit_label(Vector2(27, safe_top + 69), "%d pts%s" % [model.score, gain], 16, width - 169, MINT)
		var bar_width := width - 54.0
		panel(Rect2(27, safe_top + 90, bar_width, 7), Color("#446463"), 4)
		var progress := clampf(float(model.cleared) / model.goal(), 0, 1)
		if progress > 0:
			panel(Rect2(27, safe_top + 90, bar_width * progress, 7), MINT, 4)
	else:
		fit_label(Vector2(27, safe_top + 49), "%d pts" % model.score, 29, width - 169, CREAM)
		fit_label(Vector2(27, safe_top + 69), "Best %d%s" % [game.best, gain], 15, width - 169, MINT)
	fit_label(Vector2(27, safe_top + 85), game.condition_summary(), 12, width - 180, Color("#c8d8cb"))
	if model.continuous_flow:
		var light_status: String = "Choose green" if model.green_direction < 0 else "Green " + Traffic.phase_name(model.green_direction)
		fit_label(Vector2(width - 80, safe_top + 85), light_status, 12, 132, MINT, true)


func _draw_controls() -> void:
	panel(pause_rect(), Color("#446463"), 14)
	var center := pause_rect().get_center()
	for x in [-4, 4]:
		draw_line(center + Vector2(x, -8), center + Vector2(x, 8), CREAM, 3.5, true)
	panel(sound_rect(), Color("#446463"), 14)
	center = sound_rect().get_center()
	var color := CREAM if game.sound_enabled else Color("#b7cfbe")
	var speaker := PackedVector2Array([
		center + Vector2(-12, -4), center + Vector2(-7, -4), center + Vector2(0, -10),
		center + Vector2(0, 10), center + Vector2(-7, 4), center + Vector2(-12, 4)
	])
	draw_colored_polygon(speaker, color)
	if game.sound_enabled:
		for radius in [7, 12]:
			draw_arc(center, radius, -0.85, 0.85, 12, color, 2.0, true)
	else:
		draw_line(center + Vector2(4, -4), center + Vector2(12, 4), color, 2.5, true)
		draw_line(center + Vector2(12, -4), center + Vector2(4, 4), color, 2.5, true)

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
		if model.gate_blocked(model.roads[urgent.x].crossings[urgent.y]):
			var closure := model.local_gate(model.roads[urgent.x].crossings[urgent.y])
			var hint := _local_gate_hint(model, closure) if closure != null else _gate_hint(model)
			hint["detail"] = "Queue filling · hold traffic upstream"
			hint["queue"] = urgent
			hint["tint"] = tint
			return hint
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
		if closure.state != Traffic.OPEN or closure.due - model.tick <= 180:
			return _local_gate_hint(model, closure)
	if model.level == Traffic.GARAGE:
		var eta: int = model.due[Traffic.GARAGE_LANE] - model.tick
		if eta <= 180:
			var count := model.garage_wave_size() - model.garage_spawned % model.garage_wave_size()
			return {"title": "Garage wave in %ds" % ceili(maxi(0, eta) / 60.0) if eta > 0 else "Garage queue waiting", "detail": "%d cars to leave · clear the frontage" % count, "direction": -1, "tint": AMBER}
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

func _draw_direction_hint(width: float, height: float) -> void:
	var hint := direction_hint()
	if hint.is_empty():
		return
	var detail: String = hint.detail
	var tint: Color = hint.tint
	var direction: int = hint.direction
	var rect := Rect2(14, height - safe_bottom - 76, width - 28, 62)
	if detail.is_empty():
		rect.position.y += 12
		rect.size.y -= 12
	card(rect, INK, 19)
	var offset := 0.0
	if direction >= 0:
		direction_arrow(rect.position + Vector2(27, rect.size.y / 2), game.CARDINALS[direction], tint, 1.15)
		offset = 36.0
	fit_label(Vector2(rect.get_center().x + offset / 2, rect.position.y + (31 if detail.is_empty() else 26)), hint.title, 17, rect.size.x - offset - 20, tint, true)
	if not detail.is_empty():
		fit_label(Vector2(rect.get_center().x + offset / 2, rect.position.y + 46), detail, 13, rect.size.x - offset - 20, CREAM, true, false)
	if hint.get("crossing", -1) >= 0:
		draw_arc(junction(hint.crossing), 16, 0, TAU, 24, tint, 3, true)
	if hint.has("queue"):
		var queue: Vector2i = hint.queue
		var stop: float = game.model.stop_for(queue.x, queue.y)
		draw_arc(screen(queue.x, stop - 0.4), 17, 0, TAU, 30, tint, 3, true)

func _draw_result(width: float) -> void:
	var model: Traffic = game.model
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.25))
	var rect := Rect2(14, safe_top, width - 28, 218)
	card(rect, INK, 21)
	var title := "Neighborhood clear!" if model.completed else ("Queue overload" if model.overloaded else "Gridlock!")
	fit_label(Vector2(27, safe_top + 28), title, 22, width - 174, MINT if model.completed else RED.lightened(0.2))
	fit_label(Vector2(27, safe_top + 49), Traffic.LEVEL_NAMES[model.level], 14, width - 174, CREAM)
	fit_label(Vector2(width / 2, safe_top + 98), "%d points" % model.score, 31, width - 50, CREAM, true)
	var progress := "%d cars cleared" % model.cleared
	if model.goal() > 0:
		progress = "%d / %d cars" % [model.cleared, model.goal()] if model.cleared <= model.goal() else "%d cars · Target %d" % [model.cleared, model.goal()]
		if not model.completed:
			progress += " · %d short" % maxi(0, model.goal() - model.cleared)
	fit_label(Vector2(width / 2, safe_top + 121), progress, 16, width - 50, CREAM, true)
	var detail := "Best %d points" % game.best if game.best > 0 else "First completed drive sets your best"
	if (model.completed or model.goal() == 0) and model.score > game.starting_best:
		detail = "First record!" if game.starting_best == 0 else "New best +%d" % (model.score - game.starting_best)
	elif model.goal() == 0:
		detail = "%d points to beat your best" % maxi(1, game.starting_best - model.score + 1)
	elif model.completed and model.score == game.starting_best:
		detail = "Matched your best"
	var breakdown := "%d car pts · %d short wait · %d Nonstop" % [model.cleared * Traffic.CLEAR_POINTS, model.wait_points, model.nonstop_points]
	if model.completed:
		if not game.replay_result.is_empty() and model.score <= game.starting_best and model.score != game.replay_result.score:
			detail += " · Replay %+d" % (model.score - game.replay_result.score)
		fit_label(Vector2(width / 2, safe_top + 141), detail, 16, width - 50, MINT, true)
		fit_label(Vector2(width / 2, safe_top + 163), breakdown, 13, width - 50, CREAM, true)
		var advice := "Shorter waits earn more."
		if model.crossing_count() > 1 and game.mastery_enabled:
			advice += " Nonstop earns +5."
		var previous: Dictionary = game.replay_result
		if not previous.is_empty():
			if previous.cleared == model.cleared and previous.wait_ticks > model.cleared_wait_ticks:
				advice = "%.1f seconds less waiting this replay" % ((previous.wait_ticks - model.cleared_wait_ticks) / 60.0)
			elif model.nonstop > previous.nonstop and game.mastery_enabled:
				advice = "%d more Nonstop trips this replay" % (model.nonstop - previous.nonstop)
			elif model.score != previous.score:
				advice = "%+d points vs last replay" % (model.score - previous.score)
			else:
				advice = "Try switching sooner to reduce waits."
		fit_label(Vector2(width / 2, safe_top + 184), advice, 13, width - 50, MINT, true)
		var reward := ""
		if not game.daily_date.is_empty():
			reward = "Daily stamp earned · " + game.daily_date
		elif not game.starting_clear:
			reward = "Landmark earned"
		elif model.tow_rescues > 0:
			reward = "%d earlier reopenings" % model.tow_rescues
		elif model.escort_cleared:
			reward = "Police escort nonstop"
		elif game.mastery_enabled and model.nonstop > 0:
			reward = "%d Nonstop trips · Best %d" % [model.nonstop, maxi(game.starting_nonstop, model.nonstop)]
		fit_label(Vector2(width / 2, safe_top + 205), reward, 13, width - 50, CREAM, true)
	else:
		for crossing in range(model.crossing_count()):
			if model.blocked_crossings[crossing]:
				_draw_blocked_crossing(crossing, RED)
		if model.overloaded:
			_draw_pressure(model.failed_lane, model.failed_segment, 1.0)
			var heading: String = Traffic.NAMES[model.direction_at(model.failed_lane, model.failed_segment)]
			var advice := ("Switch to %s sooner" if model.continuous_flow else "Swipe %s before the bar fills") % heading
			if model.gate_blocked(model.roads[model.failed_lane].crossings[model.failed_segment]):
				advice = "Bridge queue filled · hold traffic upstream" if model.gate_kind == Traffic.DRAWBRIDGE else "Rail queue filled · hold traffic upstream"
				if model.level == Traffic.TRAM or model.level == Traffic.INCIDENT:
					advice = "Closed queue filled · hold traffic upstream"
			elif model.automatic_crossing(model.roads[model.failed_lane].crossings[model.failed_segment]):
				advice = "Exit queue filled · clear the road ahead"
			fit_label(Vector2(width / 2, safe_top + 148), advice, 15, width - 50, AMBER, true)
		else:
			fit_label(Vector2(width / 2, safe_top + 148), "%d of %d blocked · No direction can move" % [model.blocked_count(), model.crossing_count()], 15, width - 50, AMBER, true)
		fit_label(Vector2(width / 2, safe_top + 172), breakdown, 13, width - 50, CREAM, true)
		fit_label(Vector2(width / 2, safe_top + 196), detail, 14, width - 50, MINT, true)
	button(replay_rect(), "Replay same traffic")
	if game.level_available(1):
		button(result_daily_rect(), "Today's drive" if game.daily_date.is_empty() else "Return to town")
	var retry := retry_rect()
	card(retry, MINT, 19)
	direction_arrow(retry.position + Vector2(27, 29), Vector2.UP, INK, 1.1)
	var action := "Swipe up to retry"
	var sub := "Clear the exits sooner" if model.failed_lane >= 0 and not model.overloaded else "Fresh traffic"
	if not game.daily_date.is_empty():
		action = "Swipe up to replay"
		sub = "Today's traffic"
	elif model.completed:
		var destination: int = game.next_destination()
		if destination >= 0:
			action = "Swipe up · " + Traffic.LEVEL_NAMES[destination]
			sub = LevelRoute.LESSONS[destination]
		else:
			action = "Swipe up to replay"
			sub = "Fresh traffic"
	fit_label(retry.get_center() + Vector2(12, -2), action, 19, retry.size.x - 60, INK, true)
	fit_label(retry.get_center() + Vector2(12, 17), sub, 13, retry.size.x - 60, INK, true, false)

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

func _draw_conditions() -> void:
	# Keep a substantial part of the live town visible as a preview.
	var box := conditions_sheet()
	card(box, INK, 24)
	var center := box.get_center().x
	var top := box.position.y
	label(Vector2(center, top + 33), "Time of day", 22, CREAM, true, true)
	for i in range(TownConditions.TIME_NAMES.size()):
		button(condition_rect(i, false), TownConditions.TIME_NAMES[i], game.time_choice == i)
	label(Vector2(center, top + 202), "Weather", 22, CREAM, true, true)
	for i in range(TownConditions.WEATHER_NAMES.size()):
		button(condition_rect(i, true), TownConditions.WEATHER_NAMES[i], game.weather_choice == i)
	label(Vector2(center, top + 354), game.condition_summary(), 14, MINT, true)
	button(condition_back_rect(), "Back", true)

func _draw_pause(width: float, height: float) -> void:
	if game.menu == "conditions":
		_draw_conditions()
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.72))
	var box := sheet()
	card(box, INK, 24)
	var top := box.position.y
	var center := width / 2
	if game.menu == "specials":
		_draw_special_picker()
		return
	if game.menu == "settings":
		label(Vector2(center, top + 43), "Settings", 29, CREAM, true, true)
		label(Vector2(center, top + 116), "Traffic controls", 16, CREAM, true)
		var flow: bool = game.pending_flow
		button(flow_rect(0), "Single release", not flow)
		button(flow_rect(1), "Continuous Flow", flow)
		fit_label(Vector2(center, top + 214), "Up/down or left/right stay green" if flow else "Send one group with each swipe", 14, box.size.x - 38, CREAM, true)
		for i in range(3):
			button(difficulty_rect(i), ArrivalDirector.DIFFICULTY_NAMES[i], game.pending_difficulty == i)
		var target := roundi(Traffic.GOALS[game.level] * ArrivalDirector.TRAFFIC_RATES[game.pending_difficulty])
		label(Vector2(center, top + 314), "%s  ·  %s" % [["Standard traffic", "1.5× traffic", "2× traffic"][game.pending_difficulty], "%d cars" % target if target > 0 else "Endless"], 14, MINT, true)
		for i in range(3):
			var enabled: bool = [game.sound_enabled, game.haptics_enabled, game.reduced_motion][i]
			button(toggle_rect(i), "%s  ·  %s" % [["Sound", "Haptics", "Reduced motion"][i], "On" if enabled else "Off"], enabled)
		if not game.daily_date.is_empty():
			fit_label(Vector2(center, top + 566), "Return to town to change controls or traffic.", 13, box.size.x - 34, AMBER, true)
		button(menu_row(590), "Restart with changes" if game.settings_changed() else "Done", true)
		button(resume_rect(), "Cancel / back")
	elif game.menu == "neighborhoods":
		label(Vector2(center, top + 44), "Neighborhoods", 29, CREAM, true, true)
		label(Vector2(center, top + 64), "%d / %d neighborhoods cleared" % [LevelRoute.ORDER.filter(func(board): return game.records.has_clear(board) and Traffic.GOALS[board] > 0).size(), Traffic.LEVEL_COUNT - 1], 13, MINT, true)
		if game.menu_page > 0:
			button(page_rect(game.menu_page - 1), "‹")
		if game.menu_page < LevelRoute.CHAPTERS.size() - 1:
			button(page_rect(game.menu_page + 1), "›")
		label(Vector2(center, top + 100), LevelRoute.CHAPTERS[game.menu_page], 21, CREAM, true, true)
		label(Vector2(center, top + 124), "%d / %d" % [game.menu_page + 1, LevelRoute.CHAPTERS.size()], 13, MINT, true)
		for index in page_levels(game.menu_page):
			var row := level_rect(index)
			var available: bool = game.level_available(index)
			var earned: bool = game.records.has_clear(index)
			panel(row, Color("#547772") if game.level == index else Color("#355456"), 15)
			landmark(row.position + Vector2(35, 36), index, earned)
			fit_label(row.position + Vector2(72, 26), Traffic.LEVEL_NAMES[index], 18, row.size.x - 80, CREAM if available else Color("#aec5bb"))
			var detail := "Endless" if index == Traffic.ORIGINAL_LEVEL_COUNT - 1 else "Cleared" if earned else "Ready to play"
			if not available:
				detail = "Clear " + Traffic.LEVEL_NAMES[LevelRoute.track_neighbor(index, -1)]
			elif game.level == index:
				detail += " · Current"
			if available:
				var record: int = game.records.best(index, game.difficulty, game.continuous_flow)
				if record > 0:
					detail += " · Best %d" % record
				elif game._bests_for(game.difficulty, game.continuous_flow)[index] > 0:
					detail += " · Classic %d" % game._bests_for(game.difficulty, game.continuous_flow)[index]
			fit_label(row.position + Vector2(72, 50), detail, 13, row.size.x - 80, MINT if available else CREAM, false, false)
		var daily := menu_row(505, 102)
		panel(daily, Color("#446463"), 18)
		var entry: Variant = game.records.days.get(game.browsed_date, {})
		if game.level_available(1) and entry is Dictionary and not entry.is_empty():
			label(daily.position + Vector2(16, 26), "TODAY'S DRIVE  ·  " + game.browsed_date, 13, MINT, false, true)
			fit_label(daily.position + Vector2(16, 54), Traffic.LEVEL_NAMES[entry.level], 23, daily.size.x - 32)
			var stamp := "%d cars · Best %d" % [Traffic.GOALS[entry.level], game.records.daily_best(game.browsed_date, game.continuous_flow)]
			if game.records.daily_cleared(game.browsed_date, game.continuous_flow):
				stamp = "Stamp earned · Best %d pts" % game.records.daily_best(game.browsed_date, game.continuous_flow)
				if game.records.daily_best(game.browsed_date, game.continuous_flow) == 0:
					stamp = "Stamp earned · Classic %d pts" % game.records.classic_daily_best(game.browsed_date, game.continuous_flow)
			label(daily.position + Vector2(16, 83), stamp, 14, CREAM)
		else:
			label(daily.position + Vector2(16, 43), "Today's drive", 20, CREAM, false, true)
			label(daily.position + Vector2(16, 71), "Clear Market Corner to unlock", 14, MINT)
		fit_label(Vector2(sheet().position.x + 16, top + 637), "%d daily stamps" % game.records.stamp_count(), 13, sheet().size.x * 0.43, MINT)
		button(specials_rect(), "Specials", true)
		button(resume_rect(), "Back")
	else:
		label(Vector2(center, top + 48), "Take a breather", 30, CREAM, true, true)
		landmark(Vector2(center, top + 105), game.level, game.records.has_clear(game.level))
		fit_label(Vector2(center, top + 162), Traffic.LEVEL_NAMES[game.level], 25, box.size.x - 34, CREAM, true)
		label(Vector2(center, top + 192), "%s · %s" % [ArrivalDirector.DIFFICULTY_NAMES[game.difficulty], "Continuous Flow" if game.continuous_flow else "Single release"], 15, MINT, true)
		label(Vector2(center, top + 219), "Best %d points" % game.best if game.best > 0 else "Set your first points record", 16, CREAM, true)
		if game.classic_best() > 0:
			label(Vector2(center, top + 240), "Classic record %d" % game.classic_best(), 13, CREAM, true)
		button(menu_row(256), "Neighborhoods" if game.daily_date.is_empty() else "Return to town")
		button(menu_row(320), "Settings")
		button(menu_row(384), "Time & weather")
		if game.daily_date.is_empty() and game.level_available(1):
			button(menu_row(448), "Today's drive")
		label(Vector2(center, top + 538), game.condition_summary(), 15, CREAM, true)
		fit_label(Vector2(center, top + 568), "10 pts per car · up to 10 for short waits", 14, box.size.x - 34, CREAM, true)
		fit_label(Vector2(center, top + 591), "Lose 1 bonus point every 0.5s stopped", 14, box.size.x - 34, CREAM, true)
		if game.model.crossing_count() > 1 and game.mastery_enabled:
			fit_label(Vector2(center, top + 615), "+5 for staying in motion between crossings", 14, box.size.x - 34, MINT, true)

		button(resume_rect(), "Resume", true)

func specials_rect() -> Rect2:
	var row := menu_row(611, 44)
	return Rect2(row.get_center().x, row.position.y, row.size.x / 2, row.size.y)

func special_card_rect(index: int) -> Rect2:
	return menu_row(115 + index * 160, 142)

func special_result_rect(returning: bool) -> Rect2:
	var width := (size.x - 36) / 2
	return Rect2(14 + (width + 8 if returning else 0.0), size.y - safe_bottom - 130, width, 58)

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

func _draw_special_picker() -> void:
	var top := sheet().position.y
	var center := size.x / 2
	label(Vector2(center, top + 45), "Specials", 31, CREAM, true, true)
	label(Vector2(center, top + 76), "Dispatch by water, rail and air", 15, MINT, true)
	for i in range(3):
		var row := special_card_rect(i)
		panel(row, Color("#355456"), 18)
		special_icon(row.position + Vector2(40, 48), i)
		fit_label(row.position + Vector2(80, 39), SpecialShift.TITLES[i], 24, row.size.x - 90)
		fit_label(row.position + Vector2(80, 64), "%s · %d seconds" % [["10 boats", "8 trains", "10 planes"][i], [[42, 39, 36], [48, 44, 42], [50, 46, 44]][i][game.special_mode]], 13, row.size.x - 88, MINT)
		var best: int = game.records.special_best(SpecialShift.KEYS[i], game.special_mode)
		fit_label(row.position + Vector2(80, 87), "%s · %s" % [ArrivalDirector.DIFFICULTY_NAMES[game.special_mode], "Best %d pts" % best if best > 0 else "Ready to play"], 13, row.size.x - 88)
		fit_label(Vector2(row.get_center().x, row.end.y - 18), SpecialShift.LESSONS[i], 14, row.size.x - 20, CREAM, true)
	button(resume_rect(), "Back")

func special_menu_action(at: Vector2) -> String:
	if game.menu == "special_settings":
		for i in range(3):
			if difficulty_rect(i).has_point(at):
				return "difficulty_%d" % i
			if toggle_rect(i).has_point(at):
				return ["sound", "haptics", "motion"][i]
		if menu_row(590).has_point(at):
			return "special_apply"
		if resume_rect().has_point(at):
			return "back"
		return ""
	if resume_rect().has_point(at):
		return "resume"
	if menu_row(256).has_point(at):
		return "special_return"
	if menu_row(320).has_point(at):
		return "special_settings"
	if menu_row(384).has_point(at):
		return "conditions"
	return ""

func _special_legend(shift: SpecialShift) -> String:
	match shift.key:
		"canal": return "↑ Lift uphill     ↓ Lower downhill"
		"pine_pass": return "↑ Siding     ← Freight     → Local"
	return "→ Depart     ↑ Reserve landing"

func _draw_special() -> void:
	var shift: SpecialShift = game.special
	var index := SpecialShift.KEYS.find(shift.key)
	var top := safe_top
	var center := size.x / 2
	var width := size.x - 28
	card(Rect2(14, top, width, 130), INK)
	fit_label(Vector2(27, top + 26), SpecialShift.TITLES[index], 21, size.x - 177)
	label(Vector2(27, top + 54), "%d / %d %s" % [shift.cleared, shift.units.size(), shift.noun()], 21, CREAM, false, true)
	fit_label(Vector2(27, top + 76), "%d pts · %s" % [shift.score, ArrivalDirector.DIFFICULTY_NAMES[shift.difficulty]], 13, size.x - 160, MINT)
	var remaining := maxf(0, (shift.deadline - shift.tick) / 60.0)
	label(Vector2(27, top + 104), "%.1fs left" % remaining, 20, AMBER if remaining < 10 else CREAM, false, true)
	fit_label(Vector2(center, top + 123), shift.status(), 13, width - 24, MINT, true)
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
		var footer := Rect2(14, size.y - safe_bottom - 102, width, 94)
		card(footer, INK)
		fit_label(Vector2(center, footer.position.y + 26), _special_legend(shift), 17, width - 20, MINT, true)
		var note := shift.hint()
		if game.preview_direction >= 0 and not game.committed:
			note = shift.preview(game.preview_direction).text
		elif game.special_feedback_until > shift.tick:
			note = game.special_feedback
		fit_label(Vector2(center, footer.position.y + 53), note, 14, width - 20, CREAM, true)
		fit_label(Vector2(center, footer.position.y + 76), "Starting in %d" % ceili(shift.countdown / 60.0) if not shift.started else "One swipe sends one dispatch", 13, width - 20, CREAM, true)
	else:
		card(Rect2(14, top, width, 225), INK)
		fit_label(Vector2(27, top + 28), "Shift complete!" if shift.completed else "Shift ended", 24, width - 140, MINT if shift.completed else AMBER)
		fit_label(Vector2(27, top + 51), SpecialShift.TITLES[index], 15, width - 140, CREAM)
		fit_label(Vector2(center, top + 99), "%d points" % shift.score, 28, width - 22, CREAM, true)
		fit_label(Vector2(center, top + 121), "%d / %d %s" % [shift.cleared, shift.units.size(), shift.noun()], 16, width - 22, CREAM, true)
		var comparison := "Best %d" % maxi(game.special_best, shift.score if shift.completed else 0)
		if shift.completed and shift.score > game.special_best:
			comparison = "New best · %d" % shift.score
		if shift.completed and not game.special_prior.is_empty():
			comparison += " · Replay %+d" % (shift.score - int(game.special_prior.score))
		fit_label(Vector2(center, top + 145), comparison, 15, width - 22, MINT, true)
		fit_label(Vector2(center, top + 169), "%d complete + %d short wait + %d skill" % [shift.cleared * 10, shift.wait_points, shift.skill_points], 13, width - 22, CREAM, true)
		fit_label(Vector2(center, top + 193), shift.summary(), 14, width - 22, MINT, true)
		var advice: String = SpecialShift.LESSONS[index]
		if shift.completed and not game.special_prior.is_empty():
			var delta_wait := (int(game.special_prior.delay) - shift.delay_ticks) / 60.0
			if absf(delta_wait) >= 0.1:
				advice = "%.1fs %s waiting this replay" % [absf(delta_wait), "less" if delta_wait > 0 else "more"]
		fit_label(Vector2(center, top + 213), advice, 13, width - 22, CREAM, true)
		button(special_result_rect(false), "Replay same traffic")
		button(special_result_rect(true), "Return to town")
		button(retry_rect(), "Swipe up · New shift", true)
	_draw_controls()
	if game.suspended:
		_draw_special_pause()

func _draw_special_pause() -> void:
	if game.menu == "conditions":
		_draw_conditions()
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.72))
	var box := sheet()
	card(box, INK, 24)
	var center := size.x / 2
	var top := box.position.y
	if game.menu == "special_settings":
		label(Vector2(center, top + 44), "Settings", 29, CREAM, true, true)
		fit_label(Vector2(center, top + 125), _special_legend(game.special), 17, box.size.x - 32, MINT, true)
		label(Vector2(center, top + 194), "Difficulty", 19, CREAM, true)
		for i in range(3):
			button(difficulty_rect(i), ArrivalDirector.DIFFICULTY_NAMES[i], game.pending_difficulty == i)
		for i in range(3):
			var enabled: bool = [game.sound_enabled, game.haptics_enabled, game.reduced_motion][i]
			button(toggle_rect(i), "%s · %s" % [["Sound", "Haptics", "Reduced motion"][i], "On" if enabled else "Off"], enabled)
		button(menu_row(590), "Restart with changes" if game.pending_difficulty != game.special.difficulty else "Done", true)
		button(resume_rect(), "Cancel / back")
		return
	var index := SpecialShift.KEYS.find(game.special.key)
	label(Vector2(center, top + 48), "Take a breather", 29, CREAM, true, true)
	special_icon(Vector2(center, top + 105), index)
	fit_label(Vector2(center, top + 162), SpecialShift.TITLES[index], 27, box.size.x - 32, CREAM, true)
	label(Vector2(center, top + 194), ArrivalDirector.DIFFICULTY_NAMES[game.special.difficulty], 15, MINT, true)
	label(Vector2(center, top + 221), "Best %d points" % maxi(game.special_best, game.special.score if game.special.completed else 0), 15, CREAM, true)
	button(menu_row(256), "Return to town")
	button(menu_row(320), "Settings")
	button(menu_row(384), "Time & weather")
	fit_label(Vector2(center, top + 485), _special_legend(game.special), 17, box.size.x - 32, MINT, true)
	fit_label(Vector2(center, top + 520), "Complete every vehicle before time expires", 14, box.size.x - 32, CREAM, true)
	fit_label(Vector2(center, top + 551), "10 pts + up to 10 for short waits", 14, box.size.x - 32, CREAM, true)
	fit_label(Vector2(center, top + 578), ["+5 per boat in a full lock", "+5 per train without signal delay", "+5 first-pass landing or well-timed departure"][index], 14, box.size.x - 32, MINT, true)
	button(resume_rect(), "Resume", true)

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
