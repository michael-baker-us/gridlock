class_name TourMap
extends RefCounted
## Map coordinates are longitude and latitude. The camera belongs to the
## menu session, never to the road simulation or its save file.
const CORAL := Color("#fc5540")
const INK := StreetLayout.INK
const PAPER := StreetLayout.PAPER
const YELLOW := StreetLayout.YELLOW
const MINT := Color("#71e7b9")
const HOME := Vector2(23, 10)
const SPAN := Vector2(360, 166)
const MAX_ZOOM := 16.0

var enabled := false
var cards := false
var selected := WorldTour.FIRST
var center := HOME
var zoom := 1.0
var bounds := Rect2()
var markers: Array[Dictionary] = []
var _target := 46.0
var _layout_key: Array = []
var _overview_key: Array = []
var _overview: Array[Dictionary] = []
var terrain: TourRelief
var preview: TourPostcard
var preview_bounds := Rect2()
var _labels: Array[Dictionary] = []

func start(board: int) -> void:
	cards = false
	enabled = WorldTour.contains(board)
	selected = board if enabled else WorldTour.FIRST
	reset_camera()

func release_scenes() -> void:
	if terrain:
		terrain.queue_free()
		terrain = null
	if preview:
		preview.queue_free()
		preview = null
	preview_bounds = Rect2()

func show_preview(hud: Control, game: Node3D, sheet: Rect2, spin: Rect2) -> void:
	if not preview:
		preview = TourPostcard.new()
		hud.add_child(preview)
		preview.create(game.town)
	# A stacked sheet can be narrower than the window. Keep the sky behind
	# the entire sheet and its side margins, independent of the landmark.
	hud.draw_texture_rect(preview.sky_color, Rect2(Vector2.ZERO, hud.size), false)
	if StreetLayout.wide(hud.size):
		preview_bounds = Rect2(12, hud.safe_top, sheet.position.x - 24, spin.position.y - hud.safe_top)
	else:
		var height := sheet.position.y
		if height < 40:
			preview_bounds = Rect2()
			return
		var inset := minf(height * 0.25, hud.safe_top)
		preview_bounds = Rect2(0, inset, hud.size.x, height-inset)
	preview.display(game.town, selected, preview_bounds, game.reduced_motion)
	hud.draw_texture_rect(preview.get_texture(), preview_bounds, false)
	if StreetLayout.wide(hud.size):
		_destination_sign(hud, game, sheet.position.x)
	if spin.has_area():
		var at := spin.get_center()
		var spin_depth: float = game.hud.motion.pressure("map_spin")
		hud.draw_circle(at+Vector2.DOWN*2,19,INK,true,-1,true)
		if not game.reduced_motion: at.y += roundf(3*spin_depth)-1
		hud.draw_circle(at,18,YELLOW if spin_depth>0.4 else PAPER,true,-1,true)
		hud.draw_arc(at,10,0.25,TAU-0.6,32,INK,2.5,true)
		hud.draw_polyline(PackedVector2Array([at+Vector2(9,-12),at+Vector2(9,-5),at+Vector2(2,-5)]),INK,2.5,true)
		if game.focus_action=="map_spin": hud.draw_circle(at,21,INK,false,2,true)

