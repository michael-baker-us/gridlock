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
var keyboard_hints := false

func _ready() -> void:
	if OS.has_feature("web"):
		var browser := JavaScriptBridge.get_interface("window")
		keyboard_hints = browser != null and bool(browser.matchMedia("(pointer: fine)").matches)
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
	notice_rect = Rect2()
	menus.sync_layers()
	if game.film.view != null:
		_replay_frame()
		return
	if game.special != null:
		_draw_special()
		return
	if game.at_title:
		menus.draw_backdrop()
		return
	var model: Traffic = game.model
	var terminal: bool = game.is_terminal()
	if terminal:
		if model.overloaded and model.failed_lane >= 0:
			_draw_pressure(model.failed_lane,model.failed_segment,1.0)
	else:
		for lane in model.lane_count():
			if not model.lane_enabled(lane): continue
			for segment in model.segment_count(lane):
				_draw_queue(lane,segment)
	for crossing in model.crossing_count():
		if model.blocked_crossings[crossing]:
			_draw_blocked_crossing(crossing,RED if terminal else AMBER)
	if game.suspended or terminal:
		menus.draw_backdrop()
		return
	if not model.tour.is_empty(): _priority_vehicles(model)
	_draw_scoreboard()
	if not model.tour.is_empty() or model.city.mode == "trial": _city_status(model)
	_draw_controls()

# Use the lane's real outer shoulder. Projection keeps paint on curves and
# ramps, while screen-space widths keep a short queue legible on a small phone.
func curb_point(lane: int, progress: float) -> Vector2:
	var m: Traffic = game.model
	var left: bool = (m.level == Traffic.STATION and lane == 0) or (not m.tour.is_empty() and m.tour.left)
	var outward := m.heading_at(lane,progress).cross(Vector3.UP).normalized()
	var edge := 0.74 if m.roads[lane].divided else 0.82
	var at := m.world(lane,progress) + outward * (-edge if left else edge)
	return game.town.camera.unproject_position(at + Vector3.UP*0.10)

func _draw_queue(lane: int, segment: int) -> void:
	var m: Traffic = game.model
	var amount := m.queue_pressure(lane,segment)
	if amount > 0.0 or m.warning[lane][segment] > 0:
		_draw_pressure(lane,segment,amount)
	var stop := m.stop_for(lane,segment)
	var crossing := m.roads[lane].crossings[segment]
	# Only a deliberate drag or Single Release needs a group preview.
	var preview: int = game.preview_direction if not game.committed else -1
	var heading := m.direction_at(lane,segment)
	if amount == 0.0 and (not m.continuous_flow or preview >= 0):
		var matches := Traffic.same_phase(heading,preview) if m.continuous_flow else heading == preview
		if (preview < 0 or matches) and not m.automatic_crossing(crossing):
			var group := m._lane_candidates(crossing,lane,false)
			if not group.is_empty():
				var last: Traffic.Vehicle = group.back()
				var first: Traffic.Vehicle = group.front()
				var tint := AMBER if m.spill_risk(group)>0 else CREAM
				var path := _curb_path(lane,first.front,last.rear)
				draw_polyline(path,Color(INK,0.58),3.2,true)
				draw_polyline(path,tint,1.65,true)
	if m.exit_held_since[lane][segment] >= 0:
		# A blocked receiving street leaves two short scuffs in the paint.
		_stripes(lane,stop-0.16,AMBER)
	if m.spillback and segment+1 == m.segment_count(lane) and m.roads[lane].receiver < 0:
		_stripes(lane,m.outlet_for(lane)+0.25,MINT if m.tick<m.relief_until else AMBER)

func _stripes(lane: int, at: float, tint: Color) -> void:
	for step in [-0.11,0.11]:
		var point := screen(lane,at+step)
		var normal := road_normal(lane,at+step)*4.0
		draw_line(point-normal,point+normal,Color(INK,0.8),3,true)
		draw_line(point-normal,point+normal,tint,1.6,true)

func _curb_path(lane: int, start: float, finish: float) -> PackedVector2Array:
	var steps := 12 if game.model.roads[lane].curves_between(finish,start) else 1
	var path := PackedVector2Array()
	for i in range(steps+1):
		path.append(curb_point(lane,lerpf(start,finish,float(i)/steps)))
	return path

func _on_path(path: PackedVector2Array, fraction: float) -> Vector2:
	var index := clampf(fraction,0,1)*(path.size()-1)
	var i := mini(floori(index),path.size()-2)
	return path[i].lerp(path[i+1],index-i)

