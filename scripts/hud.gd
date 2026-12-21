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
	var camera: Camera3D = game.town.camera
	return (camera.unproject_position(Traffic.DIRECTIONS[direction]) - camera.unproject_position(Vector3.ZERO)).normalized()

func road_direction(lane: int, progress: float = INF) -> Vector2:
	if not is_inf(progress) and (game.model.roads[lane].route != null or (game.model.roads[lane].bend != null and progress < game.model.roads[lane].bend_end)):
		return (screen(lane, progress + 0.04) - screen(lane, progress - 0.04)).normalized()
	return travel_direction(game.model.roads[lane].direction)

func road_normal(lane: int, progress: float = INF) -> Vector2:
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
	return Rect2(size.x - 64, safe_top + (87 if game.model.failed_lane >= 0 else 15), 46, 46)

func sound_rect() -> Rect2:
	var rect := pause_rect()
	rect.position.x -= 50
	return rect

func pause_top() -> float:
	return maxf(safe_top, (size.y - 638 + safe_top - safe_bottom) / 2.0)

func toggle_rect(row: int) -> Rect2:
	var y := pause_top() + (155 if row == 3 else 220 + row * 46)
	return Rect2(size.x / 2.0 - 125, y, 250, 42)

func difficulty_rect(index: int) -> Rect2:
	return Rect2(size.x / 2.0 - 125 + index * 85, pause_top() + 68, 80, 44)

func level_rect(index: int) -> Rect2:
	var row := pause_top() + 386 + (index / 4) * 49
	if index >= Traffic.ORIGINAL_LEVEL_COUNT:
		row = pause_top() + 510
	return Rect2(size.x / 2.0 - 125 + (index % 4) * 64, row, 58, 44)

func retry_rect() -> Rect2:
	return Rect2(23, size.y - safe_bottom - 68, size.x - 46, 53)

func resume_rect() -> Rect2:
	return Rect2(size.x / 2.0 - 125, pause_top() + 568, 250, 49)

func _draw() -> void:
	if game == null or game.model == null or game.town == null:
		return
	var model: Traffic = game.model
	for lane in range(model.lane_count()):
		for segment in range(model.segment_count(lane)):
			_draw_queue(lane, segment)
	for crossing in range(model.crossing_count()):
		_draw_available_groups(crossing)
		if model.blocked_crossings[crossing]:
			_draw_blocked_crossing(crossing, AMBER)
		if model.gate_blocked(crossing):
			var badge := Rect2(junction(crossing) + Vector2(-27, -26), Vector2(54, 18))
			panel(badge, INK, 6)
			label(badge.get_center() + Vector2(0, 4), "CLOSED" if model.gate_state == Traffic.CLOSED else "WAIT", 11, AMBER, true, true)
	_draw_feedback()
	_draw_scoreboard(size.x)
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
	if model.continuous_flow and model.green_direction == model.roads[lane].direction and not model.gate_blocked(model.roads[lane].crossings[segment]) and model.failed_lane < 0 and not model.completed:
		var marker := screen(lane, stop) + straight_normal * straight_shoulder
		var along := road_direction(lane, stop - 0.05)
		draw_line(marker - along * 7, marker + along * 7, INK, 8, true)
		draw_line(marker - along * 6, marker + along * 6, MINT, 4, true)
	for i in range(capacity):
		var progress := stop - (i + 0.5) * Traffic.UNIT
		var heading := road_direction(lane, progress) if bent else -outward
		var offset := road_normal(lane, progress) * road_offset(lane, progress) if bent else straight_normal * straight_shoulder
		var at := screen(lane, progress) + offset
		var color := AMBER if i < used and warning > 0 else (INK if i < used else Color(INK, 0.22))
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
		path.append(screen(lane, progress) - road_normal(lane, progress) * road_offset(lane, progress))
	var last := ceili(pressure * steps)
	var fill := path.slice(0, last + 1)
	fill[last] = path[last - 1].lerp(path[last], pressure * steps - last + 1)
	var tint := RED if pressure >= Traffic.CRITICAL_FRACTION else AMBER
	draw_polyline(path, INK, 7, true)
	draw_polyline(fill, tint, 4.5, true)
	var across := road_normal(lane, end) * 4.5
	draw_line(path[-1] - across, path[-1] + across, CREAM, 2, true)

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
	if model.owners[crossing] != null:
		return
	var selected: int = game.preview_direction if not game.committed and game.preview_direction >= 0 else model.green_direction
	for direction in range(Traffic.DIRECTIONS.size()):
		var group := model.candidates(crossing, direction)
		if group.is_empty():
			continue
		var first: Traffic.Vehicle = group.front()
		var last: Traffic.Vehicle = group.back()
		var p1 := screen(first.lane, first.front)
		var p2 := screen(last.lane, last.rear)
		var orth := (p2 - p1).normalized().orthogonal()
		var bracket := MINT if selected == direction else Color(CREAM, 0.84)
		if model.spill_risk(group) > 0:
			bracket = AMBER
		for side in [-1, 1]:
			if model.roads[first.lane].curves_between(last.rear, first.front):
				var path := PackedVector2Array()
				for i in range(11):
					var progress := lerpf(last.rear, first.front, i / 10.0)
					path.append(screen(first.lane, progress) + road_normal(first.lane, progress) * 11.0 * side)
				draw_polyline(path, bracket, 2, true)
				draw_line(path[0], path[0] - road_normal(first.lane, last.rear) * side * 4, bracket, 2, true)
				draw_line(path[-1], path[-1] - road_normal(first.lane, first.front) * side * 4, bracket, 2, true)
			else:
				var offset: Vector2 = orth * 11.0 * side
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
		draw_arc(junction(crossing), radius, 0, TAU, 48, Color(tint, pulse), 3.5, true)