# Balance the landmark across the centered map with the selected stop's targets.
func _destination_sign(hud: StreetCanvas, game: Node3D, margin: float) -> void:
	var center := Vector2(hud.size.x - margin / 2, hud.size.y / 2)
	var width := minf(320, margin - 32)
	var face := Rect2(center - Vector2(width / 2, 100), Vector2(width, 164))
	for side in [-1, 1]:
		var post := center + Vector2(side * width * 0.32, 58)
		hud.panel(Rect2(post - Vector2(6, 0), Vector2(12, 48)), INK, 3)
		hud.panel(Rect2(post - Vector2(3, 0), Vector2(4, 45)), Color("#a1b5b4"), 1)
	hud.panel(face.grow_individual(0,0,0,5), INK, 15)
	hud.panel(face.grow(-3), PAPER, 12)
	hud.panel(face.grow(-6), Color("#086c65"), 10)
	hud.panel(Rect2(center - Vector2(55,116),Vector2(110,32)), INK, 8)
	hud.label(center - Vector2(0,94), "STOP %02d" % (selected - WorldTour.FIRST + 1), 17, YELLOW, true, true)
	var city := WorldTour.data(selected)
	hud.fit_label(center - Vector2(0,44), city.name, 30, width - 24, PAPER, true)
	hud.fit_label(center - Vector2(0,17), city.country, 19, width - 24, MINT, true)
	hud.draw_line(center - Vector2(width/2 - 22, 1), center + Vector2(width/2 - 22, -1), MINT, 1)
	var cars := roundi(city.goal * ArrivalDirector.TRAFFIC_RATES[game.difficulty])
	var gold := DriveRecords.gold(selected, game.difficulty, game.continuous_flow)
	hud.fit_label(center + Vector2(0,32), "%d cars   ·   Gold %d" % [cars,gold], 20, width - 24, PAPER, true)

func reset_camera() -> void:
	center = HOME
	zoom = 1.0

func location(board: int) -> Vector2:
	return WorldTour.data(board).location

func _scale() -> Vector2:
	return bounds.size * zoom / Vector2(SPAN.x, -SPAN.y)

func project(point: Vector2) -> Vector2:
	return bounds.get_center() + (point - center) * _scale()

func _move(to: Vector2) -> void:
	# Keep the same Pacific seam as the overview, including the New Zealand
	# stops. Allow the northern and southern coasts to reach the window edge.
	var travel := SPAN * 0.5 * (1.0 - 1.0 / zoom)
	center = to.clamp(HOME - travel, HOME + travel)

func pan(from: Vector2, delta: Vector2) -> void:
	_move(from - delta / _scale())

func zoom_at(factor: float, at: Vector2) -> void:
	var world := center + (at - bounds.get_center()) / _scale()
	zoom = clampf(zoom * factor, 1.0, MAX_ZOOM)
	_move(world - (at - bounds.get_center()) / _scale())

func focus(board: int) -> void:
	selected = board
	# A step through the catalog should point to a named stop, even if
	# the last camera would combine it with neighboring stops.
	zoom = 4.0
	while true:
		_move(location(board))
		_build_markers()
		if zoom >= MAX_ZOOM: break
		var grouped := false
		for marker in markers:
			if board in marker.boards and marker.boards.size() > 1:
				grouped = true
				break
		if not grouped: break
		zoom *= 2.0
	_layout_key.clear()

func activate(action: String) -> void:
	match action:
		"map_world": reset_camera()
		"map_spin":
			if preview: preview.spin()
		"map_plus":
			var point := location(selected)
			if bounds.has_point(project(point)):
				zoom = minf(MAX_ZOOM, zoom*2.0)
				_move(point)
			else:
				zoom_at(2.0, bounds.get_center())
		"map_minus": zoom_at(0.5, bounds.get_center())
		"map_prev", "map_next":
			var step := 1 if action == "map_next" else -1
			focus(WorldTour.FIRST + posmod(selected - WorldTour.FIRST + step, WorldTour.COUNT))
		_:
			for marker in markers:
				if marker.action != action: continue
				var boards: Array = marker.boards
				if boards.size() == 1:
					selected = boards[0]
				else:
					var area := Rect2(location(boards[0]), Vector2.ZERO)
					for board in boards:
						area = area.expand(location(board))
					# A cluster tap frames all its members, even for a pair
					# very close together. Nothing launches until confirmed.
					var scale := SPAN / area.size.max(Vector2.ONE)
					var fit := minf(scale.x, scale.y)
					# Large touch targets can merge distant pins on short
					# screens. Doubling the zoom would lose the outer pins.
					zoom = minf(MAX_ZOOM, minf(fit * 0.99, maxf(zoom * 2.0, fit * 0.68)))
					_move(area.get_center())
					if selected not in boards:
						selected = boards[0]
				break