func _draw_pressure(lane: int, segment: int, pressure: float) -> void:
	var m: Traffic = game.model
	var stop := m.stop_for(lane,segment)
	var end := stop - m.capacity_for(lane,segment)*Traffic.UNIT
	var path := _curb_path(lane,stop-0.08,end)
	var urgent := m.urgent_queues.has(Vector2i(lane,segment))
	var full: bool = m.warning[lane][segment]>0
	var critical := pressure>=Traffic.CRITICAL_FRACTION
	var warning := urgent or full or pressure>=m.warning_fraction()
	# A thin seam at ordinary waits. Ink, width and hatch pattern all
	# change at risk so the cue survives snow, night and loss of hue.
	var width := 4.2 if critical else (3.1 if warning else 1.8)
	var tint := RED if critical else (AMBER if warning else Color("#ffe3ad"))
	var alpha := 1.0 if warning else smoothstep(0.0,m.warning_fraction(),pressure)*0.48+0.32
	draw_polyline(path,Color(INK,alpha*0.78),width+1.8,true)
	if pressure>0:
		var last := maxi(1,ceili(pressure*(path.size()-1)))
		var fill := path.slice(0,last+1)
		fill[last] = _on_path(path,pressure)
		draw_polyline(fill,Color(tint,alpha),width,true)
	if not m.tour.is_empty():
		_curb_joint(path,Traffic.SPILL_FRACTION,width*0.6,Color(CREAM,alpha),1.3)
	_curb_joint(path,1.0,width*0.84,AMBER if full else Color(CREAM,alpha),1.6)
	if urgent:
		var delta := 4.0/maxf(1.0,path[0].distance_to(path[-1]))
		for i in 2:
			_curb_joint(path,pressure-i*delta,width*0.98,CREAM,2.0)
	if critical:
		# Roadwork hatching replaces the floating exclamation badge.
		for i in 3:
			_curb_joint(path,0.31+i*0.13,2.45,CREAM,1.8,true)

func _curb_joint(path: PackedVector2Array, fraction: float, radius: float, color: Color, width: float, slanted := false) -> void:
	var point := _on_path(path,fraction)
	var tangent := (_on_path(path,fraction+0.01)-_on_path(path,fraction-0.01)).normalized()
	var across := tangent.orthogonal()*radius
	if slanted: across += tangent*1.25
	draw_line(point-across,point+across,Color(INK,color.a),width+1.5,true)
	draw_line(point-across,point+across,color,width,true)

func _draw_blocked_crossing(crossing: int, tint: Color) -> void:
	var center: Vector3 = game.model.centers[crossing] + Vector3(0, 0.10, 0)
	var camera: Camera3D = game.town.camera
	if game.model.is_circle(crossing):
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

func _header() -> void:
	var pause := pause_rect()
	var left := maxf(StreetLayout.EDGE,roundf((size.x-460)*0.5))
	var right := minf(size.x-left,pause.position.x-7)
	readout_rect = Rect2(left,pause.get_center().y-StreetLayout.HEADER_HEIGHT/2,right-left,StreetLayout.HEADER_HEIGHT)

func _plate(area: Rect2) -> void:
	panel(Rect2(area.position+Vector2.DOWN*2,area.size),Color(INK,0.45),12)
	panel(area,INK,12)

# The same type treatment as the title. Fit the number and its unit together,
# leaving the goal and multiplier fixed through digit changes and long runs.
func _points(area: Rect2, value: String, unit: String, tint: Color, pulse: float) -> void:
	var px := 38 if area.size.x > 135 else 34
	var unit_px := 14 if value.length() >= 6 else 18
	var suffix := bold.get_string_size(unit,HORIZONTAL_ALIGNMENT_LEFT,-1,unit_px).x
	var width := area.size.x-12
	var digits := bold.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if digits+suffix+4 > width:
		px = maxi(11,floori(px*(width-suffix-4)/digits))
		digits = bold.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var base := area.get_center().round()+Vector2(-roundf((digits+suffix+4)/2),roundf(px*0.32-pulse*2))
	var end := base+Vector2(digits+4,0)
	for dy in [2,0]:
		draw_string_outline(bold,base+Vector2(0,dy),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,7,INK)
		draw_string_outline(bold,end+Vector2(0,dy),unit,HORIZONTAL_ALIGNMENT_LEFT,-1,unit_px,6,INK)
	draw_string(bold,base+Vector2.DOWN*2,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("#e48b2e"))
	label(base,value,px,tint,false,true)
	label(end,unit,unit_px,StreetLayout.YELLOW,false,true)