func _draw_scoreboard(width: float) -> void:
	var model: Traffic = game.model
	card(Rect2(14, safe_top, width - 28, 105), INK, 21)
	var title := "LEVEL %d  ·  %s" % [model.level + 1, Traffic.LEVEL_NAMES[model.level]]
	if model.difficulty != ArrivalDirector.Difficulty.NORMAL:
		title += "  ·  " + ("BUSY" if model.difficulty == ArrivalDirector.Difficulty.BUSY else "RUSH")
	var title_size := 12 if bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > width - 150 else 13
	label(Vector2(28, safe_top + 22), title, title_size, CREAM, false, true)
	label(Vector2(28, safe_top + 65), str(model.score), 36, CREAM, false, true)
	var best_x := width - 185
	label(Vector2(best_x, safe_top + 40), "BEST", 11, Color("#b7cfbe"), false, true)
	label(Vector2(best_x, safe_top + 65), str(game.best), 21, CREAM, false, true)
	if model.continuous_flow:
		var light_status: String = "CHOOSE LIGHT" if model.green_direction < 0 else "GREEN " + Traffic.NAMES[model.green_direction].to_upper()
		label(Vector2(width - 69, safe_top + 76), light_status, 11, MINT, true, true)
	if model.goal() > 0:
		var bar_width := width - 150.0
		var progress := clampf(float(model.cleared) / model.goal(), 0, 1)
		panel(Rect2(28, safe_top + 83, bar_width, 7), Color("#446463"), 4)
		if progress > 0:
			panel(Rect2(28, safe_top + 83, bar_width * progress, 7), MINT, 4)
		label(Vector2(width - 110, safe_top + 92), "%d / %d cars" % [mini(model.cleared, model.goal()), model.goal()], 12, MINT, false, true)
	else:
		label(Vector2(28, safe_top + 91), "%d cars cleared  ·  Endless" % model.cleared, 12, MINT, false, true)
	if game.score_pulse > 0 and model.failed_lane < 0:
		var score_width := bold.get_string_size(str(model.score), HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		var x := 35.0 + score_width
		if x + 43 < best_x:
			label(Vector2(x, safe_top + 59), "+%d" % game.score_gain, 14, MINT, false, true)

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
			if not model.candidates(crossing, direction).is_empty():
				count += 1
		if count > best.y:
			best = Vector2i(direction, count)
	return best

func _draw_direction_hint(width: float, height: float) -> void:
	var model: Traffic = game.model
	if model.failed_lane >= 0 or model.completed:
		return
	var multi := _multi_hint()
	if not model.started:
		var intro := Rect2(18, height - safe_bottom - 76, width - 36, 62)
		card(intro, INK, 19)
		var heading := multi.x if multi.x >= 0 else Traffic.NORTH
		direction_arrow(intro.position + Vector2(28, 31), game.CARDINALS[heading], MINT, 1.1)
		var title := "SWIPE %s" % Traffic.NAMES[heading].to_upper() if multi.x >= 0 else "SWIPE TO MOVE TRAFFIC"
		var detail := "Traffic starts in %ds · Clear queues before bars fill" % ceili(model.start_delay * Traffic.DT)
		if model.continuous_flow:
			title = "SWIPE TO SET GREEN LIGHT"
			detail = "Traffic starts in %ds · Swipe again to change" % ceili(model.start_delay * Traffic.DT)
		label(Vector2(width / 2 + 9, intro.position.y + 25), title, 15, CREAM, true, true)
		label(Vector2(width / 2 + 9, intro.position.y + 45), detail, 12, MINT, true)
		return
	var urgent := model.urgent_queue()
	if urgent.x >= 0:
		var pressure := model.queue_pressure(urgent.x, urgent.y)
		var heading := model.roads[urgent.x].direction
		var tint := RED.lightened(0.2) if pressure >= Traffic.CRITICAL_FRACTION else AMBER
		var rect := Rect2(18, height - safe_bottom - 76, width - 36, 62)
		card(rect, INK, 19)
		direction_arrow(rect.position + Vector2(28, 31), game.CARDINALS[heading], tint, 1.15)
		label(rect.position + Vector2(53, 25), "SWIPE %s" % Traffic.NAMES[heading].to_upper(), 16, CREAM, false, true)
		var detail := "Change the green light before overload" if model.continuous_flow else "Clear the queue before it overloads"
		label(rect.position + Vector2(53, 45), detail, 12, tint)
		var bar := Rect2(rect.end.x - 124, rect.position.y + 14, 104, 10)
		panel(bar, Color("#466565"), 5)
		bar.size.x *= pressure
		panel(bar, tint, 5)
		return
	if model.gate_kind != 0 and (model.gate_state != Traffic.OPEN or model.gate_due - model.tick <= 180):
		var rect := Rect2(18, height - safe_bottom - 76, width - 36, 62)
		card(rect, INK, 19)
		var bridge := model.gate_kind == Traffic.DRAWBRIDGE
		var title := "Bridge closes soon" if bridge else "Train approaching"
		var detail := "Move traffic while the road is open"
		if model.gate_state == Traffic.DRAINING:
			title = "Bridge preparing to raise" if bridge else "Train gates closing"
			detail = "Waiting for cars to clear"
		elif model.gate_state == Traffic.CLOSED:
			var seconds := ceili(float(model.gate_duration - model.tick + model.gate_started) / 60.0)
			title = ("Bridge opens in %ds" if bridge else "Train passing · %ds") % seconds
			detail = "Keep other streets moving"
			if model.blocked_count() > 0:
				detail = "%d intersections backed up" % model.blocked_count()
		label(Vector2(width / 2, rect.position.y + 25), title, 15, AMBER, true, true)
		label(Vector2(width / 2, rect.position.y + 45), detail, 13, CREAM, true)
		return
	var blocked := model.blocked_count()
	if blocked > 0:
		var rect := Rect2(18, height - safe_bottom - 76, width - 36, 62)
		card(rect, INK, 19)
		var title := "%d of %d intersections blocked" % [blocked, model.crossing_count()]
		var relief := model.relief_direction()
		var detail := "Traffic can still move"
		if relief >= 0:
			detail = "Swipe %s to clear a backup" % Traffic.NAMES[relief]
		elif blocked == model.crossing_count():
			detail = "Waiting for traffic to clear"
			if model.deadlock_ticks > 0:
				detail = "No direction can move"
		label(Vector2(width / 2, rect.position.y + 25), title, 15, AMBER, true, true)
		label(Vector2(width / 2, rect.position.y + 45), detail, 13, CREAM, true)
		return
	if model.continuous_flow:
		if model.green_direction < 0:
			_draw_tip(width, height, Traffic.NORTH, "Swipe to choose the green light")
		else:
			var rect := Rect2(18, height - safe_bottom - 76, width - 36, 62)
			card(rect, INK, 19)
			direction_arrow(rect.position + Vector2(28, 31), game.CARDINALS[model.green_direction], MINT, 1.15)
			label(rect.position + Vector2(53, 25), "GREEN LIGHT · %s" % Traffic.NAMES[model.green_direction].to_upper(), 16, MINT, false, true)
			label(rect.position + Vector2(53, 45), "Traffic flows until you change direction", 12, CREAM)
		return
	if game.batch_pulse > 0 and game.last_batch > 1:
		var rect := Rect2(width / 2 - 96, height - safe_bottom - 54, 192, 38)
		card(rect, INK, 15)
		label(rect.get_center() + Vector2(0, 5), "%d crossings flowing!" % game.last_batch, 14, MINT, true, true)
		return
	if model.roundabout >= 0 and not game.learned_roundabout:
		for direction in range(Traffic.DIRECTIONS.size()):
			if not model.candidates(model.roundabout, direction).is_empty():
				_draw_tip(width, height, direction, "Swipe %s through the circle" % Traffic.NAMES[direction])
				return
	if model.tick >= 900:
		return
	if multi.x >= 0:
		_draw_tip(width, height, multi.x, "Swipe %s for %d crossings" % [Traffic.NAMES[multi.x], multi.y])
		return
	for direction in range(Traffic.DIRECTIONS.size()):
		if (int(game.learned_directions) & (1 << direction)) != 0 or not model.available(direction):
			continue
		_draw_tip(width, height, direction, "Swipe %s to move traffic" % Traffic.NAMES[direction])
		break

func _draw_tip(width: float, height: float, direction: int, text: String) -> void:
	var rect := Rect2(31, height - safe_bottom - 55, width - 62, 40)
	card(rect, INK, 15)
	direction_arrow(rect.position + Vector2(26, 20), game.CARDINALS[direction], MINT, 0.9)
	label(rect.get_center() + Vector2(9, 5), text, 14, CREAM, true, true)

func _draw_result(width: float) -> void:
	var model: Traffic = game.model
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.27))
	var result := "NEW BEST!" if model.score > game.starting_best else "BEST  %d" % game.best
	if model.failed_lane >= 0:
		for crossing in range(model.crossing_count()):
			if model.blocked_crossings[crossing]:
				_draw_blocked_crossing(crossing, RED)
		# Keep the frozen intersections visible below the result.
		var rect := Rect2(14, safe_top, width - 28, 142)
		card(rect, INK, 21)
		if model.overloaded:
			_draw_pressure(model.failed_lane, model.failed_segment, 1.0)
			var heading := model.roads[model.failed_lane].direction
			label(Vector2(width / 2, rect.position.y + 31), "QUEUE OVERLOAD", 24, RED.lightened(0.22), true, true)
			label(Vector2(width / 2, rect.position.y + 55), "The highlighted queue waited too long", 15, CREAM, true, true)
			label(Vector2(width / 2, rect.position.y + 76), "Swipe %s before the bar fills" % Traffic.NAMES[heading], 13, AMBER, true)
		else:
			label(Vector2(width / 2, rect.position.y + 31), "GRIDLOCK!", 27, RED.lightened(0.22), true, true)
			label(Vector2(width / 2, rect.position.y + 55), "All %d intersections blocked" % model.crossing_count(), 16, CREAM, true, true)
			label(Vector2(width / 2, rect.position.y + 76), "No swipe can clear the traffic", 13, AMBER, true)
		label(Vector2(width / 2, rect.position.y + 108), str(model.score), 30, CREAM, true, true)
		label(Vector2(width / 2, rect.position.y + 129), result, 13, MINT, true, true)
	else:
		var rect := Rect2(22, safe_top + 119, width - 44, 160)
		card(rect, INK, 24)
		label(Vector2(width / 2, rect.position.y + 31), "LEVEL CLEAR!", 23, MINT, true, true)
		label(Vector2(width / 2, rect.position.y + 56), "%d cars cleared" % model.cleared, 16, CREAM, true)
		label(Vector2(width / 2, rect.position.y + 107), str(model.score), 42, CREAM, true, true)
		label(Vector2(width / 2, rect.position.y + 137), result, 14, MINT, true, true)
	var retry := retry_rect()
	card(retry, MINT, 19)
	direction_arrow(retry.position + Vector2(30, 27), Vector2.UP, INK, 1.15)
	var action := "Swipe up anywhere to retry"
	if model.completed:
		action = "Swipe up to replay" if model.level == Traffic.LEVEL_COUNT - 1 else "Swipe up for next level"
	label(retry.get_center() + Vector2(10, 6), action, 17, INK, true, true)