func layout(rect: Rect2, touch: float, actions: Dictionary, font: Font) -> void:
	var key := [rect, touch, center, zoom, selected]
	if key != _layout_key:
		_layout_key = key
		bounds = rect
		_target = touch
		_build_markers()
		_place_labels(font)
	for marker in markers:
		actions[marker.action] = _hit_box(marker.at)

func _hit_box(at: Vector2) -> Rect2:
	return Rect2(at - Vector2.ONE * (_target * 0.5), Vector2.ONE * _target)

func _inside(at: Vector2) -> Vector2:
	var inset := bounds.grow(-_target * 0.5 - 1.0)
	return at.clamp(inset.position, inset.end)

func _build_markers() -> void:
	# Reuse the expensive full-world clustering when returning from a
	# region or changing the selection. Labels still depend on selection.
	var overview := zoom == 1.0 and center == HOME
	if overview and _overview_key == [bounds,_target]:
		markers = _overview
		return
	markers = []
	for board in range(WorldTour.FIRST, WorldTour.FIRST + WorldTour.COUNT):
		var at := project(location(board))
		if not bounds.has_point(at): continue
		markers.append({"at": _inside(at), "boards": [board], "action": "pin_%d" % board})
	# A tightly packed cluster may need a smaller final zoom to keep
	# every member visible. Spread the pins as soon as they all fit.
	var slots := (bounds.size / (_target + 1.0)).floor()
	if zoom >= MAX_ZOOM * 0.5 and markers.size() <= slots.x * slots.y:
		_separate_pins()
		return
	# Merge the closest conflicting hit boxes, not just their visible dots.
	# Centroids are weighted by city count. Iteration order breaks ties.
	while true:
		var first := -1
		var second := -1
		var best := INF
		for i in range(markers.size()):
			var a: Vector2 = markers[i].at
			for j in range(i + 1, markers.size()):
				var gap: Vector2 = (a - markers[j].at).abs()
				if maxf(gap.x,gap.y) < _target + 1 and gap.length_squared() < best:
					first = i
					second = j
					best = gap.length_squared()
		if first < 0: break
		var left := markers[first]
		var right := markers[second]
		var weight: float = float(right.boards.size()) / (left.boards.size() + right.boards.size())
		left.at = left.at.lerp(right.at, weight)
		left.boards.append_array(right.boards)
		markers.remove_at(second)
	if overview:
		_overview_key = [bounds,_target]
		_overview = markers

func _separate_pins() -> void:
	# London/Swindon and Rotterdam/Harderwijk can be closer than one thumb
	# even at full zoom. Offset the badges and draw leaders to the real sites.
	var occupied: Array[Rect2] = []
	for marker in markers:
		var anchor: Vector2 = marker.at
		var best := INF
		for y in range(-2,3):
			for x in range(-2,3):
				var at := _inside(anchor + Vector2(x,y) * (_target + 2.0))
				var distance := at.distance_squared_to(anchor)
				if distance >= best: continue
				var hit := _hit_box(at)
				var blocked := false
				for other in occupied:
					if hit.intersects(other):
						blocked = true
						break
				if not blocked:
					marker.at = at
					best = distance
		if best == INF:
			# On compact screens, earlier offsets can leave fragmented
			# space. Repack all visible badges onto full-size touch slots.
			_pack_markers()
			return
		occupied.append(_hit_box(marker.at))

func _pack_markers() -> void:
	var columns := floori(bounds.size.x / (_target + 1))
	var rows := floori(bounds.size.y / (_target + 1))
	var step := bounds.size / Vector2(columns, rows)
	var free := PackedVector2Array()
	for y in rows:
		for x in columns:
			free.append(bounds.position + step * Vector2(x + 0.5, y + 0.5))
	for marker in markers:
		var nearest := 0
		for i in range(1,free.size()):
			if free[i].distance_squared_to(marker.at) < free[nearest].distance_squared_to(marker.at):
				nearest = i
		marker.at = free[nearest]
		free.remove_at(nearest)

func label_at(at: Vector2) -> String:
	for label in _labels:
		if label.rect.has_point(at): return label.action
	return ""