func _shift_readout(seconds: float, secondary: String, urgent: bool) -> void:
	_header()
	var status := Rect2(readout_rect.position,Vector2(roundf(readout_rect.size.x*0.55),readout_rect.size.y))
	_plate(status)
	fit_label(status.get_center()+Vector2(0,6),secondary,18,status.size.x-14,MINT,true)
	_points(readout_rect.grow_individual(-status.size.x-4,0,0,0),"%.1f"%seconds,"s",AMBER if urgent else CREAM,0)

func _goal(area: Rect2, model: Traffic) -> void:
	_plate(area)
	var acknowledgement := 0.0
	if not game.reduced_motion:
		acknowledgement = game.batch_pulse
		for i in model.crossing_count():
			if game.ring_kinds[i] in ["release","saved","nonstop"]:
				acknowledgement = maxf(acknowledgement,game.ring_pulses[i])
	taxi(area.position+Vector2(21,17),acknowledgement*0.8)
	var goal := model.goal()
	var count := "%d/%d" % [model.cleared,goal] if goal > 0 else str(model.cleared)
	fit_label(area.get_center()+Vector2(16,4 if goal>0 else 7),count,20,area.size.x-46,CREAM,true)
	if goal <= 0: return
	var start := area.position+Vector2(10,30)
	var length := area.size.x-20
	panel(Rect2(start,Vector2(length,4)),Color("#506974"),2)
	var filled := roundf(length*clampf(float(model.cleared)/goal,0,1))
	if filled > 0:
		panel(Rect2(start,Vector2(filled,4)),StreetLayout.YELLOW,2)
	if not model.tour.is_empty():
		var mark := start+Vector2(roundf(length*2/3),0)
		draw_line(mark-Vector2.DOWN,mark+Vector2.DOWN*5,CREAM,2)
	var split := model.tick/60-1
	if split >= 0 and split < game.ghost.size() and game.ghost[split] is int:
		var mark := start+Vector2(length*clampf(float(game.ghost[split])/goal,0,1),2)
		draw_circle(mark,4,INK)
		draw_circle(mark,3,MINT,false,1.5,true)

func _draw_scoreboard() -> void:
	var model: Traffic = game.model
	_header()
	var goal_width := clampf(readout_rect.size.x-203,98,112)
	var goal := Rect2(readout_rect.position,Vector2(goal_width,readout_rect.size.y))
	_goal(goal,model)
	var right := readout_rect.end.x
	var combo := Rect2(right-80,goal.position.y,80,goal.size.y)
	var score := Rect2(goal.end.x+2,goal.position.y,combo.position.x-goal.end.x-4,goal.size.y)
	var pulse := 0.0 if game.reduced_motion else clampf(game.score_pulse/0.24,0,1)
	var points: int = game.total_score() if game.reduced_motion else roundi(game.score_display)
	_points(score,str(points),"pts",CREAM.lerp(StreetLayout.YELLOW,pulse),pulse)
	if game.record_pulse > 0:
		var pen := Color(StreetLayout.YELLOW,1.0 if game.reduced_motion else minf(1,game.record_pulse*3))
		draw_line(score.get_center()+Vector2(-24,17),score.get_center()+Vector2(24,17),pen,3,true)
	if not model.started:
		_plate(combo)
		_opening(combo,model)
		return
	if not model.continuous_flow or model.green_direction < 0:
		combo = combo.grow_individual(-16,0,-16,0)
	_plate(combo)
	var tier := model.multiplier()
	var hot := tier == Traffic.MAX_MULTIPLIER
	var badge := Rect2(combo.position+Vector2(4,4),Vector2(40,30))
	panel(badge,StreetLayout.YELLOW if hot else Color("#2b5056"),8)
	var color := INK if hot else (StreetLayout.YELLOW if tier > 1 else CREAM)
	label(badge.get_center()+Vector2(0,4),"%d×"%tier,20,color,true,true)
	for i in range(Traffic.CARS_PER_TIER):
		var filled := hot or i < model.streak % Traffic.CARS_PER_TIER
		draw_rect(Rect2(badge.position+Vector2(5+i*10.5,23),Vector2(9,3)),color if filled else Color(CREAM,0.25))
	if model.green_direction >= 0 and model.continuous_flow:
		var center := Vector2(right-19,combo.get_center().y)
		if model.changing_phase():
			var progress: float = 1.0 - float(model.green_at - model.tick) / Traffic.CHANGE_TICKS[model.difficulty]
			draw_arc(center,14,-PI/2,TAU*progress-PI/2,28,AMBER,2,true)
		phase_arrow(center,Traffic.same_phase(model.green_direction,Traffic.NORTH),AMBER if model.changing_phase() else MINT)