func _draw_pause(width: float, height: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.65))
	var top := pause_top()
	card(Rect2(width / 2 - 145, top, 290, 638), INK, 24)
	label(Vector2(width / 2, top + 35), "Take a breather", 26, CREAM, true, true)
	label(Vector2(width / 2, top + 59), "Traffic difficulty", 14, CREAM, true, true)
	for index in range(ArrivalDirector.DIFFICULTY_NAMES.size()):
		var rect := difficulty_rect(index)
		var selected: bool = game.difficulty == index
		panel(rect, MINT if selected else Color("#466565"), 12)
		label(rect.get_center() + Vector2(0, 5), ArrivalDirector.DIFFICULTY_NAMES[index], 13, INK if selected else CREAM, true, true)
	var detail := ["Standard traffic", "1.5× traffic", "2× traffic"]
	var description: String = detail[game.difficulty]
	if game.model.goal() > 0 and game.difficulty != ArrivalDirector.Difficulty.NORMAL:
		description += " · %d cars to clear" % game.model.goal()
	label(Vector2(width / 2, top + 129), description, 13, MINT, true, true)
	label(Vector2(width / 2, top + 146), "Changing difficulty or flow restarts the level", 11, CREAM, true)
	var values := [game.sound_enabled, game.haptics_enabled, game.reduced_motion, game.continuous_flow]
	var labels := ["Sound", "Haptics", "Reduced motion", "Continuous flow"]
	for row in range(4):
		var rect := toggle_rect(row)
		panel(rect, Color("#466565"), 12)
		label(rect.position + Vector2(14, 27), labels[row], 16, CREAM)
		var toggle := Rect2(rect.end.x - 66, rect.position.y + 6, 55, 30)
		panel(toggle, MINT if values[row] else Color("#29494c"), 12)
		label(toggle.get_center() + Vector2(0, 5), "ON" if values[row] else "OFF", 13, INK if values[row] else CREAM, true, true)
	var flow_detail := "Traffic flows until your next directional swipe" if game.continuous_flow else "Each swipe releases one group per crossing"
	label(Vector2(width / 2, top + 212), flow_detail, 11, MINT, true)
	label(Vector2(width / 2, top + 376), "Choose a level", 14, CREAM, true, true)
	label(Vector2(width / 2, top + 501), "New neighborhoods", 14, CREAM, true, true)
	for index in range(Traffic.LEVEL_COUNT):
		var rect := level_rect(index)
		var open: bool = game.level_available(index)
		panel(rect, MINT if index == game.level else (Color("#466565") if open else Color("#29494c")), 12)
		label(rect.get_center() + Vector2(0, 6), str(index + 1) if open else "–", 18, INK if index == game.level else CREAM, true, true)
	panel(resume_rect(), MINT, 15)
	label(resume_rect().get_center() + Vector2(0, 7), "Resume", 20, INK, true, true)