func _place_labels(font: Font) -> void:
	_labels.clear()
	var occupied: Array[Rect2] = []
	for marker in markers:
		occupied.append(_hit_box(marker.at))
	# Give the selected pin first choice. Avoid another pin's entire touch
	# area, so tapping the displayed name always selects that same city.
	for active in [true, false]:
		for i in range(markers.size()):
			var marker := markers[i]
			if marker.boards.size()!=1 or (marker.boards[0]==selected)!=active: continue
			var name: String = WorldTour.data(marker.boards[0]).name
			var width := font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+12
			var candidates := [Vector2(0,29),Vector2(0,-29),Vector2(width/2+17,0),Vector2(-width/2-17,0)]
			for offset: Vector2 in candidates:
				var at: Vector2 = marker.at + offset
				if offset.x==0:
					at.x = clampf(at.x,bounds.position.x+width/2+3,bounds.end.x-width/2-3)
				var rect := Rect2(at-Vector2(width/2,11),Vector2(width,22))
				if not bounds.encloses(rect): continue
				var blocked := false
				for j in range(occupied.size()):
					if j!=i and occupied[j].intersects(rect):
						blocked = true
						break
				if blocked: continue
				occupied.append(rect.grow(1))
				_labels.append({"rect":rect, "name":name, "chosen":active, "action":marker.action})
				break

func draw(hud: Control, game: Node3D) -> void:
	if not terrain:
		terrain = TourRelief.new()
		hud.add_child(terrain)
		terrain.create(game.town)
	terrain.display(bounds,center,zoom,game.reduced_motion)
	hud.draw_texture_rect(terrain.get_texture(),bounds,false)
	for marker in markers:
		var at: Vector2 = marker.at
		var boards: Array = marker.boards
		var chosen := selected in boards
		var cleared := 0
		for board in boards:
			var point := project(location(board))
			if game.records.has_clear(board): cleared += 1
			if boards.size()==1 and point.distance_to(at)>12:
				hud.draw_line(at,point,PAPER,1.5,true)
				if bounds.grow(-3).has_point(point):
					hud.draw_circle(point,2.6,YELLOW if board==selected else PAPER)
		var grouped := boards.size()>1
		var radius := 14.0 if grouped else (11.0 if chosen else 9.0)
		var color := YELLOW if chosen else (MINT if cleared==boards.size() else CORAL)
		var ink := PAPER if color==CORAL else INK
		var depth: float = game.hud.motion.pressure(marker.action)
		if game.reduced_motion:
			if depth>0: color = color.darkened(0.2)
		else:
			radius -= 2.0*depth
			at.y += roundf(depth*2.0)
		if game.focus_action==marker.action:
			hud.draw_circle(at,radius+5,INK,false,2,true)
		# Enamel badges with a small point, rim and offset shadow.
		hud.draw_circle(at+Vector2(1,3),radius+2,Color(INK,0.45),true,-1,true)
		hud.draw_colored_polygon(PackedVector2Array([at+Vector2(-8,radius-3),at+Vector2(0,radius+8),at+Vector2(8,radius-3)]),PAPER)
		hud.draw_circle(at,radius+2,PAPER,true,-1,true)
		hud.draw_circle(at,radius,color.darkened(0.26),true,-1,true)
		hud.draw_circle(at-Vector2(0,1),radius-1,color,true,-1,true)
		if grouped:
			hud.fit_label(at+Vector2(0,5),str(boards.size()),16,26,ink,true)
			if cleared>0:
				hud.draw_arc(at,radius+1,-PI/2,-PI/2+TAU*cleared/boards.size(),32,Color("#037762"),3,true)
		elif cleared>0:
			hud.draw_polyline(PackedVector2Array([at+Vector2(-5,-1),at+Vector2(-1,3),at+Vector2(5,-5)]),ink,2.5,true)
		else:
			hud.draw_circle(at-Vector2(0,1),radius*0.44,ink,true,-1,true)
	for label in _labels:
		hud.panel(label.rect,INK,5)
		hud.label(label.rect.get_center()+Vector2(0,5),label.name,14,YELLOW if label.chosen else PAPER,true,true)