func _opening(badge: Rect2, m: Traffic) -> void:
	var heading := _multi_hint().x
	if heading < 0 or m.level == Traffic.STATION: heading = Traffic.NORTH
	var wide := m.continuous_flow
	var seconds := ceili(m.start_delay*Traffic.DT)
	var area := badge.grow_individual(0,0,-5,0)
	var tint := AMBER if game.feedback_time>0 and game.feedback_warning else MINT
	var axis := Vector2.UP if Traffic.same_phase(heading,Traffic.NORTH) else Vector2.RIGHT
	var center := area.position+Vector2(15 if wide else 26,19)
	if wide:
		direction_arrow(center,axis,tint,0.78)
		direction_arrow(center,-axis,tint,0.78)
	else:
		direction_arrow(center,[Vector2.UP,Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN][heading],tint,0.78)
	fit_label(Vector2(area.end.x-(4 if wide else 19),center.y+5),str(seconds),15,14,tint,true)
	if wide: fit_label(center+Vector2(28,5),"Keys" if keyboard_hints else "Swipe",13,34,tint,true)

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
	var status := "%d / %d %s" % [shift.cleared, shift.units.size(), shift.noun()]
	if shift.tick < game.special_feedback_until:
		status = game.special_feedback
	_shift_readout(remaining, status, remaining < 10)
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
				if game.preview_direction == direction:
					direction_arrow(at + Vector2(0,-20),travel_direction(direction),MINT,0.82)
				else:
					var span := Vector2(5 if unit.length == 1 else 8,0)
					draw_line(at-span,at+span,INK,4,true)
					draw_line(at-span,at+span,MINT,2,true)
		if not shift.started:
			_message(_special_legend(shift), CREAM, "Starting in %d" % ceili(shift.countdown / 60.0))
		elif game.preview_direction >= 0 and not game.committed:
			_message(shift.preview(game.preview_direction).text, CREAM, shift.status())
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

func _priority_vehicles(m: Traffic) -> void:
	for lane in m.lane_count():
		for car: Traffic.Vehicle in m.lanes[lane]:
			if car.scored or car.role not in ["ambulance","fire","double"]: continue
			if car.stopped_ticks <= 0 or car.stopped_ticks >= 300: continue
			# A short shrinking stripe beside the vehicle follows the same
			# five-second window as its on-time bonus.
			var rear := curb_point(lane,car.rear)
			var front := curb_point(lane,car.front)
			var offset := (front-screen(lane,car.front)).normalized()*5
			draw_line(rear+offset,front+offset,INK,3.6,true)
			draw_line(rear+offset,front.lerp(rear,car.stopped_ticks/300.0)+offset,CREAM,1.9,true)

func _city_status(m: Traffic) -> void:
	var city := m.city
	var text: String
	if city.mode == "survival":
		text = DriveRecords.Passport.clock(m.tick) + "  ·  %d/6"%(city.tier+1)
	elif city.mode == "trial":
		var target: int = Traffic.City.TRIALS[m.level][2]
		text = "%d / %d"%[city.milestone,target]
		if m.level in [9,10,11,14,55,66,68]:
			text = "%d/%d  ·  %d/%d"%[mini(city.trial_counts[0],target),target,mini(city.trial_counts[1],target),target]
	elif city.mode == "week":
		text = "%d / 5  ·  %s"%[game.leg+1,m.tour.name]
	elif city.mode == "mission":
		var spec: Array = Traffic.City.MISSIONS[m.level]
		text = "%s  %d/%d"%[spec[0],city.milestone,spec[2]]
		if m.level==44: text += "  ·  %ds"%ceili((2700-m.tick%2700)/60.0)
	elif city.mode=="endless":
		text = "%d  %s"%[game.leg+1,m.tour.name]
	elif city.mode=="season": text = "Quick %d/15"%mini(m.quick_trips,15)
	else: return
	var width := minf(size.x-35,bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+22)
	var rect := Rect2(readout_rect.position.x,readout_rect.end.y+3,width,21)
	panel(rect,INK,9)
	fit_label(rect.get_center()+Vector2(0,4),text,13,width-12,MINT,true)
